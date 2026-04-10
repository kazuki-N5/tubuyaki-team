import { onRequest } from "firebase-functions/v2/https";
import * as logger from "firebase-functions/logger";
import { GoogleGenerativeAI, HarmCategory, HarmBlockThreshold } from "@google/generative-ai";
import OpenAI from "openai";

/**
 * AIとのチャット（ストリーミング対応）
 */
export const chat = onRequest({ cors: true, timeoutSeconds: 300 }, async (req, res) => {
    const { engine, apiKey, baseUrl, modelName, systemPrompt, messages, userInput } = req.body;

    if (!apiKey || !engine) {
        res.status(400).send("Missing parameters: apiKey or engine");
        return;
    }

    try {
        if (engine === "gemini") {
            const genAI = new GoogleGenerativeAI(apiKey);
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

            const history = (messages || []).map((msg: any) => ({
                role: msg.role === "assistant" ? "model" : "user",
                parts: [{ text: msg.content }],
            }));

            const chatSession = model.startChat({ history });
            const result = await chatSession.sendMessageStream(userInput);

            res.setHeader("Content-Type", "text/event-stream");
            res.setHeader("Cache-Control", "no-cache");
            res.setHeader("Connection", "keep-alive");

            for await (const chunk of result.stream) {
                const text = chunk.text();
                res.write(`data: ${JSON.stringify({ text })}\n\n`);
            }
            res.write("data: [DONE]\n\n");
            res.end();

        } else {
            // DeepSeek, GLM, etc. (OpenAI Compatible)
            const openai = new OpenAI({
                apiKey: apiKey,
                baseURL: baseUrl || undefined,
            });

            const stream = await openai.chat.completions.create({
                model: modelName,
                messages: [
                    { role: "system", content: systemPrompt },
                    ...(messages || []),
                    { role: "user", content: userInput },
                ],
                stream: true,
            });

            res.setHeader("Content-Type", "text/event-stream");
            res.setHeader("Cache-Control", "no-cache");
            res.setHeader("Connection", "keep-alive");

            for await (const chunk of stream) {
                const text = chunk.choices[0]?.delta?.content || "";
                if (text) {
                    res.write(`data: ${JSON.stringify({ text })}\n\n`);
                }
            }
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
export const generateSummary = onRequest({ cors: true, timeoutSeconds: 300 }, async (req, res) => {
    const { engine, apiKey, baseUrl, modelName, prompt } = req.body;

    if (!apiKey || !engine) {
        res.status(400).send("Missing parameters: apiKey or engine");
        return;
    }

    try {
        // 日記生成は構造化データが必要なため、一度生成してから返すか、ツール呼び出しを行う。
        // ユーザーのリクエスト通りストリーミングを考慮しつつ、最終的にスコアも返す。

        const openai = new OpenAI({
            apiKey: apiKey,
            baseURL: baseUrl || undefined,
        });

        // ツール定義（DeepSeekなどのOpenAI互換用）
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

        if (engine === "gemini") {
            // Geminiの場合の構造化出力（現在は簡易的にJSONレスポンスを期待するプロンプト、またはgenerateContentを使用）
            const genAI = new GoogleGenerativeAI(apiKey);
            const model = genAI.getGenerativeModel({
                model: modelName || "gemini-2.5-flash",
            });

            // Geminiでは現在ツールストリーミングが少し複雑なため、通常のgenerateContentを使用するか、
            // ユーザーの要望に合わせてストリームしつつ最後にJSONをパースする形にする。
            // ここでは要件に従い、ストリーミングでテキストを返しつつ、最後にスコアを付与する。

            const result = await model.generateContentStream(prompt + "\n最後に必ず以下の形式のJSONを含めてください: {\"positive_score\": 数値}");

            res.setHeader("Content-Type", "text/event-stream");
            res.setHeader("Cache-Control", "no-cache");

            let fullText = "";
            for await (const chunk of result.stream) {
                const text = chunk.text();
                fullText += text;
                res.write(`data: ${JSON.stringify({ text })}\n\n`);
            }

            // JSON部分の抽出（簡易的）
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
            // OpenAI / DeepSeek
            // ストリーミングでツール（関数呼び出し）を使う場合、引数が少しずつ届く
            const stream = await openai.chat.completions.create({
                model: modelName,
                messages: [{ role: "user", content: prompt }],
                tools: tools,
                tool_choice: { type: "function", function: { name: "save_daily_summary" } },
                stream: true,
            });

            res.setHeader("Content-Type", "text/event-stream");
            let argumentsText = "";

            for await (const chunk of stream) {
                const delta = chunk.choices[0]?.delta;
                const toolCall = delta?.tool_calls?.[0];
                if (toolCall?.function?.arguments) {
                    const part = toolCall.function.arguments;
                    argumentsText += part;

                    // summaryプロパティの中身が届き始めたら、それをテキストとしてストリームする
                    // (簡易的な実装。本来はJSONパーサでsummaryフィールドのみを抽出してストリームするのが望ましい)
                    res.write(`data: ${JSON.stringify({ partial_arguments: part })}\n\n`);
                }
            }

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
