import { onRequest } from "firebase-functions/v2/https";
import * as functions from "firebase-functions/v1";
import * as logger from "firebase-functions/logger";
import { GoogleGenerativeAI, HarmCategory, HarmBlockThreshold } from "@google/generative-ai";
import OpenAI from "openai";
import { defineSecret } from "firebase-functions/params";
import * as admin from "firebase-admin";
import { getFirestore, FieldValue } from "firebase-admin/firestore";

if (admin.apps.length === 0) {
    admin.initializeApp();
}
const db = getFirestore();

// Secretの定義
const GEMINI_API_KEY = defineSecret("GEMINI_API_KEY");
const DEEPSEEK_API_KEY = defineSecret("DEEPSEEK_API_KEY");
const GLM_API_KEY = defineSecret("GLM_API_KEY");
const XAI_API_KEY = defineSecret("XAI_API_KEY");

/**
 * 補助関数: 認証済みユーザーのUIDを取得し、クレジット残高を確認・減算する
 */
async function verifyAndDeductCredits(req: any, cost: number): Promise<{ uid: string } | { error: string; status: number }> {
    const authHeader = req.headers.authorization;
    if (!authHeader?.startsWith("Bearer ")) {
        return { error: "Authentication required", status: 401 };
    }
    const token = authHeader.split("Bearer ")[1];

    try {
        const decodedToken = await admin.auth().verifyIdToken(token);
        const uid = decodedToken.uid;

        // クレジット消費が0の場合は確認のみ
        if (cost <= 0) {
            const userDoc = await db.collection("users").doc(uid).get();
            if (!userDoc.exists) return { error: "User profile not found", status: 404 };
            return { uid };
        }

        // トランザクションでクレジットを減らしてから続行
        await db.runTransaction(async (t) => {
            const userRef = db.collection("users").doc(uid);
            const userDoc = await t.get(userRef);

            if (!userDoc.exists) {
                throw new Error("USER_NOT_FOUND");
            }

            const currentCredits = userDoc.data()?.credits ?? 0;
            if (currentCredits < cost) {
                throw new Error("INSUFFICIENT_CREDITS");
            }

            t.update(userRef, { credits: currentCredits - cost });
        });

        return { uid };
    } catch (error: any) {
        if (error.message === "USER_NOT_FOUND") return { error: "User not found", status: 404 };
        if (error.message === "INSUFFICIENT_CREDITS") return { error: "Insufficient credits", status: 403 };
        logger.error("Auth/Credit Error:", error);
        return { error: "Unauthorized", status: 401 };
    }
}

/**
 * 新規ユーザー作成時にクレジットを付与
 */
export const onUserCreate = functions.auth.user().onCreate(async (user) => {
    if (!user) return;

    logger.info("New User Created, granting initial credits", { uid: user.uid });
    
    await db.collection("users").doc(user.uid).set({
        credits: 30,
        email: user.email,
        createdAt: FieldValue.serverTimestamp(),
    }, { merge: true });
});



export const analyzeImage = onRequest({
    region: "asia-northeast1",
    cors: true,
    timeoutSeconds: 300,
    secrets: [GEMINI_API_KEY]
}, async (req, res) => {
    // 認証と残高確認（分析自体は無料だが、その後の生成分 4 を持っているか確認）
    const authResult = await verifyAndDeductCredits(req, 0); 
    if ('error' in authResult) {
        res.status(authResult.status).send(authResult.error);
        return;
    }

    const { image, prompt } = req.body;

    if (!image) {
        res.status(400).send("Missing parameter: image (base64)");
        return;
    }

    try {
        const key = GEMINI_API_KEY.value();
        const genAI = new GoogleGenerativeAI(key);
        const model = genAI.getGenerativeModel({
            model: "gemini-2.5-flash-lite",
        });

        logger.info("--- IMAGE ANALYSIS START ---", { model: "gemini-2.5-flash-lite", prompt });

        const result = await model.generateContent([
            prompt || "Analyze this image and extract tags for image generation.",
            {
                inlineData: {
                    data: image,
                    mimeType: "image/jpeg"
                }
            }
        ]);

        const text = result.response.text();
        const usage = result.response.usageMetadata;

        logger.info("--- IMAGE ANALYSIS OUTPUT (GEMINI) ---", {
            text,
            usage: usage // トークン使用量を記録
        });

        res.json({ text });

    } catch (error: any) {
        logger.error("--- IMAGE ANALYSIS ERROR ---", error);
        res.status(500).send("Analysis failed"); // フロント側には簡潔なメッセージを返す
    }
});

/**
 * 画像生成 (xAI Grok)
 */
export const generateImage = onRequest({
    region: "asia-northeast1",
    cors: true,
    timeoutSeconds: 300,
    secrets: [XAI_API_KEY]
}, async (req, res) => {
    const { prompt, model, aspectRatio, resolution, image_url } = req.body;

    // コスト判定: image_urlがある場合は編集(8)、ない場合は新規生成(4)
    const cost = image_url ? 8 : 4;

    // 認証とクレジットの減算
    const authResult = await verifyAndDeductCredits(req, cost);
    if ('error' in authResult) {
        res.status(authResult.status).send(authResult.error);
        return;
    }

    if (!prompt) {
        res.status(400).send("Missing parameter: prompt");
        return;
    }

    try {
        const key = XAI_API_KEY.value();

        const generationModel = model || "grok-imagine-image";
        logger.info("--- IMAGE GENERATION INPUT (GROK) ---", {
            prompt,
            model: generationModel,
            aspectRatio,
            has_image: !!image_url
        });

        const response = await fetch("https://api.x.ai/v1/images/generations", {
            method: "POST",
            headers: {
                "Authorization": `Bearer ${key}`,
                "Content-Type": "application/json"
            },
            body: JSON.stringify({
                model: generationModel,
                prompt: prompt,
                response_format: "b64_json",
                aspect_ratio: aspectRatio || "9:19.5",
                resolution: resolution || "2k",
                image_url: image_url
            })
        });

        if (!response.ok) {
            const errorText = await response.text();
            logger.error("--- IMAGE GENERATION API ERROR ---", { status: response.status, errorText });
            throw new Error(`Grok API Error: ${response.status}`);
        }

        const data = await response.json() as any;
        const b64Data = data.data?.[0]?.b64_json;

        if (!b64Data) {
            logger.error("--- IMAGE GENERATION DATA ERROR ---", "No b64_json in response");
            throw new Error("No image data received");
        }

        logger.info("--- IMAGE GENERATION SUCCESS (GROK) ---");

        res.json({ b64_json: b64Data });

    } catch (error: any) {
        logger.error("--- IMAGE GENERATION ERROR ---", error);
        res.status(500).send("Generation failed"); // フロント側には簡潔なメッセージを返す
    }
});

/**
 * AIとのチャット（ストリーミング対応）
 */
export const chat = onRequest({
    region: "asia-northeast1",
    cors: true,
    timeoutSeconds: 300,
    secrets: [GEMINI_API_KEY, DEEPSEEK_API_KEY, GLM_API_KEY]
}, async (req, res) => {
    const { engine, modelName, systemPrompt, messages, userInput } = req.body;

    if (!engine) {
        res.status(400).send("Missing parameter: engine");
        return;
    }

    // コスト判定: deepseekは無料、それ以外(gemini, glm)は1クレジット
    const cost = (engine === "gemini" || engine === "glm") ? 1 : 0;

    // 認証とクレジットの減算 (無料チャットの場合はスキップ)
    if (cost > 0) {
        const authResult = await verifyAndDeductCredits(req, cost);
        if ('error' in authResult) {
            res.status(authResult.status).send(authResult.error);
            return;
        }
    }

    try {
        if (engine === "gemini") {
            const key = GEMINI_API_KEY.value();
            const genAI = new GoogleGenerativeAI(key);
            const model = genAI.getGenerativeModel({
                model: modelName || "gemini-1.5-flash",
                systemInstruction: systemPrompt,
                safetySettings: [
                    { category: HarmCategory.HARM_CATEGORY_HARASSMENT, threshold: HarmBlockThreshold.BLOCK_NONE },
                    { category: HarmCategory.HARM_CATEGORY_HATE_SPEECH, threshold: HarmBlockThreshold.BLOCK_NONE },
                    { category: HarmCategory.HARM_CATEGORY_SEXUALLY_EXPLICIT, threshold: HarmBlockThreshold.BLOCK_NONE },
                    { category: HarmCategory.HARM_CATEGORY_DANGEROUS_CONTENT, threshold: HarmBlockThreshold.BLOCK_NONE },
                ],
            });

            let history = (messages || []).map((msg: any) => ({
                role: msg.role === "assistant" ? "model" : "user",
                parts: [{ text: msg.content }],
            }));

            // Geminiの制約: 履歴は必ず 'user' から始まる必要があるため、最初の 'user' メッセージより前のものは削除する
            const firstUserIndex = history.findIndex((m: any) => m.role === "user");
            if (firstUserIndex !== -1) {
                history = history.slice(firstUserIndex);
            } else {
                history = [];
            }

            const chatSession = model.startChat({ history });
            const result = await chatSession.sendMessageStream(userInput);

            logger.info("--- CHAT INPUT (GEMINI) ---", {
                modelName: modelName || "gemini-1.5-flash",
                systemPrompt,
                historyCount: history.length,
                userInput
            });

            res.setHeader("Content-Type", "text/event-stream");
            res.setHeader("Cache-Control", "no-cache");
            res.setHeader("Connection", "keep-alive");

            let fullText = "";
            let usageMetadata = null;

            for await (const chunk of result.stream) {
                const text = chunk.text();
                fullText += text;
                if (chunk.usageMetadata) {
                    usageMetadata = chunk.usageMetadata;
                }
                res.write(`data: ${JSON.stringify({ text })}\n\n`);
            }

            logger.info("--- CHAT OUTPUT (GEMINI) ---", {
                fullText,
                usage: usageMetadata
            });

            res.write("data: [DONE]\n\n");
            res.end();

        } else {
            // DeepSeek, GLM, etc. (OpenAI Compatible)
            let key = "";
            let baseUrl = "";

            if (engine.toLowerCase() === "deepseek") {
                key = DEEPSEEK_API_KEY.value();
                baseUrl = "https://api.deepseek.com";
            } else if (engine.toLowerCase() === "glm") {
                key = GLM_API_KEY.value();
                baseUrl = "https://open.bigmodel.cn/api/paas/v4";
            } else {
                key = DEEPSEEK_API_KEY.value();
                baseUrl = "https://api.deepseek.com";
            }

            const openai = new OpenAI({
                apiKey: key,
                baseURL: baseUrl,
            });

            logger.info(`--- CHAT INPUT (${engine.toUpperCase()}) ---`, {
                modelName,
                systemPrompt,
                messages,
                userInput
            });

            // デバッグログ: 受信したエンジンとモデルを確認
            logger.info("Chat Request params:", { engine, modelName });

            // GLMの思考モードを徹底的にオフにするためのパラメータ
            const glmDisableThinkingParams = engine === "glm" ? {
                thinking: { type: "disabled" },
                extra_body: {
                    thinking: { type: "disabled" },
                    chat_template_kwargs: { enable_thinking: false }
                }
            } : {};

            const stream = await (openai.chat.completions.create as any)({
                model: modelName,
                messages: [
                    { role: "system", content: systemPrompt },
                    ...(messages || []),
                    { role: "user", content: userInput },
                ],
                stream: true,
                stream_options: { include_usage: true },
                ...glmDisableThinkingParams,
            });

            res.setHeader("Content-Type", "text/event-stream");
            res.setHeader("Cache-Control", "no-cache");
            res.setHeader("Connection", "keep-alive");

            let fullText = "";
            let usageData = null;

            for await (const chunk of stream) {
                const text = chunk.choices[0]?.delta?.content || "";
                if (text) {
                    fullText += text;
                    res.write(`data: ${JSON.stringify({ text })}\n\n`);
                }
                if ((chunk as any).usage) {
                    usageData = (chunk as any).usage;
                }
            }

            logger.info(`--- CHAT OUTPUT (${engine.toUpperCase()}) ---`, {
                fullText,
                usage: usageData
            });

            res.write("data: [DONE]\n\n");
            res.end();
        }
    } catch (error: any) {
        logger.error("Chat Error:", error);
        res.status(500).send(error.message);
    }
});

/**
 * 日記の自動生成（ストリーミング対応）
 */
export const generateSummary = onRequest({
    region: "asia-northeast1",
    cors: true,
    timeoutSeconds: 300,
    secrets: [GEMINI_API_KEY, DEEPSEEK_API_KEY, GLM_API_KEY]
}, async (req, res) => {
    const { engine, modelName, prompt } = req.body;

    if (!engine) {
        res.status(400).send("Missing parameter: engine");
        return;
    }

    try {
        if (engine === "gemini") {
            const key = GEMINI_API_KEY.value();
            const genAI = new GoogleGenerativeAI(key);
            const model = genAI.getGenerativeModel({
                model: modelName || "gemini-1.5-flash",
            });

            const finalPrompt = prompt + "\n最後に必ず以下の形式のJSONを含めてください: {\"positive_score\": 数値}";
            logger.info("--- SUMMARY INPUT (GEMINI) ---", { prompt: finalPrompt });

            const result = await model.generateContentStream(finalPrompt);

            res.setHeader("Content-Type", "text/event-stream");
            res.setHeader("Cache-Control", "no-cache");

            let fullText = "";
            let usageMetadata = null;

            for await (const chunk of result.stream) {
                const text = chunk.text();
                fullText += text;
                if (chunk.usageMetadata) {
                    usageMetadata = chunk.usageMetadata;
                }
                res.write(`data: ${JSON.stringify({ text })}\n\n`);
            }

            logger.info("--- SUMMARY OUTPUT (GEMINI) ---", {
                fullText,
                usage: usageMetadata
            });

            const jsonMatch = fullText.match(/\{.*"positive_score".*\}/);
            let score = 50;
            if (jsonMatch) {
                try {
                    const data = JSON.parse(jsonMatch[0]);
                    score = data.positive_score;
                } catch (e) { }
            }

            res.write(`data: ${JSON.stringify({ score })}\n\n`);
            res.write("data: [DONE]\n\n");
            res.end();

        } else {
            let key = "";
            let baseUrl = "";

            if (engine.toLowerCase() === "deepseek") {
                key = DEEPSEEK_API_KEY.value();
                baseUrl = "https://api.deepseek.com";
            } else if (engine.toLowerCase() === "glm") {
                key = GLM_API_KEY.value();
                baseUrl = "https://open.bigmodel.cn/api/paas/v4";
            } else {
                // Fallback to DeepSeek
                key = DEEPSEEK_API_KEY.value();
                baseUrl = "https://api.deepseek.com";
            }

            const openai = new OpenAI({
                apiKey: key,
                baseURL: baseUrl,
            });

            logger.info(`--- SUMMARY INPUT (${engine.toUpperCase()}) ---`, { prompt });

            const tools = [
                {
                    type: "function" as const,
                    function: {
                        name: "save_daily_summary",
                        description: "ユーザーの一日のつぶやきを元に、主観的な日記形式の振り返りを作成し、感情スコアを保存します。",
                        parameters: {
                            type: "object",
                            properties: {
                                summary: {
                                    type: "string",
                                    description: "今日の出来事や心の動きを、ユーザー自身の視点（一人称）で振り返った日記形式のテキスト。",
                                },
                                positive_score: {
                                    type: "integer",
                                    description: "一日のポジティブ度の割合 (0-100)。",
                                },
                            },
                            required: ["summary", "positive_score"],
                        },
                    },
                },
            ];

            const stream = await openai.chat.completions.create({
                model: modelName,
                messages: [{ role: "user", content: prompt }],
                tools: tools,
                tool_choice: { type: "function", function: { name: "save_daily_summary" } },
                stream: true,
                stream_options: { include_usage: true },
            });

            res.setHeader("Content-Type", "text/event-stream");
            let argumentsText = "";
            let usageData = null;

            for await (const chunk of stream) {
                const delta = chunk.choices[0]?.delta;
                const toolCall = delta?.tool_calls?.[0];
                if (toolCall?.function?.arguments) {
                    const part = toolCall.function.arguments;
                    argumentsText += part;
                    res.write(`data: ${JSON.stringify({ partial_arguments: part })}\n\n`);
                }
                if ((chunk as any).usage) {
                    usageData = (chunk as any).usage;
                }
            }

            logger.info(`--- SUMMARY OUTPUT (${engine.toUpperCase()}) ---`, {
                argumentsText,
                usage: usageData
            });

            try {
                const finalData = JSON.parse(argumentsText);
                res.write(`data: ${JSON.stringify({ final: finalData })}\n\n`);
            } catch (e) {
                logger.error("Summary Parse Error:", e, argumentsText);
            }

            res.write("data: [DONE]\n\n");
            res.end();
        }
    } catch (error: any) {
        logger.error("Summary Error:", error);
        res.status(500).send(error.message);
    }
});
