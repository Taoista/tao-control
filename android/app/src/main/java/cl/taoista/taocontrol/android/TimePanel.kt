package cl.taoista.taocontrol.android

import android.content.Context
import android.graphics.*
import android.view.View
import java.time.ZonedDateTime
import java.time.format.DateTimeFormatter
import java.util.Locale
import kotlin.math.*

class TimePanel(context: Context, private val calendar: Boolean, private val style: String,
                choice: String, private val ink: Int, private val accent: Int) : View(context) {
    private val spanish = Locale.forLanguageTag("es")
    private val paint = Paint(Paint.ANTI_ALIAS_FLAG)
    private val color = Color.parseColor(when(choice) {
        "Ámbar" -> "#cc9437"; "Menta" -> "#3ac8a3"; "Coral" -> "#ed745f"
        "Celeste" -> "#57a9dd"; "Violeta" -> "#ae82e8"
        else -> when(style) {
            "Anillos" -> "#ae82e8"; "Segmentos" -> "#ed745f"; "Puntos" -> "#3ac8a3"
            "Binario","Fichas" -> "#57a9dd"; else -> "#cc9437"
        }
    })
    private var now: ZonedDateTime? = null
    fun update(value: ZonedDateTime?) {
        if (now?.toEpochSecond() == value?.toEpochSecond()) return
        now = value
        contentDescription = value?.format(fmt(if (calendar) "MMMM yyyy" else "HH:mm:ss"))
        invalidate()
    }
    private fun fmt(pattern: String) = DateTimeFormatter.ofPattern(pattern,spanish)
    private fun label(c:Canvas,s:String,x:Float,y:Float,size:Float,tint:Int, font:Typeface=Typeface.DEFAULT) {
        paint.style=Paint.Style.FILL; paint.color=tint; paint.typeface=font
        paint.textSize=size; paint.textAlign=Paint.Align.CENTER
        c.drawText(s,x,y-(paint.ascent()+paint.descent())/2,paint)
    }
    override fun onDraw(c: Canvas) {
        val t = now ?: return
        val w=width.toFloat(); val h=height.toFloat()
        if (calendar) {
            val first=t.toLocalDate().withDayOfMonth(1)
            label(c,t.format(fmt("MMMM yyyy")),w/2,h*.11f,h*.09f,ink)
            val step=w*.115f
            val left=w/2-3*step
            listOf("lun","mar","mié","jue","vie","sáb","dom").forEachIndexed { i,s ->
                label(c,s,left+i*step,h*.25f,h*.05f,accent)
            }
            for (day in 1..first.lengthOfMonth()) {
                val i=day+first.dayOfWeek.value-2
                val x=left+i%7*step; val y=h*(.36f+i/7*.107f)
                if (day==t.dayOfMonth) { paint.color=accent; c.drawCircle(x,y,h*.047f,paint) }
                label(c,day.toString(),x,y,h*.055f,if(day==t.dayOfMonth) Color.BLACK else ink)
            }
            return
        }
        val cx=w/2; val cy=h*.44f; val radius=h*.32f
        val time=t.format(fmt("HH:mm:ss"))
        when(style) {
            "Clásico","Puntos" -> {
                fun point(angle:Double, r:Float) = PointF(cx+sin(angle).toFloat()*r,cy-cos(angle).toFloat()*r)
                for (i in 0 until 60) {
                    val pt=point(i*Math.PI/30,radius)
                    paint.color=if(i%5==0) color else ink
                    c.drawCircle(pt.x,pt.y,radius*(if(i%5==0 && style=="Puntos") .055f else if(i%5==0) .028f else .010f),paint)
                }
                fun hand(turn:Double,length:Float,thick:Float,tint:Int) {
                    val pt=point(turn*Math.PI*2,length*radius)
                    paint.color=tint; paint.strokeWidth=radius*thick; paint.strokeCap=Paint.Cap.ROUND
                    c.drawLine(cx,cy,pt.x,pt.y,paint)
                }
                hand((t.hour+t.minute/60.0)/12,.54f,.055f,ink)
                hand((t.minute+t.second/60.0)/60,.80f,.038f,ink)
                hand(t.second/60.0,.88f,.013f,color)
                paint.color=color; c.drawCircle(cx,cy,radius*.05f,paint)
            }
            "Anillos" -> {
                listOf((t.hour%12+t.minute/60f)/12,t.minute/60f,t.second/60f).forEachIndexed { i,v ->
                    val r=radius*(1-i*.16f)
                    paint.style=Paint.Style.STROKE; paint.strokeWidth=radius*.085f; paint.color=color
                    paint.alpha=50; c.drawCircle(cx,cy,r,paint); paint.alpha=255
                    c.drawArc(cx-r,cy-r,cx+r,cy+r,-90f,360*v,false,paint)
                }
                label(c,time,cx,cy,radius*.31f,ink)
            }
            "Binario" -> {
                val digits=time.filter(Char::isDigit)
                digits.forEachIndexed { col,ch ->
                    for (bit in 0..3) {
                        paint.style=Paint.Style.FILL; paint.color=color
                        paint.alpha=if(ch.digitToInt() and (1 shl bit)!=0) 255 else 45
                        c.drawCircle(cx+(col-2.5f)*radius*.57f,cy+(1.5f-bit)*radius*.45f,radius*.13f,paint)
                    }
                }
                paint.alpha=255
            }
            "Fichas" -> time.split(':').forEachIndexed { i,s ->
                val x=cx+(i-1)*radius*1.52f
                paint.color=Color.rgb(38,48,62); c.drawRoundRect(x-radius*.68f,cy-radius*.64f,x+radius*.68f,cy+radius*.64f,12f,12f,paint)
                label(c,s,x,cy,radius*.92f,color,Typeface.DEFAULT_BOLD)
            }
            "Segmentos" -> {
                val masks=intArrayOf(63,6,91,79,102,109,125,7,127,111)
                val unit=min(w/27,h/8)
                var x=cx-unit*9.4f
                for (ch in time) {
                    if (ch==':') {
                        paint.color=color
                        for (offset in listOf(-.55f,.55f)) c.drawCircle(x,cy+offset*unit,unit*.12f,paint)
                        x+=unit; continue
                    }
                    val segments=listOf(floatArrayOf(0f,-2f,1.7f,-2f),floatArrayOf(1.7f,-2f,1.7f,0f),
                        floatArrayOf(1.7f,0f,1.7f,2f),floatArrayOf(0f,2f,1.7f,2f),floatArrayOf(0f,0f,0f,2f),
                        floatArrayOf(0f,-2f,0f,0f),floatArrayOf(0f,0f,1.7f,0f))
                    segments.forEachIndexed { i,a ->
                        paint.color=color; paint.alpha=if(masks[ch.digitToInt()] and (1 shl i)!=0) 255 else 34
                        paint.strokeWidth=unit*.16f
                        c.drawLine(x+a[0]*unit,cy+a[1]*unit,x+a[2]*unit,cy+a[3]*unit,paint)
                    }
                    x+=unit*2.8f
                }
                paint.alpha=255
            }
            else -> label(c,time,cx,cy,min(w/6,h*.4f),color,Typeface.SERIF)
        }
        label(c,t.format(fmt("EEEE, d 'de' MMMM")),cx,h*.87f,h*.065f,ink)
    }
}
