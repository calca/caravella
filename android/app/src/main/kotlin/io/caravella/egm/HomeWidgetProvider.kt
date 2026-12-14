package io.caravella.egm

import android.appwidget.AppWidgetManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.content.Context
import android.content.Intent
import android.net.Uri
import androidx.compose.runtime.Composable
import androidx.compose.ui.unit.DpSize
import androidx.compose.ui.unit.dp
import androidx.glance.GlanceId
import androidx.glance.GlanceModifier
import androidx.glance.Image
import androidx.glance.ImageProvider
import androidx.glance.layout.ContentScale
import androidx.glance.layout.Row
import androidx.glance.layout.Spacer
import androidx.glance.unit.ColorProvider
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.sp
import androidx.glance.LocalSize
import androidx.glance.action.Action
import androidx.glance.action.clickable
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.GlanceAppWidgetManager
import androidx.glance.appwidget.GlanceAppWidgetReceiver
import androidx.glance.appwidget.SizeMode
import androidx.glance.appwidget.action.actionStartActivity as glanceActionStartActivity
import androidx.glance.appwidget.cornerRadius
import androidx.glance.appwidget.provideContent
import androidx.glance.appwidget.state.updateAppWidgetState
import androidx.glance.currentState
import androidx.datastore.preferences.core.longPreferencesKey
import androidx.glance.background
import androidx.glance.layout.Alignment
import androidx.glance.layout.Box
import androidx.glance.layout.Column
import androidx.glance.layout.fillMaxSize
import androidx.glance.layout.fillMaxWidth
import androidx.glance.layout.padding
import androidx.glance.layout.size
import androidx.glance.text.FontWeight
import androidx.glance.text.Text
import androidx.glance.text.TextStyle
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.actionStartActivity as homeWidgetActionStartActivity
import org.json.JSONObject
import io.caravella.egm.appfunctions.AppFunctionStorageReader
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

class HomeWidgetProvider : GlanceAppWidgetReceiver() {
    override val glanceAppWidget: GlanceAppWidget = CaravellaHomeWidget

    override fun onEnabled(context: Context) {
        super.onEnabled(context)
        updateAllWidgets(context)
    }

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        // super.onReceive() already routes ACTION_APPWIDGET_UPDATE into
        // onUpdate()/provideGlance() for the delivered widget ids; only these
        // custom broadcasts (not handled by AppWidgetProvider itself) need an
        // explicit refresh here.
        when (intent.action) {
            // The app asks for a redraw this way (HomeWidget.updateWidget)
            // when what the widgets show has changed.
            AppWidgetManager.ACTION_APPWIDGET_UPDATE,
            Intent.ACTION_DATE_CHANGED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED,
            -> updateAllWidgets(context)
        }
    }

    override fun onDeleted(context: Context, appWidgetIds: IntArray) {
        super.onDeleted(context, appWidgetIds)
        appWidgetIds.forEach { appWidgetId ->
            HomeWidgetPrefs.clearWidgetConfig(context, appWidgetId)
        }
    }

    companion object {
        fun updateAllWidgets(context: Context) {
            val applicationContext = context.applicationContext
            CoroutineScope(Dispatchers.IO).launch {
                refreshAll(applicationContext)
            }
        }

        /**
         * Redraws every Caravella widget with what is saved now. A Glance
         * session still running only recomposes when its state changes, so a
         * plain updateAll() after a new configuration or new data kept the
         * old picture; bumping [RefreshStamp] first makes it read again.
         */
        private suspend fun refreshAll(context: Context) {
            val manager = GlanceAppWidgetManager(context)
            for (id in manager.getGlanceIds(CaravellaHomeWidget::class.java)) {
                updateAppWidgetState(context, id) { prefs ->
                    prefs[RefreshStamp] = System.currentTimeMillis()
                }
                CaravellaHomeWidget.update(context, id)
            }
        }

        // Awaited variant for callers that must not proceed (e.g. finish() an
        // Activity) until the widget has actually been refreshed — the
        // fire-and-forget updateAllWidgets() above can otherwise race against
        // process teardown when there's no OS-guaranteed refresh to fall back on.
        suspend fun updateAllWidgetsAndAwait(context: Context) {
            withContext(Dispatchers.IO) {
                refreshAll(context.applicationContext)
            }
        }
    }
}

private object CaravellaHomeWidget : GlanceAppWidget() {
    // Responsive breakpoints for the two supported home-screen grid shapes —
    // square only. Values are Android's own per-cell-count guidance:
    // https://developer.android.com/develop/ui/views/appwidgets/layouts
    private val SIZE_1X1 = DpSize(57.dp, 51.dp)
    private val SIZE_2X2 = DpSize(130.dp, 117.dp)

    override val sizeMode = SizeMode.Responsive(
        setOf(SIZE_1X1, SIZE_2X2),
    )

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        val appWidgetId = GlanceAppWidgetManager(context).getAppWidgetId(id)
        val accent = widgetAccentColors(context)

        provideContent {
            // Read on every redraw, not once per session: a running Glance
            // session redraws on update() without calling provideGlance()
            // again, so data read above would stay as it was (e.g. still
            // "not configured" right after the group is picked).
            // Read so a new stamp (refreshAll) redraws with fresh data.
            currentState(RefreshStamp)
            val model = buildModel(context, appWidgetId)
            val isOneByOne = LocalSize.current.width < 100.dp
            // The tap target and the painted surface are two nested Boxes:
            // background() on the root returned from provideContent() has been
            // unreliable (transparent on some launchers), so the surface lives
            // one level down and the outer Box only carries size and the tap.
            Box(modifier = GlanceModifier.fillMaxSize().clickable(model.tapAction)) {
                when (val bg = model.background) {
                    is WidgetBackground.Tint -> Box(
                        modifier = GlanceModifier
                            .fillMaxSize()
                            .cornerRadius(WidgetOuterRadius)
                            .background(bg.surface),
                    ) {
                        Content(model, isOneByOne, bg.text, accent.ctaSurface, accent.ctaText)
                    }
                    is WidgetBackground.Photo -> Box(
                        modifier = GlanceModifier.fillMaxSize().cornerRadius(WidgetOuterRadius),
                    ) {
                        Image(
                            provider = ImageProvider(bg.bitmap),
                            contentDescription = null,
                            contentScale = ContentScale.Crop,
                            modifier = GlanceModifier.fillMaxSize(),
                        )
                        // Darker at the top (name) and the bottom (balance):
                        // white text stays readable on any photo.
                        Box(
                            modifier = GlanceModifier
                                .fillMaxSize()
                                .background(ImageProvider(R.drawable.widget_photo_scrim)),
                        ) {}
                        Content(model, isOneByOne, PhotoTextColor, PhotoCtaSurface, PhotoCtaText)
                    }
                }
            }
        }
    }

    private fun buildModel(context: Context, appWidgetId: Int): WidgetUiModel {
        val config = HomeWidgetPrefs.getWidgetConfig(context, appWidgetId)
        return if (config == null) {
            // Tapping anywhere on the unconfigured widget opens the group picker.
            val configureAction = glanceActionStartActivity(
                Intent(context, HomeWidgetConfigureActivity::class.java).apply {
                    putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
                    flags = Intent.FLAG_ACTIVITY_NEW_TASK
                },
            )
            WidgetUiModel(
                title = context.getString(R.string.widget_unconfigured_title),
                headline = "",
                caption = context.getString(R.string.widget_select_group),
                background = WidgetBackground.Tint(WidgetSurfaceColor, EmphasisTextColor),
                addAction = null,
                tapAction = configureAction,
            )
        } else {
            // What the app saved for this group (#863): my balance or the
            // total, the group's tint or photo, in the app's language. Until
            // the app has run once since the update, the group's total.
            val summary = readSummary(context, config.groupId)
            val addExpenseAction = homeWidgetActionStartActivity<MainActivity>(
                context,
                widgetTapUri("add_expense", config.groupId, summary?.title ?: config.groupTitle),
            )
            val openGroupAction = homeWidgetActionStartActivity<MainActivity>(
                context,
                widgetTapUri("open_group", config.groupId, summary?.title ?: config.groupTitle),
            )
            if (summary != null) {
                val photo = summary.photo?.let { loadPhoto(it) }
                WidgetUiModel(
                    title = summary.title,
                    headline = summary.headline,
                    caption = summary.caption,
                    background = if (photo != null) {
                        WidgetBackground.Photo(photo)
                    } else {
                        WidgetBackground.Tint(
                            ColorProvider(Color(summary.tintLight), Color(summary.tintDark)),
                            ColorProvider(Color(summary.textLight), Color(summary.textDark)),
                        )
                    },
                    addAction = addExpenseAction,
                    tapAction = openGroupAction,
                )
            } else {
                val totals = AppFunctionStorageReader.getWidgetTotals(context, config.groupId)
                WidgetUiModel(
                    title = totals?.groupTitle ?: config.groupTitle,
                    headline = formatWidgetAmount(
                        totals?.groupTotal ?: 0.0,
                        totals?.currency ?: config.groupCurrency,
                    ),
                    caption = context.getString(R.string.widget_total_caption),
                    background = WidgetBackground.Tint(WidgetSurfaceColor, EmphasisTextColor),
                    addAction = addExpenseAction,
                    tapAction = openGroupAction,
                )
            }
        }
    }

    @Composable
    private fun Content(
        model: WidgetUiModel,
        isOneByOne: Boolean,
        text: ColorProvider,
        ctaSurface: ColorProvider,
        ctaText: ColorProvider,
    ) {
        if (isOneByOne) {
            // The balance, the group's name small under it.
            Box(
                modifier = GlanceModifier.fillMaxSize().padding(WidgetCompactPadding),
                contentAlignment = Alignment.Center,
            ) {
                Column(horizontalAlignment = Alignment.CenterHorizontally) {
                    Text(
                        text = model.headline.ifEmpty { model.title },
                        style = TextStyle(color = text, fontWeight = FontWeight.Bold, fontSize = 15.sp),
                        maxLines = 1,
                    )
                    if (model.headline.isNotEmpty()) {
                        Text(
                            text = model.title,
                            style = TextStyle(color = text, fontSize = 10.sp),
                            maxLines = 1,
                        )
                    }
                }
            }
            return
        }
        // 2×2: the name and the "+" on top, the balance big at the bottom.
        Column(modifier = GlanceModifier.fillMaxSize().padding(16.dp)) {
            Row(
                modifier = GlanceModifier.fillMaxWidth(),
                verticalAlignment = Alignment.Top,
            ) {
                Text(
                    text = model.title,
                    style = TextStyle(color = text, fontWeight = FontWeight.Bold, fontSize = 14.sp),
                    maxLines = 2,
                    modifier = GlanceModifier.defaultWeight(),
                )
                val add = model.addAction
                if (add != null) {
                    Box(
                        modifier = GlanceModifier
                            .size(WidgetCtaButtonSize)
                            .cornerRadius(WidgetCtaButtonSize / 2)
                            .background(ctaSurface)
                            .clickable(add),
                        contentAlignment = Alignment.Center,
                    ) {
                        Text(
                            text = "+",
                            style = TextStyle(
                                color = ctaText,
                                fontSize = WidgetCtaButtonTextSize,
                                fontWeight = FontWeight.Bold,
                            ),
                        )
                    }
                }
            }
            Spacer(modifier = GlanceModifier.defaultWeight())
            if (model.headline.isNotEmpty()) {
                Text(
                    text = model.headline,
                    style = TextStyle(color = text, fontWeight = FontWeight.Bold, fontSize = 28.sp),
                    maxLines = 1,
                )
            }
            if (model.caption.isNotEmpty()) {
                Text(
                    text = model.caption,
                    style = TextStyle(color = text, fontSize = 12.sp),
                    maxLines = 1,
                )
            }
        }
    }

    private fun widgetTapUri(path: String, groupId: String, groupTitle: String): Uri =
        Uri.Builder()
            .scheme("caravella")
            .authority("home_widget")
            .appendPath(path)
            .appendQueryParameter("groupId", groupId)
            .appendQueryParameter("groupTitle", groupTitle)
            .build()
}

/** What the app saved for a group (`WidgetGroupSummary` on the Dart side). */
private data class WidgetSummary(
    val title: String,
    val headline: String,
    val caption: String,
    val tintLight: Int,
    val tintDark: Int,
    val textLight: Int,
    val textDark: Int,
    val photo: String?,
)

private fun readSummary(context: Context, groupId: String): WidgetSummary? = try {
    HomeWidgetPlugin.getData(context).getString("group_$groupId", null)?.let {
        val json = JSONObject(it)
        WidgetSummary(
            title = json.getString("title"),
            headline = json.getString("headline"),
            caption = json.optString("caption"),
            tintLight = json.getInt("tintLight"),
            tintDark = json.getInt("tintDark"),
            textLight = json.getInt("textLight"),
            textDark = json.getInt("textDark"),
            photo = json.optString("photo").ifEmpty { null },
        )
    }
} catch (e: Exception) {
    null
}

/** The widget-sized copy of the group's photo the app made; null if gone. */
private fun loadPhoto(path: String): Bitmap? = try {
    BitmapFactory.decodeFile(path)
} catch (e: Exception) {
    null
}

private sealed interface WidgetBackground {
    data class Tint(val surface: ColorProvider, val text: ColorProvider) : WidgetBackground
    data class Photo(val bitmap: Bitmap) : WidgetBackground
}

private data class WidgetUiModel(
    val title: String,
    val headline: String,
    val caption: String,
    val background: WidgetBackground,
    val addAction: Action?,
    val tapAction: Action,
)

/** Bumped by [HomeWidgetProvider.refreshAll] to force a redraw. */
private val RefreshStamp = longPreferencesKey("refresh_stamp")

private val PhotoTextColor = ColorProvider(Color.White, Color.White)
private val PhotoCtaSurface = ColorProvider(Color(0xEBFFFFFF), Color(0xEBFFFFFF))
private val PhotoCtaText = ColorProvider(Color(0xFF1D1B20), Color(0xFF1D1B20))
