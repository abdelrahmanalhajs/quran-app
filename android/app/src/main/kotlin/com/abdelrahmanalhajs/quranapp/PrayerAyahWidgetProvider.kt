package com.abdelrahmanalhajs.quranapp

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.os.SystemClock
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

/**
 * Medium (4x2) home-screen widget: next prayer with its time and live
 * countdown, plus today's ayah of the day with its reference. The ayah text
 * comes from the app (same passage as the Quran tab) and is only ever
 * truncated with an ellipsis by the layout, never altered. Refreshing the
 * ayah at midnight is a separate ticket (QR-014).
 */
class PrayerAyahWidgetProvider : HomeWidgetProvider() {

    companion object {
        private const val ROLLOVER_REQUEST_CODE = 4203
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        val data = PrayerWidgetCommon.read(widgetData)
        val next = data?.let { PrayerWidgetCommon.nextPrayer(it) }
        if (next != null) {
            PrayerWidgetCommon.scheduleRollover(
                context, PrayerAyahWidgetProvider::class.java, ROLLOVER_REQUEST_CODE, next.epochMillis
            )
        }
        val arabic = data?.isArabic != false
        val suffix = if (arabic) "ar" else "en"
        val ayahText = widgetData.getString("ayah_text_$suffix", null)
        val ayahRef = widgetData.getString("ayah_ref_$suffix", null)

        appWidgetIds.forEach { id ->
            val views = RemoteViews(context.packageName, R.layout.prayer_ayah_widget)
            if (next != null) {
                views.setViewVisibility(R.id.widget_row, View.VISIBLE)
                views.setViewVisibility(R.id.widget_countdown, View.VISIBLE)
                views.setViewVisibility(R.id.widget_placeholder, View.GONE)
                views.setTextViewText(R.id.widget_name, next.name)
                views.setTextViewText(R.id.widget_time, next.time)
                PrayerWidgetCommon.startCountdown(views, R.id.widget_countdown, next)
            } else {
                views.setViewVisibility(R.id.widget_row, View.GONE)
                views.setViewVisibility(R.id.widget_countdown, View.GONE)
                views.setViewVisibility(R.id.widget_placeholder, View.VISIBLE)
                views.setTextViewText(R.id.widget_placeholder, data?.placeholder ?: "")
                views.setChronometer(R.id.widget_countdown, SystemClock.elapsedRealtime(), null, false)
            }
            if (!ayahText.isNullOrEmpty()) {
                views.setViewVisibility(R.id.widget_ayah_block, View.VISIBLE)
                views.setTextViewText(R.id.widget_ayah, ayahText)
                views.setTextViewText(R.id.widget_ayah_ref, ayahRef ?: "")
            } else {
                views.setViewVisibility(R.id.widget_ayah_block, View.GONE)
            }
            PrayerWidgetCommon.applyDirection(views, R.id.widget_root, data)
            PrayerWidgetCommon.setOpenAppOnClick(context, views, R.id.widget_root)
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
