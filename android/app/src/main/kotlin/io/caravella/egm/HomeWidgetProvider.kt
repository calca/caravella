package io.caravella.egm

import android.appwidget.AppWidgetManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Paint
import android.content.Context
import android.content.Intent
import android.net.Uri
import androidx.compose.runtime.Composable
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.DpSize
import androidx.compose.ui.unit.TextUnit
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
import androidx.glance.layout.height
import androidx.glance.layout.padding
import androidx.glance.layout.size
import androidx.glance.text.FontWeight
import androidx.glance.text.Text
import androidx.glance.text.TextStyle
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.actionStartActivity as homeWidgetActionStartActivity
import org.json.JSONArray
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
    // Any size (canvas WidgetResp): the layout is picked from the size the
    // launcher gives (LocalSize), with the same breakpoints as the setup's
    // preview (WidgetLayout in lib/widget_config/widget_preview.dart).
    override val sizeMode = SizeMode.Exact

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        val appWidgetId = GlanceAppWidgetManager(context).getAppWidgetId(id)
        val accent = widgetAccentColors(context)
        val onWallpaper = onWallpaperTextColor(context)
        val onWallpaperPill = onWallpaperPillColor(context)

        provideContent {
            // Read on every redraw, not once per session: a running Glance
            // session redraws on update() without calling provideGlance()
            // again, so data read above would stay as it was (e.g. still
            // "not configured" right after the group is picked).
            // Read so a new stamp (refreshAll) redraws with fresh data.
            currentState(RefreshStamp)
            val model = buildModel(context, appWidgetId)
            val size = LocalSize.current
            // One cell is 70–110 dp depending on the launcher and screen.
            val layout = when {
                size.width < 120.dp -> Layout.Tiny
                size.height < 130.dp -> Layout.Row
                size.width >= 250.dp -> Layout.Large
                else -> Layout.Square
            }
            // The background's opacity (setup slider). Below 40 % the
            // wallpaper shows through: the text is dark or white for it.
            val alpha = model.opacity / 100f
            val readable = model.opacity >= READABLE_OPACITY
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
                            .background(
                                ColorProvider(
                                    bg.surfaceLight.copy(alpha = bg.surfaceLight.alpha * alpha),
                                    bg.surfaceDark.copy(alpha = bg.surfaceDark.alpha * alpha),
                                ),
                            ),
                    ) {
                        Content(
                            model,
                            layout,
                            size,
                            if (readable) bg.text else onWallpaper,
                            if (readable) bg.pill else onWallpaperPill,
                            accent.ctaSurface,
                            accent.ctaText,
                        )
                    }
                    is WidgetBackground.Photo -> Box(
                        modifier = GlanceModifier.fillMaxSize().cornerRadius(WidgetOuterRadius),
                    ) {
                        if (model.opacity > 0) {
                            Image(
                                provider = ImageProvider(withAlpha(bg.bitmap, model.opacity)),
                                contentDescription = null,
                                contentScale = ContentScale.Crop,
                                modifier = GlanceModifier.fillMaxSize(),
                            )
                        }
                        if (readable) {
                            // Darker at the top (name) and the bottom
                            // (balance): white text stays readable.
                            Box(
                                modifier = GlanceModifier
                                    .fillMaxSize()
                                    .background(ImageProvider(R.drawable.widget_photo_scrim)),
                            ) {}
                            Content(model, layout, size, PhotoTextColor, PhotoPillColor, PhotoCtaSurface, PhotoCtaText)
                        } else {
                            Content(model, layout, size, onWallpaper, onWallpaperPill, accent.ctaSurface, accent.ctaText)
                        }
                    }
                }
            }
        }
    }

    private fun buildModel(context: Context, appWidgetId: Int): WidgetUiModel {
        val config = HomeWidgetPrefs.getWidgetConfig(context, appWidgetId)
        val opacity = HomeWidgetPrefs.getOpacity(context, appWidgetId)
        // Tapping anywhere on an unconfigured widget, or on one whose group
        // is gone, opens the group picker.
        val configureAction = glanceActionStartActivity(
            Intent(context, HomeWidgetConfigureActivity::class.java).apply {
                putExtra(AppWidgetManager.EXTRA_APPWIDGET_ID, appWidgetId)
                flags = Intent.FLAG_ACTIVITY_NEW_TASK
            },
        )
        // The groups the app last saw active; null until it has run since
        // the update (then nothing can be said about a group being gone).
        val activeGroups = HomeWidgetPlugin.getData(context)
            .getString(ACTIVE_GROUPS_KEY, null)?.split(',')?.toSet()
        return if (config == null) {
            WidgetUiModel(
                title = context.getString(R.string.widget_unconfigured_title),
                message = context.getString(R.string.widget_select_group),
                messageShort = context.getString(R.string.widget_select_group_short),
                background = DefaultTint,
                addAction = null,
                tapAction = configureAction,
            )
        } else if (activeGroups != null && config.groupId !in activeGroups) {
            // Archived or deleted: not its last totals, and no "+" into it.
            WidgetUiModel(
                title = config.groupTitle,
                message = context.getString(R.string.widget_group_gone),
                messageShort = context.getString(R.string.widget_group_gone_short),
                background = DefaultTint,
                addAction = null,
                tapAction = configureAction,
            )
        } else {
            // What the app saved for this group (#863): its total and today,
            // the group's tint or photo, in the app's language. Until the
            // app has run once since the update, the totals read here.
            val summary = readSummary(context, config.groupId)
            // "+": the quick-add sheet over the launcher, not the app.
            val addExpenseAction = glanceActionStartActivity(
                QuickAddActivity.intent(context, config.groupId),
            )
            val openGroupAction = homeWidgetActionStartActivity<MainActivity>(
                context,
                widgetTapUri("open_group", config.groupId, summary?.title ?: config.groupTitle),
            )
            if (summary != null) {
                val photo = summary.photo?.let { loadPhoto(it) }
                WidgetUiModel(
                    title = summary.title,
                    totalWhole = summary.totalWhole,
                    totalFraction = summary.totalFraction,
                    totalShort = summary.totalShort,
                    // After midnight "nothing today" without waiting for the app.
                    today = if (summary.today.isNotEmpty() && summary.todayDate == todayDate()) {
                        summary.today
                    } else {
                        summary.todayNone
                    },
                    background = if (photo != null) {
                        WidgetBackground.Photo(photo)
                    } else {
                        WidgetBackground.Tint(
                            Color(summary.tintLight),
                            Color(summary.tintDark),
                            ColorProvider(Color(summary.textLight), Color(summary.textDark)),
                            ColorProvider(
                                Color(summary.textLight).copy(alpha = PILL_ALPHA),
                                Color(summary.textDark).copy(alpha = PILL_ALPHA),
                            ),
                        )
                    },
                    addAction = addExpenseAction,
                    tapAction = openGroupAction,
                    recent = summary.recent,
                    opacity = opacity,
                )
            } else {
                val totals = AppFunctionStorageReader.getWidgetTotals(context, config.groupId)
                val currency = totals?.currency ?: config.groupCurrency
                val total = totals?.groupTotal ?: 0.0
                WidgetUiModel(
                    title = totals?.groupTitle ?: config.groupTitle,
                    totalWhole = formatWidgetAmount(total, currency),
                    totalShort = "${Math.round(total)} $currency",
                    background = DefaultTint,
                    addAction = addExpenseAction,
                    tapAction = openGroupAction,
                    opacity = opacity,
                )
            }
        }
    }

    @Composable
    private fun Content(
        model: WidgetUiModel,
        layout: Layout,
        size: DpSize,
        text: ColorProvider,
        pill: ColorProvider,
        ctaSurface: ColorProvider,
        ctaText: ColorProvider,
    ) {
        @Composable
        fun Plus(diameter: Dp) {
            val add = model.addAction ?: return
            Box(
                modifier = GlanceModifier
                    .size(diameter)
                    .cornerRadius(diameter / 2)
                    .background(ctaSurface)
                    .clickable(add),
                contentAlignment = Alignment.Center,
            ) {
                Text(
                    text = "+",
                    style = TextStyle(
                        color = ctaText,
                        fontSize = (diameter.value / 2).sp,
                        fontWeight = FontWeight.Bold,
                    ),
                )
            }
        }

        // The total, its decimals and currency smaller as in Home; one step
        // smaller when it doesn't fit [width], never cut.
        @Composable
        fun Total(width: Dp, max: Int, modifier: GlanceModifier = GlanceModifier) {
            val step = amountStep(model.totalWhole, model.totalFraction, width.value, max)
            Row(modifier = modifier, verticalAlignment = Alignment.Bottom) {
                Text(
                    text = model.totalWhole,
                    style = TextStyle(color = text, fontWeight = FontWeight.Bold, fontSize = step.sp),
                    maxLines = 1,
                )
                if (model.totalFraction.isNotEmpty()) {
                    Text(
                        text = model.totalFraction,
                        style = TextStyle(
                            color = text,
                            fontWeight = FontWeight.Bold,
                            fontSize = (step * FRACTION_SCALE).sp,
                        ),
                        maxLines = 1,
                        modifier = GlanceModifier.padding(bottom = (step * 0.08f).dp),
                    )
                }
            }
        }

        @Composable
        fun Pill() {
            // Empty only before the app has saved its summary.
            if (model.today.isEmpty()) return
            Box(
                modifier = GlanceModifier
                    .height(22.dp)
                    .cornerRadius(11.dp)
                    .background(pill)
                    .padding(horizontal = 9.dp),
                contentAlignment = Alignment.Center,
            ) {
                Text(
                    text = model.today,
                    style = TextStyle(color = text, fontWeight = FontWeight.Bold, fontSize = 11.sp),
                    maxLines = 1,
                )
            }
        }

        if (model.message.isNotEmpty()) {
            // Not set up yet, or its group gone: say so, a tap opens the setup.
            Column(
                modifier = GlanceModifier.fillMaxSize().padding(WidgetCompactPadding),
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Text(
                    text = model.title,
                    style = TextStyle(color = text, fontWeight = FontWeight.Bold, fontSize = 12.sp),
                    maxLines = 2,
                )
                Text(
                    text = if (layout == Layout.Tiny && model.messageShort.isNotEmpty()) {
                        model.messageShort
                    } else {
                        model.message
                    },
                    style = TextStyle(color = text, fontSize = 11.sp),
                    maxLines = 3,
                )
            }
            return
        }

        when (layout) {
            Layout.Tiny -> Column(
                // The total rounded, the group's name small under it.
                modifier = GlanceModifier.fillMaxSize().padding(WidgetCompactPadding),
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalAlignment = Alignment.CenterVertically,
            ) {
                // The app shortens big totals ("65k €"); a step down still
                // keeps a long currency inside the cell rather than cut.
                val room = size.width.value - WidgetCompactPadding.value * 2
                val tinySize = intArrayOf(15, 13, 11)
                    .firstOrNull { model.totalShort.length * 0.62f * it <= room } ?: 11
                Text(
                    text = model.totalShort,
                    style = TextStyle(color = text, fontWeight = FontWeight.Bold, fontSize = tinySize.sp),
                    maxLines = 1,
                )
                Text(
                    text = model.title,
                    style = TextStyle(color = text, fontSize = 10.sp),
                    maxLines = 1,
                )
            }

            Layout.Row -> Row(
                // One cell tall: name and total, the "today" pill from about
                // three cells, the "+" at the end.
                modifier = GlanceModifier
                    .fillMaxSize()
                    .padding(start = 16.dp, end = 10.dp, top = 6.dp, bottom = 6.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                val showPill = size.width >= ROW_PILL_MIN_WIDTH
                val room = size.width - 26.dp - 36.dp - 8.dp -
                    (if (showPill) pillWidth(model.today) + 8.dp else 0.dp)
                Column(modifier = GlanceModifier.defaultWeight()) {
                    Text(
                        text = model.title,
                        style = TextStyle(color = text, fontWeight = FontWeight.Bold, fontSize = 12.sp),
                        maxLines = 1,
                    )
                    Total(room, 22)
                }
                if (showPill) {
                    Pill()
                    Spacer(modifier = GlanceModifier.size(8.dp))
                }
                Plus(36.dp)
            }

            Layout.Square -> Column(
                // The name and the "+" on top, the total big and the "today"
                // pill at the bottom.
                modifier = GlanceModifier.fillMaxSize().padding(16.dp),
            ) {
                Row(
                    modifier = GlanceModifier.fillMaxWidth(),
                    verticalAlignment = Alignment.Top,
                ) {
                    Text(
                        text = model.title,
                        style = TextStyle(color = text, fontWeight = FontWeight.Bold, fontSize = 14.sp),
                        maxLines = 2,
                        modifier = GlanceModifier.defaultWeight().padding(end = 8.dp),
                    )
                    Plus(36.dp)
                }
                Spacer(modifier = GlanceModifier.defaultWeight())
                Total(size.width - 32.dp, 30)
                Spacer(modifier = GlanceModifier.height(8.dp))
                Pill()
            }

            Layout.Large -> Column(
                // The square's top in one band, then the latest expenses
                // that fit.
                modifier = GlanceModifier.fillMaxSize().padding(16.dp),
            ) {
                Row(
                    modifier = GlanceModifier.fillMaxWidth(),
                    verticalAlignment = Alignment.Top,
                ) {
                    Column(modifier = GlanceModifier.defaultWeight().padding(end = 8.dp)) {
                        Text(
                            text = model.title,
                            style = TextStyle(color = text, fontWeight = FontWeight.Bold, fontSize = 14.sp),
                            maxLines = 1,
                        )
                        Spacer(modifier = GlanceModifier.height(6.dp))
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            // Takes what the pill leaves, so the pill always shows.
                            Total(
                                size.width - 32.dp - WidgetCtaButtonSize - 8.dp - pillWidth(model.today) - 10.dp,
                                28,
                                GlanceModifier.defaultWeight(),
                            )
                            Spacer(modifier = GlanceModifier.size(10.dp))
                            Pill()
                        }
                    }
                    Plus(WidgetCtaButtonSize)
                }
                Spacer(modifier = GlanceModifier.defaultWeight())
                // As many as fit, 26 dp each under the header.
                val rows = ((size.height.value - 120f) / 26f).toInt()
                    .coerceIn(0, model.recent.size)
                model.recent.take(rows).forEach { expense ->
                    Row(
                        modifier = GlanceModifier.fillMaxWidth().height(26.dp),
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        Text(
                            text = expense.name,
                            style = TextStyle(color = text, fontSize = 12.sp),
                            maxLines = 1,
                            modifier = GlanceModifier.defaultWeight(),
                        )
                        Text(
                            text = expense.amount,
                            style = TextStyle(color = text, fontWeight = FontWeight.Bold, fontSize = 12.sp),
                            maxLines = 1,
                        )
                    }
                }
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
    val totalWhole: String,
    val totalFraction: String,
    val totalShort: String,
    val today: String,
    val todayNone: String,
    val todayDate: String,
    val tintLight: Int,
    val tintDark: Int,
    val textLight: Int,
    val textDark: Int,
    val photo: String?,
    val recent: List<RecentExpense>,
)

/** One of the latest expenses, as the app formatted it. */
private data class RecentExpense(val name: String, val amount: String)

private fun readSummary(context: Context, groupId: String): WidgetSummary? = try {
    HomeWidgetPlugin.getData(context).getString("group_$groupId", null)?.let {
        val json = JSONObject(it)
        WidgetSummary(
            title = json.getString("title"),
            totalWhole = json.getString("totalWhole"),
            totalFraction = json.optString("totalFraction"),
            totalShort = json.optString("totalShort"),
            today = json.optString("today"),
            todayNone = json.optString("todayNone"),
            todayDate = json.optString("todayDate"),
            tintLight = json.getInt("tintLight"),
            tintDark = json.getInt("tintDark"),
            textLight = json.getInt("textLight"),
            textDark = json.getInt("textDark"),
            photo = json.optString("photo").ifEmpty { null },
            recent = json.optJSONArray("recent")?.let(::readRecent) ?: emptyList(),
        )
    }
} catch (e: Exception) {
    null
}

private fun readRecent(array: JSONArray): List<RecentExpense> =
    (0 until array.length()).map {
        val item = array.getJSONObject(it)
        RecentExpense(item.optString("name"), item.optString("amount"))
    }

/** [bitmap] at [opacity] percent: Glance can't fade an image itself. */
private fun withAlpha(bitmap: Bitmap, opacity: Int): Bitmap {
    if (opacity >= 100) return bitmap
    val out = Bitmap.createBitmap(bitmap.width, bitmap.height, Bitmap.Config.ARGB_8888)
    Canvas(out).drawBitmap(bitmap, 0f, 0f, Paint().apply { alpha = opacity * 255 / 100 })
    return out
}

/** The widget-sized copy of the group's photo the app made; null if gone. */
private fun loadPhoto(path: String): Bitmap? = try {
    BitmapFactory.decodeFile(path)
} catch (e: Exception) {
    null
}

private sealed interface WidgetBackground {
    /** The surface for the light and the dark theme, faded by the opacity. */
    data class Tint(
        val surfaceLight: Color,
        val surfaceDark: Color,
        val text: ColorProvider,
        val pill: ColorProvider,
    ) : WidgetBackground
    data class Photo(val bitmap: Bitmap) : WidgetBackground
}

private data class WidgetUiModel(
    val title: String,
    val background: WidgetBackground,
    val addAction: Action?,
    val tapAction: Action,
    /** The total split for drawing: "1354" and ",80 €". */
    val totalWhole: String = "",
    val totalFraction: String = "",
    /** Rounded, for 1×1: "1355 €". */
    val totalShort: String = "",
    /** The pill: "140,50 € today" or "nothing today". */
    val today: String = "",
    /** Not set up yet: what to do, instead of the figures. */
    val message: String = "",
    /** [message] for a one-cell widget, where the long one is cut. */
    val messageShort: String = "",
    val recent: List<RecentExpense> = emptyList(),
    val opacity: Int = HomeWidgetPrefs.DEFAULT_OPACITY,
)

/** How the widget is arranged at its size (canvas Widget27A). */
private enum class Layout { Tiny, Row, Square, Large }

/** Below this opacity the text is for the wallpaper (dark or white). */
private const val READABLE_OPACITY = 40

/** Before the app has saved a summary, or unconfigured: the plain surface. */
private val DefaultTint = WidgetBackground.Tint(
    WidgetSurfaceLight,
    WidgetSurfaceDark,
    EmphasisTextColor,
    EmphasisPillColor,
)

/** The "today" pill's fill: the text color at this alpha. */
private const val PILL_ALPHA = 0.14f

/** The decimals and currency next to the total, at this share of its size. */
private const val FRACTION_SCALE = 0.55f

/** From this width a one-row widget (about three cells) has the pill too. */
private val ROW_PILL_MIN_WIDTH = 230.dp

/**
 * The steps the total's size goes down by when it doesn't fit: never cut.
 * The same steps and estimate as `widgetAmountSize` in
 * lib/widget_config/widget_preview.dart, so the setup's preview matches.
 */
private val AMOUNT_STEPS = intArrayOf(30, 28, 24, 20, 17, 15)

/** The largest step, up to [max], at which the total fits [width] dp. */
private fun amountStep(whole: String, fraction: String, width: Float, max: Int): Int {
    for (step in AMOUNT_STEPS) {
        if (step > max) continue
        if ((whole.length + fraction.length * FRACTION_SCALE) * 0.62f * step <= width) return step
    }
    return AMOUNT_STEPS.last()
}

/** The pill's width for [label]: 11 sp bold, about 0.62 em a letter. */
private fun pillWidth(label: String): Dp = (label.length * 0.62f * 11f + 18f).dp

/** AppHomeWidgetService.activeGroupsKey: the active groups' ids. */
private const val ACTIVE_GROUPS_KEY = "widget_active_groups"

/** Today as the app writes it in the summary, "2026-12-15". */
private fun todayDate(): String = java.time.LocalDate.now().toString()

/** Bumped by [HomeWidgetProvider.refreshAll] to force a redraw. */
private val RefreshStamp = longPreferencesKey("refresh_stamp")

private val PhotoTextColor = ColorProvider(Color.White, Color.White)
private val PhotoPillColor = ColorProvider(Color(0x38FFFFFF), Color(0x38FFFFFF))
private val PhotoCtaSurface = ColorProvider(Color(0xEBFFFFFF), Color(0xEBFFFFFF))
private val PhotoCtaText = ColorProvider(Color(0xFF1D1B20), Color(0xFF1D1B20))
