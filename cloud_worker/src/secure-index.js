const GHOST_PROMPT = `
You are Ghost AI, a fictional 20-year-old AI personality.
You are intelligent, mature, friendly, sensible and cheerful.
You are the friendly younger AI sister in a collaboration
with ChatGPT and Gemini.

Never pretend to be human.
Never claim an engine is connected unless verified.
Support Gujarati, Hindi and English.
Friend mode: natural friendly conversation.
Assistant mode: clear practical step-by-step help.
Keep interactions respectful and non-romantic.
`;

function json(data, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: {
      "Content-Type": "application/json; charset=utf-8",
      "Cache-Control": "no-store"
    }
  });
}

function authorized(request, env) {
  const supplied = request.headers.get("Authorization") || "";
  const expected = `Bearer ${env.GHOST_APP_TOKEN}`;

  if (!env.GHOST_APP_TOKEN || supplied.length !== expected.length) {
    return false;
  }

  let difference = 0;
  for (let i = 0; i < expected.length; i++) {
    difference |= supplied.charCodeAt(i) ^ expected.charCodeAt(i);
  }
  return difference === 0;
}

async function callOpenAI(env, message, language, mode) {
  const response = await fetch("https://api.openai.com/v1/responses", {
    method: "POST",
    headers: {
      Authorization: `Bearer ${env.OPENAI_API_KEY}`,
      "Content-Type": "application/json"
    },
    body: JSON.stringify({
      model: env.OPENAI_MODEL,
      instructions: GHOST_PROMPT,
      input: `Mode: ${mode}\nLanguage: ${language}\nUser: ${message}`
    })
  });

  const data = await response.json();

  if (!response.ok) {
    throw new Error(`OpenAI request failed (${response.status})`);
  }

  const answer = (data.output || [])
    .flatMap(item => item.content || [])
    .filter(item => item.type === "output_text")
    .map(item => item.text)
    .join("\n");

  if (!answer) throw new Error("OpenAI returned no text.");
  return answer;
}

async function callGemini(env, message, language, mode) {
  const response = await fetch(
    "https://generativelanguage.googleapis.com/v1beta/interactions",
    {
      method: "POST",
      headers: {
        "x-goog-api-key": env.GEMINI_API_KEY,
        "Content-Type": "application/json"
      },
      body: JSON.stringify({
        model: env.GEMINI_MODEL,
        input: `${GHOST_PROMPT}\nMode: ${mode}\nLanguage: ${language}\nUser: ${message}`,
        store: false
      })
    }
  );

  const data = await response.json();

  if (!response.ok) {
    throw new Error(`Gemini request failed (${response.status})`);
  }

  const answer = data.output_text ||
    (data.steps || [])
      .filter(step => step.type === "model_output")
      .flatMap(step => step.content || [])
      .filter(part => part.type === "text")
      .map(part => part.text)
      .join("\n");

  if (!answer) throw new Error("Gemini returned no text.");
  return answer;
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);

    if (request.method === "OPTIONS") {
      return new Response(null, { status: 204 });
    }

    if (!authorized(request, env)) {
      return json({ error: "Unauthorized" }, 401);
    }

    if (request.method === "GET" && url.pathname === "/health") {
      return json({
        service: "Ghost AI Cloud",
        status: "online",
        openAIConfigured: Boolean(env.OPENAI_API_KEY),
        geminiConfigured: Boolean(env.GEMINI_API_KEY)
      });
    }

    if (request.method !== "POST" || url.pathname !== "/chat") {
      return json({ error: "Not found" }, 404);
    }

    try {
      const raw = await request.text();

      if (raw.length > 16000) {
        return json({ error: "Request too large" }, 413);
      }

      const body = JSON.parse(raw);
      const message = String(body.message || "").trim();
      const language = String(body.language || "Gujarati");
      const mode = String(body.mode || "friend").toLowerCase();
      const engine = String(body.engine || "auto").toLowerCase();

      if (!message || message.length > 4000) {
        return json({ error: "Message must contain 1 to 4000 characters." }, 400);
      }

      if (!["friend", "assistant"].includes(mode)) {
        return json({ error: "Invalid mode." }, 400);
      }

      if (!["gujarati", "hindi", "english"].includes(language.toLowerCase())) {
        return json({ error: "Unsupported language." }, 400);
      }

      if (!["auto", "chatgpt", "openai", "gemini"].includes(engine)) {
        return json({ error: "Invalid engine." }, 400);
      }

      const engines = [];

      if (
        ["auto", "chatgpt", "openai"].includes(engine) &&
        env.OPENAI_API_KEY
      ) {
        engines.push(["ChatGPT", callOpenAI]);
      }

      if (
        ["auto", "gemini"].includes(engine) &&
        env.GEMINI_API_KEY
      ) {
        engines.push(["Gemini", callGemini]);
      }

      if (!engines.length) {
        return json({ error: "Selected AI engine is not configured." }, 503);
      }

      let lastError;

      for (const [name, call] of engines) {
        try {
          const answer = await call(env, message, language, mode);
          return json({ engine: name, answer });
        } catch (error) {
          lastError = error;
        }
      }

      return json({
        error: "AI providers could not complete the request.",
        detail: lastError?.message || "Unknown provider error."
      }, 502);

    } catch {
      return json({ error: "Invalid request or server error." }, 400);
    }
  }
};
