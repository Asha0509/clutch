package `in`.clutchapp.clutch

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONArray

// Home-screen widgets. The app writes the data (lib/data/platform/widget_data.dart,
// keys in issue #2); Antigravity owns the layouts. These classes only copy the
// saved values into whichever views a layout has.

class TodayWidgetProvider : ClutchWidget(R.layout.widget_today, picks = 3)

class MilestoneWidgetProvider : ClutchWidget(R.layout.widget_milestone, picks = 0)

class DashboardWidgetProvider : ClutchWidget(R.layout.widget_dashboard, picks = 5)

abstract class ClutchWidget(private val layout: Int, private val picks: Int) : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        for (id in appWidgetIds) {
            appWidgetManager.updateAppWidget(id, render(context, widgetData))
        }
    }

    private fun render(context: Context, data: SharedPreferences) = RemoteViews(context.packageName, layout).apply {
        // Every layout has a root and a Scan button; the rest depends on its size.
        setOnClickPendingIntent(R.id.widget_root, open(context, "clutch://home"))
        setOnClickPendingIntent(R.id.widget_scan_button, open(context, "clutch://scan"))
        text(R.id.saved_this_month, data.getString("saved_this_month", null)?.let { "Saved $it this month" })

        val rows = listOf(
            Triple(R.id.pick_row_1, R.id.pick_1_category, R.id.pick_1_card),
            Triple(R.id.pick_row_2, R.id.pick_2_category, R.id.pick_2_card),
            Triple(R.id.pick_row_3, R.id.pick_3_category, R.id.pick_3_card),
            Triple(R.id.pick_row_4, R.id.pick_4_category, R.id.pick_4_card),
            Triple(R.id.pick_row_5, R.id.pick_5_category, R.id.pick_5_card),
        ).take(picks)
        val saved = runCatching { JSONArray(data.getString("picks", "[]")) }.getOrDefault(JSONArray())
        rows.forEachIndexed { i, (row, category, card) ->
            val p = saved.optJSONObject(i)
            if (p == null) {
                setViewVisibility(row, View.GONE)
            } else {
                setViewVisibility(row, View.VISIBLE)
                setTextViewText(category, p.optString("category").replaceFirstChar { it.uppercase() })
                setTextViewText(card, "${p.optString("card")} · ${p.optString("rate")}")
                setOnClickPendingIntent(row, open(context, "clutch://pay"))
            }
        }

        if (layout != R.layout.widget_today) {
            text(R.id.milestone_label, data.getString("milestone_label", null))
            val progress = (data.all["milestone_progress"] as? Number)?.toInt() ?: -1
            setViewVisibility(R.id.milestone_progress, if (progress < 0) View.GONE else View.VISIBLE)
            if (progress >= 0) setProgressBar(R.id.milestone_progress, 100, progress, false)
            text(R.id.next_due, data.getString("next_due", null)?.let { "Next bill: $it" })
        }
        if (layout == R.layout.widget_dashboard) {
            val alert = data.getString("top_alert", null)
            setViewVisibility(R.id.top_alert_row, if (alert == null) View.GONE else View.VISIBLE)
            text(R.id.top_alert, alert)
        }
    }

    /** Shows the text, or hides the view when there is none. */
    private fun RemoteViews.text(view: Int, value: String?) {
        setViewVisibility(view, if (value.isNullOrEmpty()) View.GONE else View.VISIBLE)
        if (!value.isNullOrEmpty()) setTextViewText(view, value)
    }

    private fun open(context: Context, uri: String) =
        HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java, Uri.parse(uri))
}
