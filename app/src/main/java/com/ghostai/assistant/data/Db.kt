package com.ghostai.assistant.data

import android.content.Context
import androidx.room.*
import kotlinx.coroutines.flow.Flow

@Entity(tableName = "messages")
data class ChatMessage(
    @PrimaryKey(autoGenerate = true) val id: Long = 0,
    val role: String, // "user" or "model"
    val text: String,
    val ts: Long = System.currentTimeMillis()
)

@Dao
interface ChatDao {
    @Query("SELECT * FROM messages ORDER BY ts ASC, id ASC") fun all(): Flow<List<ChatMessage>>
    @Query("SELECT * FROM messages ORDER BY ts DESC, id DESC LIMIT :n") suspend fun recent(n: Int): List<ChatMessage>
    @Insert suspend fun insert(m: ChatMessage)
    @Query("DELETE FROM messages") suspend fun clear()
}

@Database(entities = [ChatMessage::class], version = 1, exportSchema = false)
abstract class GhostDb : RoomDatabase() {
    abstract fun chat(): ChatDao
    companion object {
        fun build(c: Context) = Room.databaseBuilder(c.applicationContext, GhostDb::class.java, "ghost.db").build()
    }
}
