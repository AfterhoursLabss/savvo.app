package com.oxvishall.savvo

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF
import android.graphics.Typeface
import android.os.Build
import kotlin.math.PI
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt
import kotlin.math.sin

/**
 * Paints the home screen widget: Home's sky with the total, the month as a
 * skyline, and a street with the buttons. Painted because a launcher can't
 * load Savvo's fonts or draw a skyline.
 *
 * The buildings follow `SkylinePainter` (lib/widgets/skyline.dart) and the
 * colours `SavvoColors`; a test compares the colours.
 */
class WidgetArt(private val context: Context) {

    /** The app's colours, by day or by night. */
    enum class Palette(
        val sky: Int,
        val onSky: Int,
        val onSkySecondary: Int,
        val building: Int,
        val buildingLit: Int,
        val windowLit: Int,
        val sunMoon: Int,
        val street: Int,
    ) {
        DAY(
            sky = 0xFFA8E6CF.toInt(),
            onSky = 0xFF0B3527.toInt(),
            onSkySecondary = 0xFF2B6551.toInt(),
            building = 0xFF7FCBAE.toInt(),
            buildingLit = 0xFF0B3527.toInt(),
            windowLit = 0xFFFFE9A0.toInt(),
            sunMoon = 0xFFFFF1B8.toInt(),
            street = 0xFF0B3226.toInt(),
        ),
        NIGHT(
            sky = 0xFF0F3D2E.toInt(),
            onSky = 0xFFE6F8F0.toInt(),
            onSkySecondary = 0xFF94CDB7.toInt(),
            building = 0xFF1F614A.toInt(),
            buildingLit = 0xFFA8E6CF.toInt(),
            windowLit = 0xFF0F3D2E.toInt(),
            sunMoon = 0xFFFFE9A0.toInt(),
            street = 0xFF07211A.toInt(),
        ),
    }

    /** What to paint. Sizes are in dp, as the launcher gives them. */
    class Spec(
        val view: WidgetView?,
        val width: Float,
        val height: Float,
        val hidden: Boolean,
    ) {
        /** Narrow widgets show today and one button instead of the month. */
        val small get() = width < 240f

        /** Height of the street; the layouts use the same. */
        val street get() = if (small) 48f else 58f
    }

    /** A painted widget, and the middle of its eye in dp (null: no eye). */
    class Painted(val bitmap: Bitmap, val eyeX: Float?, val eyeY: Float?)

    private val figures = asset("TenorSans-Regular.ttf", null)
    private val words = asset("Figtree-Variable.ttf", 600)

    /** People who set larger text get some of it; there's no room for all. */
    private val textScale = context.resources.configuration.fontScale.coerceIn(0.9f, 1.2f)

    private fun asset(name: String, weight: Int?): Typeface {
        val path = "flutter_assets/assets/fonts/$name"
        return try {
            if (weight != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Typeface.Builder(context.assets, path).setFontVariationSettings("'wght' $weight").build()
            } else {
                Typeface.createFromAsset(context.assets, path)
            }
        } catch (e: RuntimeException) {
            null
        } ?: Typeface.DEFAULT
    }

    /** Paints [spec] in [palette], [scale] pixels to a dp. */
    fun paint(spec: Spec, palette: Palette, scale: Float): Painted {
        val bitmap = Bitmap.createBitmap(
            max(1, (spec.width * scale).roundToInt()),
            max(1, (spec.height * scale).roundToInt()),
            Bitmap.Config.ARGB_8888,
        )
        val canvas = Canvas(bitmap)
        canvas.scale(bitmap.width / spec.width, bitmap.height / spec.height)
        val eye = Sheet(canvas, spec, palette, scale).draw()
        return Painted(bitmap, eye?.first, eye?.second)
    }

    /** One painting, in dp. */
    private inner class Sheet(
        private val canvas: Canvas,
        private val spec: Spec,
        private val c: Palette,
        private val scale: Float,
    ) {
        private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        private val w = spec.width
        private val ground = spec.height - spec.street
        private val margin = if (spec.small) 16f else 18f

        /** Height of the digits and capitals, as a share of the text size. */
        private val capHeight = 0.7f

        /** Returns the middle of the eye, if there is one. */
        fun draw(): Pair<Float, Float>? {
            // Rounded like the launcher rounds widgets. The sky stops at the
            // street, or its colour would show along the bottom corners.
            val corner = corner()
            val d = corner * 2
            paint.color = c.sky
            canvas.drawPath(
                Path().apply {
                    moveTo(0f, ground)
                    lineTo(0f, corner)
                    arcTo(RectF(0f, 0f, d, d), 180f, 90f)
                    lineTo(w - corner, 0f)
                    arcTo(RectF(w - d, 0f, w, d), 270f, 90f)
                    lineTo(w, ground)
                    close()
                },
                paint,
            )
            val eye = spec.view?.let { sky(it) } ?: ask()
            street(corner)
            return eye
        }

        private fun corner(): Float {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return 24f
            val r = context.resources
            val px = r.getDimension(android.R.dimen.system_app_widget_background_radius)
            return px / r.displayMetrics.density
        }

        // ---- Sky ----------------------------------------------------------

        private fun sky(view: WidgetView): Pair<Float, Float> {
            val days = if (spec.small) view.week else view.month
            val today = if (spec.small) days.lastIndex else view.today
            val label = if (spec.small) context.getString(R.string.widget_today) else view.title
            val amount = if (spec.small) days.last().amount else view.total

            // Short widgets (phones on their side) start closer to the edge.
            val tight = ground < 78f
            val labelSize = 12.5f * textScale
            val labelBase = (if (tight) 9f else 16f) + labelSize * 0.86f
            val eyeSize = 16f * textScale
            text(label, margin, labelBase, words, labelSize, c.onSkySecondary, room = w - 2 * margin - eyeSize - 6f)
            val eyeX = margin + paint.measureText(label) + 6f + eyeSize / 2
            val eyeY = labelBase - labelSize * 0.36f
            icon(if (spec.hidden) R.drawable.ic_widget_eye_off else R.drawable.ic_widget_eye, eyeX, eyeY, eyeSize, c.onSkySecondary)

            var size = if (spec.small) (ground * 0.25f).coerceIn(24f, 32f) else (ground * 0.27f).coerceIn(26f, 46f)
            val digits = amount.removePrefix("₹")
            // The small widget always leaves room for the sun beside it.
            val room = w - 2 * margin - if (spec.small) 2 * SMALL_SUN + 10f else 0f
            val wide = figureWidth(digits, size)
            if (wide > room) size *= room / wide
            val figureTop = labelBase + if (tight) 7f else 9f
            size = min(size, (ground - figureTop - 7f) / capHeight)
            val figureBase = figureTop + size * capHeight
            val figureEnd = margin + if (spec.hidden) dots(figureTop, size) else figure(digits, figureBase, size)

            // Under the figure when there's height for it. If not, beside it,
            // where a sun would be behind the roofs; the small one has no
            // room there either.
            val eyeEnd = eyeX + eyeSize / 2
            val under = ground - figureBase - 10f
            if (under < 34f && !spec.small) {
                skyline(days, today, from = max(figureEnd, eyeEnd) + 14f, tallest = ground - 12f)
            } else {
                sun(figureEnd, eyeEnd, today, days.size)
                if (under >= 14f) skyline(days, today, from = 0f, tallest = min(under, ground * 0.62f))
            }
            return eyeX to eyeY
        }

        /** Nothing saved to show yet: just the question the buttons answer. */
        private fun ask(): Pair<Float, Float>? {
            val line = context.getString(R.string.widget_ask)
            // The small one breaks it in two, near the middle.
            val split = if (spec.small) line.lastIndexOf(' ', line.length / 2 + 2) else -1
            val lines = if (split > 0) listOf(line.substring(0, split), line.substring(split + 1)) else listOf(line)
            val room = w - 2 * margin
            var size = if (spec.small) 20f else 24f
            use(figures, size)
            size *= min(1f, room / lines.maxOf { paint.measureText(it) })
            val top = min(margin, (ground - lines.size * size * 1.2f) / 2).coerceAtLeast(4f)
            var end = 0f
            lines.forEachIndexed { i, s ->
                text(s, margin, top + size * (0.9f + 1.2f * i), figures, size, c.onSky, room)
                end = top + size * 1.2f * (i + 1)
            }
            // The sun comes up behind the street, if there's sky left for it.
            val r = if (spec.small) 19f else 24f
            if (ground - end > r + 6f) disc(w - margin - r, ground - 6f, r)
            return null
        }

        private fun figureWidth(digits: String, size: Float): Float {
            use(figures, size, -0.02f)
            val number = paint.measureText(digits)
            use(words, size * 0.5f)
            return paint.measureText("₹") + size * 0.05f + number
        }

        /** "₹28,997" with a small raised ₹, like `RupeeFigure`. */
        private fun figure(digits: String, base: Float, size: Float): Float {
            paint.color = c.onSky
            use(words, size * 0.5f)
            canvas.drawText("₹", margin, base - size * capHeight * 0.5f, paint)
            val x = paint.measureText("₹") + size * 0.05f
            use(figures, size, -0.02f)
            canvas.drawText(digits, margin + x, base, paint)
            return x + paint.measureText(digits)
        }

        /** The hidden amount: always five dots, so they don't hint at it. */
        private fun dots(top: Float, size: Float): Float {
            paint.color = c.onSky
            val r = size * 0.105f
            repeat(5) { canvas.drawCircle(margin + r + it * r * 3.3f, top + size * capHeight / 2, r, paint) }
            return r * 2 + 4 * r * 3.3f
        }

        /** The sun, or moon, right of the figure; it crosses with the month. */
        private fun sun(figureEnd: Float, eyeEnd: Float, today: Int, days: Int) {
            val r = if (spec.small) SMALL_SUN else 15f
            val last = w - margin - r
            // Mostly clear of the figure's width, so the sun stays where it is
            // when the amount is hidden.
            val first = if (spec.small) last else max(figureEnd + 14f, w * 0.56f) + r
            if (first > last || first - r < eyeEnd + 6f) return
            val t = (today + 0.5f) / days
            val arc = if (spec.small) 0f else (1 - sin(PI * t).toFloat()) * 8f
            disc(first + (last - first) * t, margin + r + 2f + arc, r)
        }

        private fun disc(x: Float, y: Float, r: Float) {
            val shape = Path().apply { addCircle(x, y, r, Path.Direction.CW) }
            if (c == Palette.NIGHT) {
                val bite = Path().apply { addCircle(x + r * 0.45f, y - r * 0.32f, r * 0.86f, Path.Direction.CW) }
                shape.op(bite, Path.Op.DIFFERENCE)
            }
            paint.color = c.sunMoon
            canvas.drawPath(shape, paint)
        }

        // ---- Skyline ------------------------------------------------------

        private fun skyline(days: List<WidgetDay>, today: Int, from: Float, tallest: Float) {
            val slot = (w - from) / days.size
            val k = (slot / 12.6f).coerceIn(0.8f, 2f)
            val most = max(1e-9, days.maxOf { it.height })
            val smallest = min(17f * k.coerceAtMost(1.3f), tallest * 0.45f)
            days.forEachIndexed { i, day ->
                val h = (day.height / most).toFloat()
                val height = if (h == 0f) 4f else smallest * min(1f, h * 8) + h * (tallest - smallest)
                val lit = i == today
                paint.color = if (lit) c.buildingLit else c.building
                if (i > today) paint.alpha = 140
                // Edges on whole pixels, so every gap is equally sharp.
                val left = snap(from + i * slot)
                val gap = if (i > today || i == days.lastIndex) 0f else snap(1.2f)
                val right = snap(from + (i + 1) * slot) - gap
                val top = snap(ground - height)
                canvas.drawRect(left, top, right, ground, paint)
                if (h == 0f) return@forEachIndexed
                paint.color = if (lit) c.windowLit else c.sky
                if (!lit) paint.alpha = 191
                windows(left, right, top, k, day.payments)
            }
        }

        /** A window per payment, two to a floor, as many as fit. */
        private fun windows(left: Float, right: Float, top: Float, k: Float, count: Int) {
            val ww = 2.8f * k
            val wh = 4.6f * k
            val gap = 1.4f * k
            if (right - left < 2 * ww + gap + 1f) return
            val x = left + (right - left - 2 * ww - gap) / 2
            for (n in 0 until count) {
                val y = top + 5.5f * k + (n / 2) * 8.2f * k
                if (y + wh > ground - 2.5f) return
                val wx = x + (n % 2) * (ww + gap)
                canvas.drawRect(wx, y, wx + ww, y + wh, paint)
            }
        }

        private fun snap(dp: Float) = (dp * scale).roundToInt() / scale

        // ---- Street -------------------------------------------------------

        private fun street(corner: Float) {
            paint.color = c.street
            val d = corner * 2
            canvas.drawPath(
                Path().apply {
                    moveTo(0f, ground)
                    lineTo(w, ground)
                    lineTo(w, spec.height - corner)
                    arcTo(RectF(w - d, spec.height - d, w, spec.height), 0f, 90f)
                    lineTo(corner, spec.height)
                    arcTo(RectF(0f, spec.height - d, d, spec.height), 90f, 90f)
                    close()
                },
                paint,
            )
            if (spec.small) return smallButton()
            val zone = w / BUTTONS.size
            val size = 12.5f * textScale
            BUTTONS.forEachIndexed { i, (iconId, label) ->
                val x = zone * (i + 0.5f)
                val color = if (i == BUTTONS.lastIndex) ADD else ON_STREET
                icon(iconId, x, ground + 20f, 20f, color)
                text(context.getString(label), x, ground + 34f + size * 0.86f, words, size, color, room = zone - 6f, centred = true)
            }
        }

        private fun smallButton() {
            val label = context.getString(R.string.widget_add_short)
            val size = 14f * textScale
            use(words, size)
            val total = 18f + 7f + paint.measureText(label)
            val left = (w - total) / 2
            val y = ground + spec.street / 2
            icon(R.drawable.ic_widget_add, left + 9f, y, 18f, ADD)
            text(label, left + 25f, y + size * 0.35f, words, size, ADD, room = w)
        }

        // ---- Text and icons -----------------------------------------------

        private fun use(face: Typeface, size: Float, spacing: Float = 0f) {
            paint.typeface = face
            paint.textSize = size
            paint.letterSpacing = spacing
        }

        /** Writes [s] at [x] on [base], smaller if it's wider than [room]. */
        private fun text(
            s: String,
            x: Float,
            base: Float,
            face: Typeface,
            size: Float,
            color: Int,
            room: Float,
            centred: Boolean = false,
        ) {
            paint.color = color
            use(face, size)
            val wide = paint.measureText(s)
            if (wide > room) paint.textSize = size * room / wide
            canvas.drawText(s, if (centred) x - paint.measureText(s) / 2 else x, base, paint)
        }

        private fun icon(id: Int, x: Float, y: Float, size: Float, color: Int) {
            val drawable = context.getDrawable(id)?.mutate() ?: return
            drawable.setTint(color)
            // Bounds are whole numbers: drawn at 24 per side, then scaled.
            canvas.save()
            canvas.translate(x - size / 2, y - size / 2)
            canvas.scale(size / 24f, size / 24f)
            drawable.setBounds(0, 0, 24, 24)
            drawable.draw(canvas)
            canvas.restore()
        }
    }

    private companion object {
        /** Radius of the small widget's sun. */
        const val SMALL_SUN = 12f

        /** Words on the street, and the button that adds anything. */
        const val ON_STREET = 0xFFF0FBF6.toInt()
        const val ADD = 0xFFFFE9A0.toInt()

        val BUTTONS = listOf(
            R.drawable.ic_widget_food to R.string.widget_food,
            R.drawable.ic_widget_travel to R.string.widget_travel,
            R.drawable.ic_widget_groceries to R.string.widget_groceries,
            R.drawable.ic_widget_add to R.string.widget_other,
        )
    }
}
