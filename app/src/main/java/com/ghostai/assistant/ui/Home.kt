package com.ghostai.assistant.ui

import android.Manifest
import android.content.pm.PackageManager
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.*
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.content.ContextCompat
import com.ghostai.assistant.actions.describe
import com.ghostai.assistant.data.ChatMessage

@Composable
fun HomeScreen(vm: GhostViewModel, onHistory: () -> Unit, onSettings: () -> Unit, startListening: Boolean = false) {
    val ctx = LocalContext.current
    val ui by vm.ui.collectAsState()
    val msgs by vm.messages.collectAsState()
    var input by remember { mutableStateOf("") }
    val listState = rememberLazyListState()
    LaunchedEffect(msgs.size) { if (msgs.isNotEmpty()) listState.animateScrollToItem(msgs.lastIndex) }

    val micLauncher = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { ok ->
        if (ok) vm.toggleListening() else vm.setError("Mic permission ke bina voice nahi chalegi. Text se chat kar sakte hain.")
    }
    LaunchedEffect(startListening) {
        if (startListening) {
            if (ContextCompat.checkSelfPermission(ctx, Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED) {
                vm.toggleListening()
            } else {
                micLauncher.launch(Manifest.permission.RECORD_AUDIO)
            }
        }
    }
    val onMic = {
        if (ContextCompat.checkSelfPermission(ctx, Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED) vm.toggleListening()
        else micLauncher.launch(Manifest.permission.RECORD_AUDIO)
    }
    val submit = { vm.send(input); input = "" }

    ui.pending?.let { a ->
        AlertDialog(
            onDismissRequest = vm::cancelPending,
            title = { Text("Confirm karein") },
            text = { Text(describe(a)) },
            confirmButton = { TextButton(vm::confirmPending) { Text("Haan, aage badho") } },
            dismissButton = { TextButton(vm::cancelPending) { Text("Cancel") } },
            containerColor = Panel
        )
    }

    Column(
        Modifier.fillMaxSize().background(Brush.verticalGradient(listOf(Bg, Color(0xFF0C0622))))
            .statusBarsPadding().navigationBarsPadding().imePadding()
    ) {
        Row(Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 4.dp), verticalAlignment = Alignment.CenterVertically) {
            Text("G H O S T", color = Cyan, fontSize = 18.sp, modifier = Modifier.weight(1f))
            IconButton(onHistory) { Icon(Icons.Filled.History, "History", tint = Cyan) }
            IconButton(onSettings) { Icon(Icons.Filled.Settings, "Settings", tint = Purple) }
        }
        Box(Modifier.fillMaxWidth(), contentAlignment = Alignment.Center) { GhostOrb(ui.phase, 170.dp) }
        Text(
            when (ui.phase) {
                Phase.LISTENING -> ui.partial.ifBlank { "Sun rahi hoon..." }
                Phase.THINKING -> "Soch rahi hoon..."
                Phase.SPEAKING -> "Bol rahi hoon..."
                Phase.IDLE -> "Mic dabayein ya type karein"
            },
            color = Color.White.copy(0.8f), textAlign = TextAlign.Center, fontSize = 14.sp,
            modifier = Modifier.fillMaxWidth().padding(horizontal = 24.dp, vertical = 6.dp)
        )
        ui.error?.let {
            Text(it, color = Color(0xFFFF6B9D), fontSize = 13.sp, textAlign = TextAlign.Center,
                modifier = Modifier.fillMaxWidth().padding(horizontal = 24.dp))
        }
        LazyColumn(Modifier.weight(1f).padding(horizontal = 12.dp), state = listState, verticalArrangement = Arrangement.spacedBy(8.dp)) {
            items(msgs, key = { it.id }) { Bubble(it) }
        }
        Row(Modifier.fillMaxWidth().padding(10.dp), verticalAlignment = Alignment.CenterVertically) {
            OutlinedTextField(
                input, { input = it }, Modifier.weight(1f), placeholder = { Text("Ghost se kuch bhi poochein...") },
                shape = RoundedCornerShape(24.dp), maxLines = 3,
                keyboardOptions = KeyboardOptions(imeAction = ImeAction.Send),
                keyboardActions = KeyboardActions(onSend = { submit() }),
                colors = OutlinedTextFieldDefaults.colors(focusedBorderColor = Cyan, unfocusedBorderColor = Purple.copy(0.5f))
            )
            if (input.isNotBlank()) IconButton({ submit() }) { Icon(Icons.Filled.Send, "Send", tint = Cyan) }
            Spacer(Modifier.width(6.dp))
            Box(
                Modifier.size(56.dp).clip(CircleShape)
                    .background(Brush.linearGradient(listOf(Cyan, Purple)))
                    .border(1.dp, Color.White.copy(0.4f), CircleShape),
                contentAlignment = Alignment.Center
            ) {
                IconButton({ onMic() }) {
                    Icon(if (ui.phase == Phase.LISTENING) Icons.Filled.Stop else Icons.Filled.Mic, "Mic", tint = Color.Black)
                }
            }
        }
    }
}

@Composable
fun Bubble(m: ChatMessage) {
    val user = m.role == "user"
    Box(Modifier.fillMaxWidth(), contentAlignment = if (user) Alignment.CenterEnd else Alignment.CenterStart) {
        Column(
            Modifier.widthIn(max = 320.dp).clip(RoundedCornerShape(16.dp))
                .background(if (user) Purple.copy(0.28f) else Panel)
                .border(1.dp, (if (user) Purple else Cyan).copy(0.5f), RoundedCornerShape(16.dp))
                .padding(12.dp)
        ) {
            m.text.split("```").forEachIndexed { i, part ->
                if (i % 2 == 1) {
                    val code = part.substringAfter('\n', part).trimEnd()
                    Text(
                        highlight(code), fontFamily = FontFamily.Monospace, fontSize = 12.sp,
                        modifier = Modifier.fillMaxWidth().clip(RoundedCornerShape(8.dp)).background(Color.Black).padding(8.dp)
                    )
                } else if (part.isNotBlank()) Text(part.trim(), fontSize = 15.sp)
            }
        }
    }
}

private val KEYWORDS = Regex("\\b(fun|val|var|class|object|interface|if|else|for|while|return|import|package|when|in|is|null|true|false|def|print|const|let|function|public|private|void|int|new|try|catch|override)\\b")

fun highlight(code: String) = buildAnnotatedString {
    append(code)
    fun mark(rx: Regex, c: Color) = rx.findAll(code).forEach { addStyle(SpanStyle(color = c), it.range.first, it.range.last + 1) }
    mark(Regex("\\b\\d+(\\.\\d+)?\\b"), Color(0xFFFFB86C))
    mark(KEYWORDS, Color(0xFFD28BFF))
    mark(Regex("\"[^\"\\n]*\"|'[^'\\n]*'"), Color(0xFF7CFFB2))
    mark(Regex("//.*|#.*"), Color(0xFF7A7A9A))
}
