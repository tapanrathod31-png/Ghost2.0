package com.ghostai.assistant.net

import com.ghostai.assistant.data.ChatMessage
import com.ghostai.assistant.data.SecureStore
import okhttp3.OkHttpClient
import retrofit2.Retrofit
import retrofit2.converter.gson.GsonConverterFactory
import retrofit2.http.Body
import retrofit2.http.GET
import retrofit2.http.Header
import retrofit2.http.POST
import retrofit2.http.Path
import retrofit2.http.Query
import java.util.concurrent.TimeUnit

data class Part(val text: String)

data class Content(
    val role: String? = null,
    val parts: List<Part>
)

data class GenRequest(
    val systemInstruction: Content,
    val contents: List<Content>
)

data class Candidate(val content: Content?)

data class GenResponse(
    val candidates: List<Candidate>?
)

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
class InvalidModel : Exception()

private const val DEFAULT_MODEL = "gemini-flash-latest"

private const val SYSTEM = """
You are Ghost, a warm, witty female AI companion and voice assistant.
- Reply in the user's language: Gujarati, Hindi, English or Hinglish.
- Match the user's language and script.
- Use feminine forms when speaking Hindi.
- Keep spoken replies conversational and concise unless detail is requested.
- Never ask for passwords, OTPs, or banking credentials.
- Phone actions must use the supported ACTION format.
- Never claim an action is completed before confirmation.
"""

class GeminiRepository(private val store: SecureStore) {

    private val api: GeminiApi = Retrofit.Builder()
        .baseUrl("https://generativelanguage.googleapis.com/")
        .client(
            OkHttpClient.Builder()
                .connectTimeout(30, TimeUnit.SECONDS)
                .readTimeout(60, TimeUnit.SECONDS)
                .writeTimeout(30, TimeUnit.SECONDS)
                .build()
        )
        .addConverterFactory(GsonConverterFactory.create())
        .build()
        .create(GeminiApi::class.java)

    private fun cleanModelName(name: String): String {
        return name.trim().removePrefix("models/").trim()
    }

    suspend fun availableModels(): List<String> {
        val key = store.apiKey.trim()
        if (key.isBlank()) throw MissingKey()

        return api.listModels(key)
            .models.orEmpty()
            .filter {
                it.supportedGenerationMethods.orEmpty()
                    .contains("generateContent")
            }
            .mapNotNull { it.name }
            .map { cleanModelName(it) }
            .filter { it.isNotBlank() }
            .distinct()
            .sorted()
    }

    suspend fun reply(history: List<ChatMessage>): String {
        val key = store.apiKey.trim()
        if (key.isBlank()) throw MissingKey()

        val model = cleanModelName(
            store.model.ifBlank { DEFAULT_MODEL }
        )

        if (model.isBlank()) throw InvalidModel()

        val contents = history
            .filter { it.role == "user" || it.role == "model" }
            .filter { it.text.isNotBlank() }
            .map {
                Content(
                    role = it.role,
                    parts = listOf(Part(it.text))
                )
            }
            .dropWhile { it.role == "model" }

        if (contents.isEmpty()) throw EmptyReply()

        val request = GenRequest(
            systemInstruction = Content(
                parts = listOf(Part(SYSTEM.trimIndent()))
            ),
            contents = contents
        )

        val response = api.generate(
            key = key,
            model = model,
            body = request
        )

        val answer = response.candidates
            ?.firstOrNull()
            ?.content
            ?.parts
            ?.map { it.text }
            ?.joinToString("")
            ?.trim()

        if (answer.isNullOrBlank()) throw EmptyReply()

        return answer
    }
}
