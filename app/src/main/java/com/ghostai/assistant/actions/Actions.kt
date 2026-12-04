package com.ghostai.assistant.actions

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.provider.AlarmClock
import org.json.JSONObject

sealed interface GhostAction {
    data class OpenApp(val name: String) : GhostAction
    data class YouTube(val query: String) : GhostAction
    data class WhatsApp(val phone: String?, val text: String?) : GhostAction
    data class Call(val number: String, val name: String?) : GhostAction
    data class Sms(val number: String, val body: String, val name: String?) : GhostAction
    data class Alarm(val hour: Int, val minute: Int, val label: String) : GhostAction
}

object ActionParser {
    private val rx = Regex("""(?m)^\s*ACTION:\s*(\{.*\})\s*$""")

    /** Returns (text to show/speak, optional action). */
    fun split(reply: String): Pair<String, GhostAction?> {
        val m = rx.findAll(reply).lastOrNull() ?: return reply.trim() to null
        val shown = reply.replace(m.value, "").trim()
        return shown to runCatching { parse(JSONObject(m.groupValues[1])) }.getOrNull()
    }

    private fun digits(s: String?) = s?.filter { it.isDigit() || it == '+' }?.takeIf { it.length in 3..16 }

    private fun parse(j: JSONObject): GhostAction? = when (j.optString("type")) {
        "open_app" -> j.optString("name").takeIf { it.isNotBlank() }?.let { GhostAction.OpenApp(it) }
        "youtube" -> j.optString("query").takeIf { it.isNotBlank() }?.let { GhostAction.YouTube(it) }
        "whatsapp" -> GhostAction.WhatsApp(digits(j.optString("phone")), j.optString("text").ifBlank { null })
        "call" -> digits(j.optString("number"))?.let { GhostAction.Call(it, j.optString("name").ifBlank { null }) }
        "sms" -> digits(j.optString("number"))?.let { GhostAction.Sms(it, j.optString("body"), j.optString("name").ifBlank { null }) }
        "alarm" -> {
            val h = j.optInt("hour", -1); val m = j.optInt("minute", -1)
            if (h in 0..23 && m in 0..59) GhostAction.Alarm(h, m, j.optString("label", "Ghost")) else null
        }
        else -> null
    }
}

fun describe(a: GhostAction): String = when (a) {
    is GhostAction.Call -> "Ghost ${a.name ?: a.number} (${a.number}) ko call lagana chahti hai. Dialer khulega; call aap khud dabayenge."
    is GhostAction.Sms -> "SMS to ${a.name ?: a.number} (${a.number}):\n\n\"${a.body}\"\n\nMessage app khulega; bhejna aapke haath mein hai."
    is GhostAction.WhatsApp -> "WhatsApp chat ${a.phone ?: ""} khulegi. Message aap khud bhejenge."
    is GhostAction.OpenApp -> "Open ${a.name}"
    is GhostAction.YouTube -> "YouTube search: ${a.query}"
    is GhostAction.Alarm -> "Alarm %02d:%02d".format(a.hour, a.minute)
}

class ActionRunner(private val ctx: Context) {
    /** Calls, SMS and WhatsApp-to-a-number always need an explicit tap from the user first. */
    fun needsConfirmation(a: GhostAction) =
        a is GhostAction.Call || a is GhostAction.Sms || (a is GhostAction.WhatsApp && a.phone != null)

    /** Returns null on success, or a short error message. */
    fun run(a: GhostAction): String? = when (a) {
        is GhostAction.OpenApp -> openApp(a.name)
        is GhostAction.YouTube ->
            start(Intent(Intent.ACTION_VIEW, Uri.parse("https://www.youtube.com/results?search_query=" + Uri.encode(a.query))))
        is GhostAction.WhatsApp -> {
            if (a.phone == null && a.text == null) openApp("WhatsApp")
            else {
                val base = "https://wa.me/" + (a.phone?.removePrefix("+") ?: "")
                val url = if (a.text != null) base + "?text=" + Uri.encode(a.text) else base
                start(Intent(Intent.ACTION_VIEW, Uri.parse(url)).setPackage("com.whatsapp"))
                    ?.let { start(Intent(Intent.ACTION_VIEW, Uri.parse(url))) }
            }
        }
        // ACTION_DIAL / ACTION_SENDTO only open the system UI; the user presses Call / Send themselves.
        is GhostAction.Call -> start(Intent(Intent.ACTION_DIAL, Uri.parse("tel:" + Uri.encode(a.number))))
        is GhostAction.Sms -> start(Intent(Intent.ACTION_SENDTO, Uri.parse("smsto:" + Uri.encode(a.number))).putExtra("sms_body", a.body))
        is GhostAction.Alarm -> start(
            Intent(AlarmClock.ACTION_SET_ALARM)
                .putExtra(AlarmClock.EXTRA_HOUR, a.hour).putExtra(AlarmClock.EXTRA_MINUTES, a.minute)
                .putExtra(AlarmClock.EXTRA_MESSAGE, a.label).putExtra(AlarmClock.EXTRA_SKIP_UI, false)
        )
    }

    private fun openApp(name: String): String? {
        val pm = ctx.packageManager
        val launcher = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        val match = pm.queryIntentActivities(launcher, 0)
            .filter { it.loadLabel(pm).toString().contains(name, ignoreCase = true) }
            .minByOrNull { it.loadLabel(pm).length } ?: return "App nahi mila: $name"
        return start(Intent(launcher).setClassName(match.activityInfo.packageName, match.activityInfo.name))
    }

    private fun start(i: Intent): String? = try {
        ctx.startActivity(i.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)); null
    } catch (e: ActivityNotFoundException) { "Is kaam ke liye koi app nahi mili." }
}
