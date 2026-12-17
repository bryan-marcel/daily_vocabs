package com.example.daily_vocabs

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONObject
import java.util.Calendar
import java.util.Locale

class VocabWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray, widgetData: SharedPreferences) {
        val content = buildContent(widgetData.getString("vocab_payload", null))

        for (widgetId in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.vocab_widget)
            views.setTextViewText(R.id.widget_title, content.title)

            if (content.streak > 0) {
                views.setViewVisibility(R.id.widget_streak, View.VISIBLE)
                views.setTextViewText(R.id.widget_streak_count, content.streak.toString())
            } else {
                views.setViewVisibility(R.id.widget_streak, View.GONE)
            }

            if (content.words.isEmpty()) {
                views.setViewVisibility(R.id.widget_words, View.GONE)
                views.setViewVisibility(R.id.widget_message, View.VISIBLE)
                views.setTextViewText(R.id.widget_message, content.message)
            } else {
                views.setViewVisibility(R.id.widget_words, View.VISIBLE)
                views.setViewVisibility(R.id.widget_message, View.GONE)

                val wordIds = intArrayOf(R.id.word1, R.id.word2, R.id.word3)
                val defIds = intArrayOf(R.id.def1, R.id.def2, R.id.def3)
                for (i in wordIds.indices) {
                    val entry = content.words.getOrNull(i)
                    val visibility = if (entry == null) View.GONE else View.VISIBLE
                    views.setViewVisibility(wordIds[i], visibility)
                    views.setViewVisibility(defIds[i], visibility)
                    if (entry != null) {
                        views.setTextViewText(wordIds[i], entry.first)
                        views.setTextViewText(defIds[i], entry.second)
                    }
                }

                val idiom = content.idiom
                if (idiom == null) {
                    views.setViewVisibility(R.id.idiom, View.GONE)
                } else {
                    views.setViewVisibility(R.id.idiom, View.VISIBLE)
                    views.setTextViewText(R.id.idiom, "Idiom: \"$idiom\"")
                }
            }

            views.setTextViewText(R.id.widget_footer, content.footer)
            views.setViewVisibility(R.id.widget_footer, if (content.footer.isEmpty()) View.GONE else View.VISIBLE)

            views.setOnClickPendingIntent(R.id.widget_root, HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java))
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }

    private data class Content(
        val title: String,
        val words: List<Pair<String, String>> = emptyList(),
        val idiom: String? = null,
        val message: String = "",
        val footer: String = "",
        val streak: Int = 0,
    )

    private fun buildContent(payload: String?): Content {
        if (payload == null) {
            return Content(title = "Daily Vocab", message = "Open the app to get your words")
        }

        try {
            val json = JSONObject(payload)
            val now = Calendar.getInstance()
            val todayKey = dateKey(now)
            val yesterdayKey = dateKey(Calendar.getInstance().apply { add(Calendar.DAY_OF_YEAR, -1) })
            val minuteOfDay = now.get(Calendar.HOUR_OF_DAY) * 60 + now.get(Calendar.MINUTE)

            // Série : affichée seulement si le dernier jour actif est aujourd'hui ou hier.
            val streak = json.optInt("streak", 0)
            val streakLastDay = json.optString("streakLastDay", "")
            val streakAlive = streak > 0 && (streakLastDay == todayKey || streakLastDay == yesterdayKey)
            val streakValue = if (streakAlive) streak else 0

            val today = findDay(json, todayKey)
                ?: return Content(title = "Daily Vocab", message = "Open the app to get new words", streak = streakValue)

            val morningMin = today.getInt("morningMin")
            val afternoonMin = today.getInt("afternoonMin")

            val reviewsDue = if (json.optString("reviewsDate") == todayKey) json.optInt("reviewsDue", 0) else 0
            val reviewFooter = if (reviewsDue > 0) "$reviewsDue ${if (reviewsDue == 1) "word" else "words"} to review" else ""

            if (minuteOfDay >= afternoonMin) {
                return batchContent("Afternoon words", today.getJSONObject("afternoon"), reviewFooter).copy(streak = streakValue)
            }
            if (minuteOfDay >= morningMin) {
                val footer = if (reviewFooter.isNotEmpty()) reviewFooter else "Next words at ${formatTime(afternoonMin)}"
                return batchContent("Morning words", today.getJSONObject("morning"), footer).copy(streak = streakValue)
            }
            return Content(title = "Good morning!", message = "New words at ${formatTime(morningMin)}", footer = reviewFooter, streak = streakValue)
        } catch (e: Exception) {
            return Content(title = "Daily Vocab", message = "Open the app to refresh")
        }
    }

    private fun findDay(json: JSONObject, dateKey: String): JSONObject? {
        val days = json.getJSONArray("days")
        for (i in 0 until days.length()) {
            val d = days.getJSONObject(i)
            if (d.getString("date") == dateKey) return d
        }
        return null
    }

    private fun batchContent(title: String, batch: JSONObject, footer: String): Content {
        val wordsJson = batch.getJSONArray("words")
        val words = mutableListOf<Pair<String, String>>()
        for (i in 0 until wordsJson.length()) {
            val w = wordsJson.getJSONObject(i)
            words.add(Pair(w.getString("w"), w.getString("d")))
        }

        val idiomJson = batch.optJSONObject("idiom")
        val idiom: String? = if (idiomJson != null) idiomJson.getString("w") else null

        return Content(title = title, words = words, idiom = idiom, footer = footer)
    }

    private fun formatTime(minutes: Int): String = String.format(Locale.US, "%02d:%02d", minutes / 60, minutes % 60)

    private fun dateKey(c: Calendar): String =
        String.format(Locale.US, "%04d-%02d-%02d", c.get(Calendar.YEAR), c.get(Calendar.MONTH) + 1, c.get(Calendar.DAY_OF_MONTH))
}
