import { onRequest } from "firebase-functions/v2/https";
import * as logger from "firebase-functions/logger";
import { GoogleGenerativeAI, HarmCategory, HarmBlockThreshold } from "@google/generative-ai";
import OpenAI from "openai";
import { defineSecret } from "firebase-functions/params";

// Secretの定義
const GEMINI_API_KEY = defineSecret("GEMINI_API_KEY");
const DEEPSEEK_API_KEY = defineSecret("DEEPSEEK_API_KEY");
const GLM_API_KEY = defineSecret("GLM_API_KEY");
const XAI_API_KEY = defineSecret("XAI_API_KEY");

/**
 * 画像分析 (Gemini 2.0 Flash Lite)
 */
export const analyzeImage = onRequest({
    region: "asia-northeast1",
    cors: true,
    timeoutSeconds: 300,
    secrets: [GEMINI_API_KEY]
}, async (req, res) => {
    const { image, prompt } = req.body;

    if (!image) {
        res.status(400).send("Missing parameter: image (base64)");
        return;
    }

    try {
        const key = GEMINI_API_KEY.value();
        const genAI = new GoogleGenerativeAI(key);
        const model = genAI.getGenerativeModel({
            model: "gemini-2.0-flash-lite-preview-02-05", // 最新のGemini 2.0 Flash Lite
        });

        logger.info("--- IMAGE ANALYSIS INPUT ---", { prompt });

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
        logger.info("--- IMAGE ANALYSIS OUTPUT ---", { text });

        res.json({ text });

    } catch (error: any) {
        logger.error("Image Analysis Error:", error);
        res.status(500).send(error.message);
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
    const { prompt, model, aspectRatio, image_url } = req.body;

    if (!prompt) {
        res.status(400).send("Missing parameter: prompt");
        return;
    }

    try {
        const key = XAI_API_KEY.value();
        
        logger.info("--- IMAGE GENERATION INPUT ---", {
            prompt,
            model: model || "grok-imagine-image",
            aspectRatio,
            has_image: !!image_url
        });

        // OpenAI SDKの images.generate は image_url を受け付けない可能性があるため、直接 fetch を使用するか
        // もしくは axios 等でリクエストを投げる。ここでは fetch 的な挙動を行うために OpenAI インスタンスを使わず直接リクエスト。
        const response = await fetch("https://api.x.ai/v1/images/generations", {
            method: "POST",
            headers: {
                "Authorization": `Bearer ${key}`,
                "Content-Type": "application/json"
            },
            body: JSON.stringify({
                model: model || "grok-imagine-image",
                prompt: prompt,
                response_format: "b64_json",
                aspect_ratio: aspectRatio || "9:19.5",
                image_url: image_url // 画像を渡すことで Image-to-Image (編集) として機能
            })
        });

        if (!response.ok) {
            const errorText = await response.text();
            throw new Error(`xAI API Error: ${response.status} ${errorText}`);
        }

        const data = await response.json() as any;
        const b64Data = data.data?.[0]?.b64_json;

        if (!b64Data) {
            throw new Error("No image data received from xAI");
        }

        logger.info("--- IMAGE GENERATION SUCCESS ---");

        res.json({ b64_json: b64Data });

    } catch (error: any) {
        logger.error("Image Generation Error:", error);
        res.status(500).send(error.message);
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

            if (engine === "deepseek") {
                key = DEEPSEEK_API_KEY.value();
                baseUrl = "https://api.deepseek.com";
            } else if (engine === "glm") {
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

            if (engine === "deepseek") {
                key = DEEPSEEK_API_KEY.value();
                baseUrl = "https://api.deepseek.com";
            } else if (engine === "glm") {
                key = GLM_API_KEY.value();
                baseUrl = "https://open.bigmodel.cn/api/paas/v4";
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
