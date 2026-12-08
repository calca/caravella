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
                            Content(model, layout, size, PhotoTextColor, PhotoCtaSurface, PhotoCtaText)
                        } else {
                            Content(model, layout, size, onWallpaper, accent.ctaSurface, accent.ctaText)
                        }
                    }
                }
            }
        }
    }

    private fun buildModel(context: Context, appWidgetId: Int): WidgetUiModel {
        val config = HomeWidgetPrefs.getWidgetConfig(context, appWidgetId)
        val opacity = HomeWidgetPrefs.getOpacity(context, appWidgetId)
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
                background = DefaultTint,
                addAction = null,
                tapAction = configureAction,
            )
        } else {
            // What the app saved for this group (#863): my balance or the
            // total, the group's tint or photo, in the app's language. Until
            // the app has run once since the update, the group's total.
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
                    headline = summary.headline,
                    caption = summary.caption,
                    background = if (photo != null) {
                        WidgetBackground.Photo(photo)
                    } else {
                        WidgetBackground.Tint(
                            Color(summary.tintLight),
                            Color(summary.tintDark),
                            ColorProvider(Color(summary.textLight), Color(summary.textDark)),
                        )
                    },
                    addAction = addExpenseAction,
                    tapAction = openGroupAction,
                    detail = summary.detail,
                    recent = summary.recent,
                    opacity = opacity,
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
        val headline = model.headline.ifEmpty { model.title }
        // "you owe Marco" when there's room for it, else "you owe".
        val detail = model.detail.ifEmpty { model.caption }
        // Glance can't shrink text to fit: the balance's size from the room
        // per character (about 0.6 em each, bold digits).
        fun fitting(width: Dp, max: Int): TextUnit {
            val chars = headline.length.coerceAtLeast(1)
            return (width.value / (chars * 0.62f)).coerceIn(14f, max.toFloat()).sp
        }

        when (layout) {
            Layout.Tiny -> Box(
                // The balance, the group's name small under it.
                modifier = GlanceModifier.fillMaxSize().padding(WidgetCompactPadding),
                contentAlignment = Alignment.Center,
            ) {
                Column(horizontalAlignment = Alignment.CenterHorizontally) {
                    Text(
                        text = headline,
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

            Layout.Row -> Row(
                // One cell tall: name and balance, the "+" at the end.
                modifier = GlanceModifier
                    .fillMaxSize()
                    .padding(start = 16.dp, end = 10.dp, top = 6.dp, bottom = 6.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Column(modifier = GlanceModifier.defaultWeight()) {
                    Text(
                        text = model.title,
                        style = TextStyle(color = text, fontWeight = FontWeight.Bold, fontSize = 12.sp),
                        maxLines = 1,
                    )
                    Text(
                        text = headline,
                        style = TextStyle(
                            color = text,
                            fontWeight = FontWeight.Bold,
                            fontSize = fitting(size.width - 90.dp, 22),
                        ),
                        maxLines = 1,
                    )
                }
                if (size.width >= 280.dp && detail.isNotEmpty()) {
                    Text(
                        text = detail,
                        style = TextStyle(color = text, fontSize = 11.sp),
                        maxLines = 2,
                        modifier = GlanceModifier.padding(horizontal = 8.dp),
                    )
                }
                Plus(36.dp)
            }

            Layout.Square, Layout.Large -> Column(
                // The name and the "+" on top, the balance big at the
                // bottom; larger, the latest expenses under the balance.
                modifier = GlanceModifier.fillMaxSize().padding(16.dp),
            ) {
                val large = layout == Layout.Large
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
                    Plus(if (large) WidgetCtaButtonSize else 36.dp)
                }
                if (large) {
                    Row(verticalAlignment = Alignment.Bottom) {
                        Text(
                            text = headline,
                            style = TextStyle(color = text, fontWeight = FontWeight.Bold, fontSize = 28.sp),
                            maxLines = 1,
                        )
                        if (detail.isNotEmpty()) {
                            Text(
                                text = detail,
                                style = TextStyle(color = text, fontSize = 12.sp),
                                maxLines = 1,
                                modifier = GlanceModifier.padding(start = 8.dp, bottom = 4.dp),
                            )
                        }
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
                } else {
                    Spacer(modifier = GlanceModifier.defaultWeight())
                    if (model.headline.isNotEmpty()) {
                        Text(
                            text = model.headline,
                            style = TextStyle(
                                color = text,
                                fontWeight = FontWeight.Bold,
                                fontSize = fitting(size.width - 32.dp, 28),
                            ),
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
    val detail: String,
    val recent: List<RecentExpense>,
)

/** One of the latest expenses, as the app formatted it. */
private data class RecentExpense(val name: String, val amount: String)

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
            detail = json.optString("detail"),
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
    ) : WidgetBackground
    data class Photo(val bitmap: Bitmap) : WidgetBackground
}

private data class WidgetUiModel(
    val title: String,
    val headline: String,
    val caption: String,
    val background: WidgetBackground,
    val addAction: Action?,
    val tapAction: Action,
    val detail: String = "",
    val recent: List<RecentExpense> = emptyList(),
    val opacity: Int = HomeWidgetPrefs.DEFAULT_OPACITY,
)

/** How the widget is arranged at its size (canvas WidgetResp). */
private enum class Layout { Tiny, Row, Square, Large }

/** Below this opacity the text is for the wallpaper (dark or white). */
private const val READABLE_OPACITY = 40

/** Before the app has saved a summary, or unconfigured: the plain surface. */
private val DefaultTint = WidgetBackground.Tint(
    WidgetSurfaceLight,
    WidgetSurfaceDark,
    EmphasisTextColor,
)

/** Bumped by [HomeWidgetProvider.refreshAll] to force a redraw. */
private val RefreshStamp = longPreferencesKey("refresh_stamp")

private val PhotoTextColor = ColorProvider(Color.White, Color.White)
private val PhotoCtaSurface = ColorProvider(Color(0xEBFFFFFF), Color(0xEBFFFFFF))
private val PhotoCtaText = ColorProvider(Color(0xFF1D1B20), Color(0xFF1D1B20))
