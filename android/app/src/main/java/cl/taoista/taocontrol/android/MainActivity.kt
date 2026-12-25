package cl.taoista.taocontrol.android

import android.app.Activity
import android.content.res.ColorStateList
import android.graphics.*
import android.graphics.drawable.*
import android.os.*
import android.util.Base64
import android.view.*
import android.widget.*
import org.json.*
import java.io.File
import java.time.*
import java.util.UUID
import java.util.concurrent.Executors
import kotlin.math.*

class MainActivity : Activity() {
    private lateinit var panel: FrameLayout
    private lateinit var status: TextView
    private lateinit var slider: SeekBar
    private lateinit var face: TimePanel
    private val io = Executors.newSingleThreadExecutor()
    private val handler = Handler(Looper.getMainLooper())
    private var active = false
    private var page = 1
    private var deck = JSONObject()
    private var state = JSONObject()
    private var packetTime = Double.NaN
    private var received = 0L
    private var fresh = false
    private var touchingVolume = false
    private var volumeSent = 0L
    private var desiredMute: Boolean? = null
    private var pending = JSONArray()
    private var startX = 0f
    private var startY = 0f
    private var swipingVolume = false
    private val tiles = mutableListOf<TextView>()
    private val density get() = resources.displayMetrics.density
    private fun dp(value: Int) = (value * density).roundToInt()
    private val light get() = deck.optString("theme") == "Blanco"
    private val ink get() = if (light) 0xff18323f.toInt() else Color.WHITE
    private val accent get() = Color.parseColor(when (deck.optString("theme")) {
        "Morado" -> "#c4a5ff"; "Oscuro" -> "#dedede"; "Blanco" -> "#20567c"; else -> "#55e4c7"
    })

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        @Suppress("DEPRECATION")
        window.decorView.systemUiVisibility = 5894
        pending = runCatching { JSONArray(File(filesDir, "transport.json").readText()) }.getOrDefault(JSONArray())
        panel = FrameLayout(this)
        setContentView(panel)
        panel.addOnLayoutChangeListener { _, l,t,r,b, ol,ot,orr,ob ->
            if (r-l != orr-ol || b-t != ob-ot) panel.post { render() }
        }
    }

    override fun onResume() { super.onResume(); active = true; poll.run() }
    override fun onPause() { active = false; handler.removeCallbacks(poll); super.onPause() }
    override fun onDestroy() { io.shutdown(); super.onDestroy() }

    private val poll = object : Runnable {
        override fun run() {
            if (!active) return
            io.execute {
                val file = File(filesDir, "playback.json")
                val modified = file.lastModified()
                val snapshot = if (modified != 0L && modified != lastRead)
                    runCatching { JSONObject(file.readText()) }.getOrNull() else null
                if (snapshot != null) lastRead = modified
                runOnUiThread {
                    if (!active) return@runOnUiThread
                    if (snapshot != null) accept(snapshot, modified)
                    refresh()
                    handler.removeCallbacks(this)
                    handler.postDelayed(this, 200)
                }
            }
        }
        private var lastRead = -1L
    }

    private fun accept(value: JSONObject, modified: Long) {
        val design = value.optJSONObject("deck") ?: return
        if (design.optJSONArray("keys")?.length() != 18) return
        state = value
        packetTime = value.optDouble("date")
        received = SystemClock.elapsedRealtime() - (System.currentTimeMillis() - modified).coerceAtLeast(0)
        val receipts = value.optJSONArray("receipts") ?: JSONArray()
        val byId = (0 until receipts.length()).map { receipts.getJSONObject(it) }
            .associateBy { it.getString("id").lowercase() }
        val remaining = JSONArray()
        for (i in 0 until pending.length()) {
            val request = pending.getJSONObject(i)
            val receipt = byId[request.getString("id").lowercase()]
            if (receipt == null && abs(request.getDouble("date") - packetTime) < 15) {
                remaining.put(request)
            } else if (receipt != null && !receipt.isNull("error")) {
                Toast.makeText(this, receipt.getString("error"), Toast.LENGTH_SHORT).show()
            }
        }
        if (remaining.length() != pending.length()) {
            pending = remaining
            desiredMute = (0 until pending.length()).map { pending.getJSONObject(it) }
                .lastOrNull { it.has("level") }?.let { it.optInt("level") == 1 }
            write("transport", pending.toString())
        }
        if (design.optString("revision") != deck.optString("revision")) { deck = design; render() }
    }

    private fun hostDate() = packetTime + (SystemClock.elapsedRealtime() - received) / 1000.0
    private fun write(name: String, data: String) {
        io.execute {
            val temp = File(filesDir, "$name.tmp")
            temp.writeText(data)
            android.system.Os.rename(temp.path, File(filesDir, "$name.json").path)
        }
    }
    private fun request(action: String) = JSONObject().put("action", action)
        .put("date", hostDate()).put("id", UUID.randomUUID().toString())
    private fun press(slot: Int) {
        if (!fresh) return
        val key = deck.getJSONArray("keys").getJSONObject(slot)
        val req = request("deckKey").put("slot", slot).put("revision", deck.getString("revision"))
        if (key.optString("destination") == "mute") {
            val next = !(desiredMute ?: state.optBoolean("muted"))
            desiredMute = next
            req.put("level", if (next) 1 else 0)
        }
        pending.put(req)
        write("transport", pending.toString())
    }
    private fun refresh() {
        fresh = received != 0L && SystemClock.elapsedRealtime() - received < 5000
        if (!::status.isInitialized) return
        status.text = if (fresh) "" else "Conecta el móvil al Mac y selecciona Configurar dispositivo"
        status.visibility = if (fresh) View.GONE else View.VISIBLE
        if (page == 1 && ::slider.isInitialized) {
            tiles.forEach { it.isEnabled = fresh && it.text.isNotEmpty() }
            slider.isEnabled = fresh && !state.isNull("volume")
            if (!touchingVolume && SystemClock.elapsedRealtime() - volumeSent > 1500)
                slider.progress = state.optInt("volume", 0)
        } else if (::face.isInitialized) {
            val time = if (fresh) Instant.ofEpochMilli(((hostDate() + 978307200) * 1000).toLong())
                .atZone(runCatching { ZoneId.of(state.optString("hostTimeZone")) }.getOrDefault(ZoneOffset.UTC)) else null
            face.update(time)
        }
    }

    private fun text(size: Float) = TextView(this).apply {
        gravity = Gravity.CENTER; textSize = size; setTextColor(ink)
    }
    private fun put(view: View, x: Int, y: Int, w: Int, h: Int) {
        panel.addView(view, FrameLayout.LayoutParams(w,h).apply { leftMargin=x; topMargin=y })
    }
    private fun render() {
        val w = panel.width; val h = panel.height
        if (w == 0 || h == 0) return
        panel.removeAllViews(); tiles.clear()
        val base = when (deck.optString("theme")) {
            "Morado" -> "#2f1942"; "Oscuro" -> "#202124"; "Blanco" -> "#eef3f6"; else -> "#102b30"
        }
        panel.background = GradientDrawable(GradientDrawable.Orientation.TL_BR,
            intArrayOf(Color.parseColor(base), if (light) Color.WHITE else Color.rgb(5,9,13)))
        if (page == 1) {
            val gap = dp(5); val rail = dp(76).coerceAtMost(w/5)
            val side = min((w-rail-gap*7)/6, (h-gap*4)/3)
            val left = (w-rail-6*(side+gap)+gap)/2
            val top = (h-3*(side+gap)+gap)/2
            for (slot in 0 until 18) {
                val key = deck.optJSONArray("keys")?.optJSONObject(slot)
                val tile = text(12f)
                val filled = !key?.optString("destination").isNullOrBlank()
                tile.background = RippleDrawable(ColorStateList.valueOf(accent), GradientDrawable().apply {
                    cornerRadius = dp(12).toFloat()
                    setColor(if (light) Color.WHITE else Color.rgb(23,34,43))
                    setStroke(dp(1), if (filled) Color.argb(115,100,158,159) else Color.argb(60,120,140,144))
                }, null)
                if (filled) {
                    tile.text = key.optString("name"); tile.maxLines = 1
                    tile.ellipsize = android.text.TextUtils.TruncateAt.END
                    val iconSize = (side * 0.40f).toInt()
                    tile.setPadding(dp(2), (side-iconSize-dp(18))/2, dp(2), dp(4))
                    val icon = icon(key)
                    icon.setBounds(0,0,iconSize,iconSize)
                    tile.setCompoundDrawables(null,icon,null,null)
                    tile.setOnClickListener { press(slot) }
                }
                tiles.add(tile)
                put(tile,left+(slot%6)*(side+gap),top+(slot/6)*(side+gap),side,side)
            }
            val center = w-rail/2
            val length = (h*0.72).toInt()
            slider = SeekBar(this).apply {
                contentDescription = "Volumen del Mac"; rotation = -90f
                progressTintList = ColorStateList.valueOf(accent); thumbTintList = progressTintList
                setOnSeekBarChangeListener(object : SeekBar.OnSeekBarChangeListener {
                    override fun onStartTrackingTouch(bar: SeekBar) { touchingVolume = true }
                    override fun onStopTrackingTouch(bar: SeekBar) { touchingVolume = false; sendVolume(bar.progress) }
                    override fun onProgressChanged(bar: SeekBar, level: Int, user: Boolean) {
                        if (user && SystemClock.elapsedRealtime()-volumeSent >= 45) sendVolume(level)
                    }
                })
            }
            put(slider,center-length/2,(h-dp(46))/2,length,dp(46))
            put(text(11f).apply { text="Volumen" },w-rail,h-dp(32),rail,dp(24))
        } else {
            face = TimePanel(this, page == 0, deck.optString("clockFace","Puntos"),
                deck.optString("clockInk"), ink, accent)
            put(face,0,0,w,h)
        }
        status = text(14f)
        status.setBackgroundColor(if (light) Color.WHITE else Color.rgb(16,28,33))
        put(status,0,0,w,dp(31))
        refresh()

    }

    private fun sendVolume(level: Int) {
        if (!fresh) return
        volumeSent = SystemClock.elapsedRealtime()
        write("volume", request("volume").put("level", level).toString())
    }
    private fun icon(key: JSONObject): Drawable {
        val bitmap = runCatching {
            val bytes = Base64.decode(key.getString("icon"), Base64.DEFAULT)
            BitmapFactory.decodeByteArray(bytes,0,bytes.size)
        }.getOrNull()
        if (bitmap != null) return BitmapDrawable(resources,bitmap)
        val id = when (key.optString("asset")) {
            "logoDiscord" -> R.drawable.discord; "logoClaude" -> R.drawable.claude
            "logoCodex" -> R.drawable.codex; "logoNotion" -> R.drawable.notion
            else -> 0
        }
        if (id != 0) return getDrawable(id)!!
        val b = Bitmap.createBitmap(80,80,Bitmap.Config.ARGB_8888)
        val c = Canvas(b); val p = Paint(Paint.ANTI_ALIAS_FLAG)
        if (key.optString("destination") == "youtube") {
            p.color = Color.RED; c.drawRoundRect(1f,13f,79f,67f,14f,14f,p)
            p.color = Color.WHITE; c.drawPath(Path().apply { moveTo(32f,26f); lineTo(57f,40f); lineTo(32f,54f); close() },p)
        } else {
            p.color = accent; p.textAlign = Paint.Align.CENTER; p.textSize = 56f
            c.drawText(if (key.optString("destination") == "mute") "◖" else key.optString("name").take(1),40f,60f,p)
        }
        return BitmapDrawable(resources,b)
    }

    override fun dispatchTouchEvent(e: MotionEvent): Boolean {
        if (e.actionMasked == MotionEvent.ACTION_DOWN) {
            startX=e.x; startY=e.y; swipingVolume = page==1 && e.x > panel.width-dp(76)
        }
        if (!swipingVolume && e.actionMasked == MotionEvent.ACTION_UP &&
            abs(e.x-startX) > dp(55) && abs(e.x-startX) > abs(e.y-startY)*1.4) {
            val cancel = MotionEvent.obtain(e)
            cancel.action = MotionEvent.ACTION_CANCEL
            super.dispatchTouchEvent(cancel); cancel.recycle()
            page = (page + if (e.x < startX) 1 else -1).coerceIn(0,2)
            render(); return true
        }
        return super.dispatchTouchEvent(e)
    }
}
