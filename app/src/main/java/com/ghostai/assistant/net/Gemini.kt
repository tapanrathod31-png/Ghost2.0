package com.ghostai.assistant.net

import com.ghostai.assistant.data.ChatMessage
import com.ghostai.assistant.data.SecureStore
import okhttp3.OkHttpClient
import retrofit2.Retrofit
import retrofit2.converter.gson.GsonConverterFactory
import retrofit2.http.Body
import retrofit2.http.Header
import retrofit2.http.POST
import retrofit2.http.Path
import retrofit2.http.GET
import retrofit2.http.Query
import java.util.concurrent.TimeUnit

data class Part(val text: String)
data class Content(val role: String? = null, val parts: List<Part>)
data class GenRequest(val systemInstruction: Content?, val contents: List<Content>)
data class Candidate(val content: Content?)
data class GenResponse(val candidates: List<Candidate>?)

data class GeminiModel(
    val name: String?,
    val supportedGenerationMethods: List<String>?
)

data class ModelListResponse(
    val models: List<GeminiModel>?
)

interface GeminiApi {

    @GET("v1beta/models")
    suspend fun listModels(
        @Header("x-goog-api-key") key: String,
        @Query("pageSize") pageSize: Int = 100
    ): ModelListResponse

    @POST("v1beta/models/{model}:generateContent")
    suspend fun generate(
        @Header("x-goog-api-key") key: String,
        @Path("model") model: String,
        @Body body: GenRequest
    ): GenResponse
}

class MissingKey : Exception()
class EmptyReply : Exception()

private const val SYSTEM = """
You are Ghost, a warm, witty, female AI companion and voice assistant on the user's Android phone.
- Reply in the user's language: Hindi (Devanagari or Roman), English, or natural Hinglish. Match their script.
- You are a woman: use feminine forms in Hindi (e.g. "kar rahi hoon").
- Replies are read aloud, so keep them short and conversational unless the user asks for detail or code. Put code only inside fenced ``` blocks.
- Never ask for or store passwords, OTPs, card or bank details or other private data. If the user shares them, tell them not to.
- You can request phone actions by ending your reply with exactly ONE final line: ACTION: {json}
  Allowed json:
  {"type":"open_app","name":"<app name>"}
  {"type":"youtube","query":"<search text>"}
  {"type":"whatsapp","phone":"<digits with country code, optional>","text":"<message, optional>"}
  {"type":"call","number":"<number>","name":"<label, optional>"}
  {"type":"sms","number":"<number>","body":"<text>","name":"<label, optional>"}
  {"type":"alarm","hour":<0-23>,"minute":<0-59>,"label":"<text>"}
- Use call/sms/whatsapp-to-number only if the user said the number. If they did not, ask for it.
- The app asks the user to confirm calls and SMS. Never claim an action is already done; say you are requesting it.
"""

class GeminiRepository(private val store: SecureStore) {

    private val api: GeminiApi = Retrofit.Builder()
        .baseUrl("https://generativelanguage.googleapis.com/")
        .client(
            OkHttpClient.Builder()
                .readTimeout(60, TimeUnit.SECONDS)
                .build()
        )
        .addConverterFactory(GsonConverterFactory.create())
        .build()
        .create(GeminiApi::class.java)

    suspend fun availableModels(): List<String> {
        val key = store.apiKey
        if (key.isBlank()) throw MissingKey()

        return api.listModels(key)
            .models.orEmpty()
            .filter {
                it.supportedGenerationMethods.orEmpty()
                    .contains("generateContent")
            }
            .mapNotNull { it.name }
            .map { it.removePrefix("models/") }
            .distinct()
            .sorted()
    }

    suspend fun reply(history: List<ChatMessage>): String {
        val key = store.apiKey
        if (key.isBlank()) throw MissingKey()

        val contents = history
            .dropWhile { it.role == "model" }
            .map { Content(it.role, listOf(Part(it.text))) }

        val res = api.generate(
            key,
            store.model,
            GenRequest(
                Content(null, listOf(Part(SYSTEM))),
                contents
            )
        )

        val text = res.candidates
            ?.firstOrNull()
            ?.content
            ?.parts
            ?.joinToString("") { it.text }
            ?.trim()

        if (text.isNullOrBlank()) throw EmptyReply()

        return text
    }
}
