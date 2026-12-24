package my.simpan.simpanqr

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Typeface
import android.os.Build
import android.text.Layout
import android.text.StaticLayout
import android.text.TextPaint
import android.text.TextUtils
import android.util.TypedValue
import android.content.Context
import androidx.annotation.RequiresApi
import androidx.compose.remote.core.RcPlatformServices
import androidx.compose.remote.core.RemoteContext
import androidx.compose.remote.core.operations.Utils
import androidx.compose.remote.core.operations.layout.modifiers.DimensionModifierOperation
import androidx.compose.remote.creation.Rc.FloatExpression.ABS
import androidx.compose.remote.creation.Rc.FloatExpression.ADD
import androidx.compose.remote.creation.Rc.FloatExpression.CEIL
import androidx.compose.remote.creation.Rc.FloatExpression.DIV
import androidx.compose.remote.creation.Rc.FloatExpression.FLOOR
import androidx.compose.remote.creation.Rc.FloatExpression.MAX
import androidx.compose.remote.creation.Rc.FloatExpression.MIN
import androidx.compose.remote.creation.Rc.FloatExpression.MOD
import androidx.compose.remote.creation.Rc.FloatExpression.MUL
import androidx.compose.remote.creation.Rc.FloatExpression.SIGN
import androidx.compose.remote.creation.Rc.FloatExpression.SUB
import androidx.compose.remote.creation.RemoteComposeWriter
import androidx.compose.remote.creation.actions.HostAction
import androidx.compose.remote.creation.modifiers.RecordingModifier
import androidx.compose.remote.creation.modifiers.WidthModifier
import java.io.ByteArrayOutputStream
import kotlin.math.sqrt

/** Android refuses larger widgets, or shows a warning sign in place of their images. */
private const val MAX_BYTES = 400_000
private const val MAX_PIXELS = 4_000_000

/** How far a card moves, as a part of its height, before it counts as a swipe. */
private const val STILL = .03f
/** Seconds of drawing after the last movement, enough to reach the moment the finger lifts. */
private const val AWAKE = .2f
/** How much smaller a card gets on its way out. */
private const val SHRINK = .16f

/**
 * Cards that follow the finger and snap into place. Android 16 is the first version whose
 * widgets can draw their own motion. The card at position n runs the action n + 1.
 */
@RequiresApi(Build.VERSION_CODES.BAKLAVA)
internal class Slide(private val c: Context, private val cards: List<Face>, private val w: Int, private val h: Int) {
    private val density = c.resources.displayMetrics.density
    private fun dp(value: Int) = value * density
    private val out = RemoteComposeWriter(w,h,cards.joinToString { "${it.bank} QR code".trim() },6,0,Images)
    private var pixels = 0
    private var whole = true

    private fun of(vararg steps: Float): Float = out.floatExpression(*steps)

    /** Null when a stack has to show the cards instead. */
    fun draw(): ByteArray? {
        out.root {
            out.startBox(RecordingModifier().fillMaxSize())
            val taps = mutableListOf<Float>()
            out.startCanvas(RecordingModifier().fillMaxSize())
            pile(taps)
            out.endCanvas()
            // A lifted finger counts as a tap even after a swipe, so only a card at rest can be tapped.
            // The others have no width, because Android never shows a hidden area again. Only a
            // change of a width in dp makes it lay them out. More than the full width is fine.
            taps.forEachIndexed { at, room ->
                out.box(RecordingModifier().then(WidthModifier(DimensionModifierOperation.Type.EXACT_DP,room)).fillMaxHeight().animationSpec(0).onClick(HostAction(at + 1)))
            }
            out.endBox()
        }
        if (!whole || pixels > MAX_PIXELS) return null
        return out.encodeToByteArray().takeIf { it.size < MAX_BYTES }
    }

    private fun pile(taps: MutableList<Float>) {
        val wide = out.addComponentWidthValue()
        val high = out.addComponentHeightValue()
        val count = cards.size.toFloat()
        val step = of(high,dp(14),ADD)
        // Which card is in front, counted from 0. In between two cards it is a fraction.
        val front = if (cards.size < 2) 0f else {
            // A swipe ends at most one card further, so these follow the position they limit.
            val self = Utils.asNan(out.nextId() + 4)
            val low = of(self,CEIL,1f,SUB)
            val top = of(self,FLOOR,1f,ADD)
            val stops = of(top,low,SUB)
            val drag = out.addTouch(0f,low,top,RemoteComposeWriter.STOP_NOTCHES_EVEN.toInt(),0f,0,
                floatArrayOf(stops),out.easing(12f,5f,7f),Utils.asNan(RemoteContext.ID_TOUCH_POS_Y),step,DIV,-1f,MUL)
            check(Utils.idFromNan(drag) == Utils.idFromNan(self))
            // Left alone, Android redraws only every second frame once the finger lifts. Nothing shows
            // this value, but animating it during the drag asks for every frame, and that carries on.
            out.floatExpression(floatArrayOf(drag),out.anim(AWAKE))
            val near = of(drag,.5f,ADD,FLOOR)
            val off = of(drag,near,SUB)
            // Ignores tiny movements, so a swipe between home screens leaves the card in place.
            of(off,ABS,STILL,SUB,0f,MAX,1 / (1 - 2 * STILL),MUL,off,SIGN,MUL,near,ADD,
                // Going past the last card starts over, both ways.
                count,MOD,count,ADD,count,MOD)
        }
        val fit = of(wide,w.toFloat(),DIV,high,h.toFloat(),DIV,MIN)
        val left = of(wide,fit,w.toFloat(),MUL,SUB,.5f,MUL)
        val top = of(high,fit,h.toFloat(),MUL,SUB,.5f,MUL)
        val middle = of(wide,.5f,MUL)
        val center = of(high,.5f,MUL)
        cards.forEachIndexed { at, face ->
            // How many cards away from the front this one is, the shorter way around.
            val away = if (cards.size < 2) 0f else
                of(at + 1.5f * count,front,SUB,count,MOD,count / 2,SUB)
            out.save()
            if (cards.size > 1) {
                val size = of(1f,away,ABS,SHRINK,MUL,SUB)
                out.translate(0f,of(away,step,MUL))
                out.scale(size,size,middle,center)
            }
            color(face.color)
            out.drawRoundRect(0f,0f,wide,high,dp(24),dp(24))
            out.translate(left,top)
            out.scale(fit,fit)
            face(face,if (cards.size > 1) "${at + 1} of ${cards.size}" else "")
            out.restore()
            taps += if (cards.size < 2) wide else of(1f,away,ABS,1000f,MUL,SUB,0f,MAX,wide,MUL)
        }
    }

    private fun color(value: Int) {
        out.rcPaint.setAntiAlias(true).setColor(value).commit()
    }

    private fun face(face: Face, place: String) {
        val ink = if (Color.luminance(face.color) > .25f) NIGHT else Color.WHITE
        val edge = dp(16)
        val notes = Line(face.notes,15,true,ink)
        val name = Line(face.name,13,false,ink)
        val count = Line(place,12,true,ink)
        val mark = logo(face)
        if (w > h * 1.2f) {
            val side = h - 2 * edge
            code(face,edge,edge,side)
            val from = edge + side + dp(14)
            val room = w - edge - from
            val rows = listOf(notes,name).mapNotNull { it.draw(room,2,true) }
            val space = if (mark == null) 0f else dp(48)
            var y = (h - dp(18) - space - rows.sumOf { it.height }) / 2
            if (mark != null) picture(mark,from,y,room,dp(40))
            y += space
            for (row in rows) { stamp(row,from,y); y += row.height }
            count.draw(room,1,false)?.let { stamp(it,w - dp(20) - it.width,h - dp(12) - it.height) }
        } else {
            val total = count.draw(w / 2f,1,false)
            val room = w - 2 * dp(20) - (total?.let { it.width + dp(12) } ?: 0f)
            val label = notes.draw(room,1,false)
            val foot = maxOf(label?.height ?: 0,total?.height ?: 0).toFloat()
            val from = edge + if (mark == null) 0f else dp(46)
            val until = h - edge - if (foot == 0f) 0f else foot + dp(8)
            if (mark != null) picture(mark,edge,edge,w - 2 * edge,dp(34))
            // As in the app, the name is on the white panel under the code. The quiet zone keeps them apart.
            val owner = Line(face.name,14,true,NIGHT)
            val strip = owner.draw(w - 2 * edge,1,false)?.let { it.height + dp(10) } ?: 0f
            val side = minOf(w - 2 * edge,until - from - strip)
            val x = (w - side) / 2
            val y = from + (until - from - side - strip) / 2
            code(face,x,y,side,strip)
            owner.draw(side - dp(16),1,false)?.let { stamp(it,(w - it.width) / 2f,y + side) }
            val line = h - edge - foot / 2
            label?.let { stamp(it,dp(20),line - it.height / 2f) }
            total?.let { stamp(it,w - dp(20) - it.width,line - it.height / 2f) }
        }
    }

    /** The QR on a white panel, with room for a name below it. Whole pixels per module keep it sharp. */
    private fun code(face: Face, x: Float, y: Float, side: Float, strip: Float = 0f) {
        val qr = modules(face.png)
        if (qr.width > 200) { whole = false; return }
        val dots = IntArray(qr.width * qr.width)
        qr.getPixels(dots,0,qr.width,0,0,qr.width,qr.width)
        for (i in dots.indices) dots[i] = if (dots[i] and 0xff < 128) PINK else Color.WHITE
        val image = Bitmap.createBitmap(dots,qr.width,qr.width,Bitmap.Config.ARGB_8888)
        color(Color.WHITE)
        // The corners cut into the quiet zone only.
        out.drawRoundRect(x,y,x + side,y + side + strip,side * .055f,side * .055f)
        val pitch = maxOf(1f,(side / qr.width).toInt().toFloat())
        // The quiet zone is already white, and leaving it out keeps the corners round.
        val rim = 2
        val inner = qr.width - 2 * rim
        val from = (side - pitch * inner) / 2
        // Some phones smooth an image as they enlarge it, so it is stored at the size it is
        // drawn, or as close to that as many cards allow.
        val room = MAX_PIXELS / 2 / cards.size
        val grow = minOf(pitch.toInt(),(sqrt(room.toFloat()) / inner).toInt()).coerceAtLeast(1)
        val dotted = Bitmap.createBitmap(image,rim,rim,inner,inner)
        out.rcPaint.setFilterBitmap(false).commit()
        bitmap(Bitmap.createScaledBitmap(dotted,inner * grow,inner * grow,false),
            (x + from).toInt().toFloat(),(y + from).toInt().toFloat(),pitch * inner,pitch * inner)
        out.rcPaint.setFilterBitmap(true).commit()
    }

    private fun picture(image: Bitmap, x: Float, y: Float, room: Float, high: Float) {
        val scale = minOf(room / image.width,high / image.height)
        val width = image.width * scale
        val height = image.height * scale
        bitmap(image,x + (room - width) / 2,y + (high - height) / 2,width,height)
    }
    private fun stamp(image: Bitmap, x: Float, y: Float) =
        bitmap(image,x.toInt().toFloat(),y.toInt().toFloat(),image.width.toFloat(),image.height.toFloat())
    private fun bitmap(image: Bitmap, x: Float, y: Float, width: Float, height: Float) {
        pixels += image.width * image.height
        out.drawBitmap(out.addBitmap(image),x,y,x + width,y + height,null)
    }

    /** Text as an image, because this kind of widget cannot shorten it with dots. */
    private inner class Line(val text: String, size: Int, bold: Boolean, ink: Int) {
        val paint = TextPaint(Paint.ANTI_ALIAS_FLAG).apply {
            color = ink
            textSize = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_SP,size.toFloat(),c.resources.displayMetrics)
            typeface = if (bold) Typeface.DEFAULT_BOLD else Typeface.DEFAULT
        }
        fun draw(room: Float, lines: Int, centered: Boolean): Bitmap? {
            if (text.isBlank() || room < 1) return null
            val full = kotlin.math.ceil(Layout.getDesiredWidth(text,paint)).toInt()
            val width = if (centered) room.toInt() else minOf(full,room.toInt())
            val block = StaticLayout.Builder.obtain(text,0,text.length,paint,width).setMaxLines(lines)
                .setEllipsize(TextUtils.TruncateAt.END).setIncludePad(false)
                .setAlignment(if (centered) Layout.Alignment.ALIGN_CENTER else Layout.Alignment.ALIGN_NORMAL).build()
            return Bitmap.createBitmap(width,maxOf(1,block.height),Bitmap.Config.ARGB_8888).also { block.draw(Canvas(it)) }
        }
    }
}

/** Stores images as PNG. The rest is for features that widget does not use. */
private object Images : RcPlatformServices {
    override fun imageToByteArray(image: Any) =
        ByteArrayOutputStream().also { (image as Bitmap).compress(Bitmap.CompressFormat.PNG,100,it) }.toByteArray()
    override fun getImageWidth(image: Any) = (image as Bitmap).width
    override fun getImageHeight(image: Any) = (image as Bitmap).height
    override fun isAlpha8Image(image: Any) = false
    override fun pathToFloatArray(path: Any): FloatArray? = null
    override fun parsePath(pathData: String): Any = throw UnsupportedOperationException()
    override fun log(category: RcPlatformServices.LogCategory, message: String) {}
}
