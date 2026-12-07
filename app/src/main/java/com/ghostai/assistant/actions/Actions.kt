package com.ghostai.assistant.actions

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

    private fun clean(value: String?, limit: Int): String? =
        value?.trim()?.takeIf { it.isNotBlank() }?.take(limit)

    private fun digits(value: String?): String? =
        value?.filter { it.isDigit() || it == '+' }
            ?.takeIf { it.length in 3..16 }

    fun split(reply: String): Pair<String, GhostAction?> {
        val match = rx.findAll(reply).lastOrNull()
            ?: return reply.trim() to null

        val action = runCatching {
            parse(JSONObject(match.groupValues[1]))
        }.getOrNull()

        // Keep invalid action text visible instead of hiding it.
        if (action == null) return reply.trim() to null

        return reply.replaceRange(match.range, "").trim() to action
    }

    private fun parse(j: JSONObject): GhostAction? =
        when (j.optString("type")) {

            "open_app" ->
                clean(j.optString("name"), 80)
                    ?.let { GhostAction.OpenApp(it) }

            "youtube" ->
                clean(j.optString("query"), 300)
                    ?.let { GhostAction.YouTube(it) }

            "whatsapp" -> {
                val phone = digits(j.optString("phone"))
                val text = clean(j.optString("text"), 2000)

                if (phone == null && text == null) {
                    GhostAction.WhatsApp(null, null)
                } else {
                    GhostAction.WhatsApp(phone, text)
                }
            }

            "call" ->
                digits(j.optString("number"))
                    ?.let {
                        GhostAction.Call(
                            it,
                            clean(j.optString("name"), 80)
                        )
                    }

            "sms" -> {
                val number = digits(j.optString("number"))
                val body = clean(j.optString("body"), 4000)

                if (number != null && body != null) {
                    GhostAction.Sms(
                        number,
                        body,
                        clean(j.optString("name"), 80)
                    )
                } else null
            }

            "alarm" -> {
                val hour = j.optInt("hour", -1)
                val minute = j.optInt("minute", -1)

                if (hour in 0..23 && minute in 0..59) {
                    GhostAction.Alarm(
                        hour,
                        minute,
                        clean(j.optString("label"), 100) ?: "Ghost"
                    )
                } else null
            }

            else -> null
        }
}

fun describe(a: GhostAction): String = when (a) {
    is GhostAction.Call ->
        "Ghost ${a.name ?: a.number} (${a.number}) ko call lagana chahti hai. Dialer khulega; call aap khud dabayenge."

    is GhostAction.Sms ->
        "SMS to ${a.name ?: a.number} (${a.number}):\n\n\"${a.body}\"\n\nMessage app khulega; bhejna aapke haath mein hai."

    is GhostAction.WhatsApp ->
        "WhatsApp chat ${a.phone ?: ""} khulegi. Message aap khud bhejenge."

    is GhostAction.OpenApp ->
        "Open ${a.name}"

    is GhostAction.YouTube ->
        "YouTube search: ${a.query}"

    is GhostAction.Alarm ->
        "Alarm %02d:%02d".format(a.hour, a.minute)
}

class ActionRunner(private val ctx: Context) {

    fun needsConfirmation(a: GhostAction): Boolean =
        a is GhostAction.Call ||
        a is GhostAction.Sms ||
        (a is GhostAction.WhatsApp && a.phone != null)

    fun run(a: GhostAction): String? =
        try {
            when (a) {
                is GhostAction.OpenApp ->
                    openApp(a.name)

                is GhostAction.YouTube ->
                    start(
                        Intent(
                            Intent.ACTION_VIEW,
                            Uri.parse(
                                "https://www.youtube.com/results?search_query=" +
                                    Uri.encode(a.query)
                            )
                        )
                    )

                is GhostAction.WhatsApp -> {
                    if (a.phone == null && a.text == null) {
                        openApp("WhatsApp")
                    } else {
                        val base = "https://wa.me/" +
                            (a.phone?.removePrefix("+") ?: "")

                        val url = if (a.text != null) {
                            "$base?text=${Uri.encode(a.text)}"
                        } else {
                            base
                        }

                        val whatsappResult = start(
                            Intent(Intent.ACTION_VIEW, Uri.parse(url))
                                .setPackage("com.whatsapp")
                        )

                        if (whatsappResult != null) {
                            start(
                                Intent(Intent.ACTION_VIEW, Uri.parse(url))
                            )
                        } else null
                    }
                }

                is GhostAction.Call ->
                    start(
                        Intent(
                            Intent.ACTION_DIAL,
                            Uri.parse("tel:${Uri.encode(a.number)}")
                        )
                    )

                is GhostAction.Sms ->
                    start(
                        Intent(
                            Intent.ACTION_SENDTO,
                            Uri.parse("smsto:${Uri.encode(a.number)}")
                        ).putExtra("sms_body", a.body)
                    )

                is GhostAction.Alarm ->
                    start(
                        Intent(AlarmClock.ACTION_SET_ALARM)
                            .putExtra(AlarmClock.EXTRA_HOUR, a.hour)
                            .putExtra(AlarmClock.EXTRA_MINUTES, a.minute)
                            .putExtra(AlarmClock.EXTRA_MESSAGE, a.label)
                            .putExtra(AlarmClock.EXTRA_SKIP_UI, false)
                    )
            }
        } catch (e: Exception) {
            "Action execute nahi ho paya: ${e.message ?: "Unknown error"}"
        }

    private fun openApp(name: String): String? {
        val pm = ctx.packageManager

        val launcher = Intent(Intent.ACTION_MAIN)
            .addCategory(Intent.CATEGORY_LAUNCHER)

        val match = pm.queryIntentActivities(launcher, 0)
            .filter {
                it.loadLabel(pm).toString()
                    .contains(name, ignoreCase = true)
            }
            .minByOrNull {
                it.loadLabel(pm).length
            } ?: return "App nahi mila: $name"

        return start(
            Intent(launcher).setClassName(
                match.activityInfo.packageName,
                match.activityInfo.name
            )
        )
    }

    private fun start(intent: Intent): String? =
        try {
            ctx.startActivity(
                intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            )
            null
        } catch (e: Exception) {
            "Is action ke liye app available nahi hai."
        }
}
