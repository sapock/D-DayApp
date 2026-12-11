package com.ourfamily.dday

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.Color
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import java.time.LocalDate
import java.time.temporal.ChronoUnit

/**
 * 홈 화면 위젯. 앱이 저장해 둔 디데이 정보로 날짜를 직접 계산하기 때문에
 * 앱을 열지 않아도 날짜가 바뀌면 숫자가 바뀌어요 (1시간마다 갱신).
 */
class DdayWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.dday_widget)
            val title = widgetData.getString("w_title", null)
            val date = widgetData.getString("w_date", null)

            if (title.isNullOrEmpty() || date.isNullOrEmpty()) {
                views.setTextViewText(R.id.widget_emoji, "🗓")
                views.setTextViewText(R.id.widget_title, "우리 디데이")
                views.setTextViewText(R.id.widget_label, "+")
                views.setTextViewText(R.id.widget_date, "앱에서 위젯에 표시할 디데이를 골라 주세요")
                views.setTextColor(R.id.widget_label, Color.parseColor("#E27D60"))
            } else {
                val s = status(
                    LocalDate.parse(date),
                    widgetData.getBoolean("w_repeat", false),
                    widgetData.getBoolean("w_fromOne", false),
                    widgetData.getString("w_targets", null),
                    widgetData.getString("w_lunar", null),
                )
                views.setTextViewText(R.id.widget_emoji, widgetData.getString("w_emoji", "📅"))
                views.setTextViewText(R.id.widget_title, title)
                views.setTextViewText(R.id.widget_label, s.first)
                views.setTextViewText(R.id.widget_date, s.second)
                val color = widgetData.getString("w_color", "#E27D60") ?: "#E27D60"
                views.setTextColor(R.id.widget_label, runCatching { Color.parseColor(color) }.getOrDefault(Color.parseColor("#E27D60")))
            }

            val launch = HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java)
            views.setOnClickPendingIntent(R.id.widget_root, launch)
            appWidgetManager.updateAppWidget(id, views)
        }
    }

    /** Dart 쪽 statusOf()와 같은 규칙. (표시 글자, 날짜 설명) */
    private fun status(
        base: LocalDate,
        repeat: Boolean,
        fromOne: Boolean,
        targets: String?,
        lunarLabel: String?,
    ): Pair<String, String> {
        val today = LocalDate.now()
        var target = base
        if (repeat && base.isBefore(today)) {
            // 앱이 미리 계산해 둔 날짜(음력 반복 포함) 중 오늘 이후 첫 날.
            val upcoming = targets?.split(",")?.mapNotNull { runCatching { LocalDate.parse(it) }.getOrNull() }
                ?.firstOrNull { !it.isBefore(today) }
            target = when {
                upcoming != null -> upcoming
                lunarLabel != null -> base // 음력인데 미리 계산한 날짜가 다 지났으면 앱을 열 때까지 그대로
                else -> sameDay(base, today.year).let { if (it.isBefore(today)) sameDay(base, today.year + 1) else it }
            }
        }
        val diff = ChronoUnit.DAYS.between(today, target)
        val label = when {
            diff > 0 -> "D-$diff"
            diff == 0L -> "D-DAY"
            fromOne -> "${-diff + 1}일째"
            else -> "D+${-diff}"
        }
        val weekdays = arrayOf("월", "화", "수", "목", "금", "토", "일")
        val dateText = "%d.%02d.%02d (%s)".format(
            target.year, target.monthValue, target.dayOfMonth, weekdays[target.dayOfWeek.value - 1],
        )
        val dateWithLunar = if (lunarLabel != null) "$lunarLabel · $dateText" else dateText
        return Pair(label, if (diff == 0L) "바로 오늘이에요" else dateWithLunar)
    }

    private fun sameDay(base: LocalDate, year: Int): LocalDate =
        if (base.monthValue == 2 && base.dayOfMonth == 29 && !java.time.Year.isLeap(year.toLong())) {
            LocalDate.of(year, 2, 28)
        } else {
            LocalDate.of(year, base.monthValue, base.dayOfMonth)
        }
}
