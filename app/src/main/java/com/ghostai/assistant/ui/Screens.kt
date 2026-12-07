package com.ghostai.assistant.ui

import android.Manifest
import android.content.pm.PackageManager
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

@Composable
fun OnboardingScreen(onDone: () -> Unit) {
    val micLauncher = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { onDone() }
    Column(Modifier.fillMaxSize().background(Bg).statusBarsPadding().navigationBarsPadding().padding(24.dp).verticalScroll(rememberScrollState())) {
        Box(Modifier.fillMaxWidth(), contentAlignment = Alignment.Center) { GhostOrb(Phase.IDLE, 180.dp) }
        Text("Namaste, main Ghost hoon", fontSize = 24.sp, color = Cyan)
        Spacer(Modifier.height(8.dp))
        Text("Shuru karne se pehle, yeh jaan lein ki main kya karti hoon aur kya nahi:")
        Spacer(Modifier.height(16.dp))
        InfoCard("Microphone", "Sirf tab use hota hai jab aap mic button dabate hain. Awaaz ko Android ki speech service text mein badalti hai; phone ke hisaab se yeh Google ke servers par jaa sakti hai.")
        InfoCard("Internet + Gemini", "Aapke messages Google Gemini ko bheje jaate hain jawab ke liye. Aapki API key sirf is phone par encrypted rehti hai.")
        InfoCard("Actions", "Call aur SMS tabhi hote hain jab aap confirm karein, aur phir bhi aap khud Call/Send dabate hain. Main password, OTP ya bank details nahi maangti.")
        InfoCard("Baad ke stages", "Camera, gallery aur files ki permission tab maangi jayegi jab woh features aayenge.")
        Spacer(Modifier.height(12.dp))
        Button({ micLauncher.launch(Manifest.permission.RECORD_AUDIO) }, Modifier.fillMaxWidth()) { Text("Mic allow karein") }
        TextButton(onDone, Modifier.fillMaxWidth()) { Text("Abhi nahi, sirf text use karunga") }
    }
}

@Composable
private fun InfoCard(title: String, body: String) {
    Card(Modifier.fillMaxWidth().padding(vertical = 5.dp), colors = CardDefaults.cardColors(containerColor = Panel)) {
        Column(Modifier.padding(14.dp)) {
            Text(title, color = Purple, fontSize = 15.sp)
            Spacer(Modifier.height(4.dp))
            Text(body, fontSize = 13.sp, color = Color.White.copy(0.85f))
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun HistoryScreen(vm: GhostViewModel, onBack: () -> Unit) {
    val msgs by vm.messages.collectAsState()
    var confirm by remember { mutableStateOf(false) }
    if (confirm) AlertDialog(
        onDismissRequest = { confirm = false }, containerColor = Panel,
        title = { Text("Poori history delete karein?") },
        confirmButton = { TextButton({ vm.clearHistory(); confirm = false }) { Text("Delete") } },
        dismissButton = { TextButton({ confirm = false }) { Text("Cancel") } }
    )
    Scaffold(
        containerColor = Bg,
        topBar = {
            TopAppBar(
                title = { Text("Chat history") },
                navigationIcon = { IconButton(onBack) { Icon(Icons.AutoMirrored.Filled.ArrowBack, "Back") } },
                actions = { TextButton({ confirm = true }, enabled = msgs.isNotEmpty()) { Text("Clear") } },
                colors = TopAppBarDefaults.topAppBarColors(containerColor = Bg, titleContentColor = Cyan, navigationIconContentColor = Cyan, actionIconContentColor = Cyan)
            )
        }
    ) { pad ->
        LazyColumn(Modifier.padding(pad).padding(horizontal = 12.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            items(msgs.reversed(), key = { it.id }) { Bubble(it) }
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun SettingsScreen(vm: GhostViewModel, onBack: () -> Unit) {
    val s = vm.store
    var key by remember { mutableStateOf(s.apiKey) }
    var model by remember { mutableStateOf(s.model) }
    var lang by remember { mutableStateOf(s.language) }
    var speak by remember { mutableStateOf(s.speakReplies) }
    var cont by remember { mutableStateOf(s.continuous) }
    var wake by remember { mutableStateOf(s.wakeWordEnabled) }
    val context = LocalContext.current
    val wakePermissionLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.RequestPermission()
    ) { granted ->
        wake = granted
        vm.setWakeWordEnabled(granted)
    }
    var saved by remember { mutableStateOf(false) }
    Scaffold(
        containerColor = Bg,
        topBar = {
            TopAppBar(
                title = { Text("Settings") },
                navigationIcon = { IconButton(onBack) { Icon(Icons.AutoMirrored.Filled.ArrowBack, "Back") } },
                colors = TopAppBarDefaults.topAppBarColors(containerColor = Bg, titleContentColor = Cyan, navigationIconContentColor = Cyan)
            )
        }
    ) { pad ->
        Column(Modifier.padding(pad).padding(16.dp).verticalScroll(rememberScrollState()), verticalArrangement = Arrangement.spacedBy(12.dp)) {
            Text("Gemini brain", color = Purple)
            OutlinedTextField(key, { key = it; saved = false }, Modifier.fillMaxWidth(), label = { Text("Gemini API key") },
                visualTransformation = PasswordVisualTransformation(), singleLine = true)
            OutlinedTextField(model, { model = it; saved = false }, Modifier.fillMaxWidth(), label = { Text("Model") }, singleLine = true)
            Text("Voice", color = Purple)
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                FilterChip(lang == "hi-IN", { lang = "hi-IN"; saved = false }, { Text("Hindi / Hinglish") })
                FilterChip(lang == "en-IN", { lang = "en-IN"; saved = false }, { Text("English (India)") })
            }
            SwitchRow("Jawab bolkar sunayein", speak) { speak = it; saved = false }
            SwitchRow("Continuous conversation", cont) { cont = it; saved = false }
            SwitchRow("Hey Ghost wake word", wake) { enabled ->
                if (!enabled) {
                    wake = false
                    vm.setWakeWordEnabled(false)
                } else if (
                    context.checkSelfPermission(Manifest.permission.RECORD_AUDIO) ==
                    PackageManager.PERMISSION_GRANTED
                ) {
                    wake = true
                    vm.setWakeWordEnabled(true)
                } else {
                    wakePermissionLauncher.launch(Manifest.permission.RECORD_AUDIO)
                }
            }
            Text(
                "Wake Word app khuli rehne par sunega. Background listening abhi enabled nahi hai.",
                fontSize = 12.sp,
                color = Color.White.copy(0.75f)
            )
            Button({
                s.apiKey = key; s.model = model.ifBlank { "gemini-flash-latest" }; s.language = lang
                s.speakReplies = speak; s.continuous = cont; saved = true
            }, Modifier.fillMaxWidth()) { Text(if (saved) "Saved" else "Save") }
            Text("Privacy", color = Purple)
            Text("Chat history sirf is phone ke Room database mein hai (History screen se delete karein). Key encrypted store mein hai. Ghost call/SMS bina aapki confirmation ke nahi karta.",
                fontSize = 13.sp, color = Color.White.copy(0.8f))
        }
    }
}

@Composable
private fun SwitchRow(label: String, value: Boolean, onChange: (Boolean) -> Unit) {
    Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
        Text(label, Modifier.weight(1f)); Switch(value, onChange)
    }
}
