package `in`.clutchapp.clutch

import android.accessibilityservice.AccessibilityService
import android.app.KeyguardManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.graphics.PixelFormat
import android.graphics.drawable.GradientDrawable
import android.os.Handler
import android.os.Looper
import android.view.Gravity
import android.view.WindowManager
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import android.widget.TextView

/**
 * Checkout helper (SPEC §5, opt-in, behind a flag). On a payment page of the
 * listed apps it reads the amount and shows a bubble with the best card, which
 * the app precomputes per store (`checkoutHints`). It keeps nothing it reads.
 */
class CheckoutHelperService : AccessibilityService() {
    private var bubble: TextView? = null
    private var shownFor: String? = null
    private var shownOver: String? = null
    private var listening = false
    private val main = Handler(Looper.getMainLooper())
    private val prefs by lazy { getSharedPreferences(PREFS, MODE_PRIVATE) }

    override fun onAccessibilityEvent(event: AccessibilityEvent) {
        val pkg = event.packageName?.toString() ?: return
        val store = STORES[pkg] ?: return hide()
        if (!prefs.getBoolean("app:$pkg", true)) return hide()
        val texts = ArrayList<String>()
        val root = rootInActiveWindow ?: return hide()
        // A late event can arrive when another app is already in front.
        if (root.packageName?.toString() != pkg) return hide()
        collect(root, texts, 0)
        val amount = payableAmount(texts) ?: return hide()
        show(pkg, store, amount)
    }

    /** Visible text, depth-limited: payment pages are shallow enough. */
    private fun collect(n: AccessibilityNodeInfo, out: MutableList<String>, depth: Int) {
        if (depth > 25 || out.size > 400) return
        n.text?.let { out.add(it.toString()) }
        n.contentDescription?.let { out.add(it.toString()) }
        for (i in 0 until n.childCount) n.getChild(i)?.let { collect(it, out, depth + 1) }
    }

    /** The amount next to a "to pay"/"order total" label, only on payment pages. */
    private fun payableAmount(texts: List<String>): Long? {
        val page = texts.joinToString(" ").lowercase()
        if (PAY_CUES.none { page.contains(it) }) return null
        for ((i, t) in texts.withIndex()) {
            val l = t.lowercase()
            if (TOTAL_CUES.none { l.contains(it) }) continue
            for (j in i..minOf(i + 3, texts.size - 1)) {
                rupees(texts[j])?.let { return it }
            }
        }
        return null
    }

    private fun rupees(s: String): Long? = Regex("""(?:₹|rs\.?|inr)\s*([0-9][0-9,]*(?:\.[0-9]{1,2})?)""", RegexOption.IGNORE_CASE)
        .find(s)?.groupValues?.get(1)?.replace(",", "")?.toDoubleOrNull()?.toLong()

    private fun show(pkg: String, store: String, amount: Long) {
        val key = "$pkg:$amount"
        if (shownFor == key) return
        hide()
        val hint = prefs.getString("hint:$store", null) ?: "Tap to see your best card"
        val v = TextView(this).apply {
            text = "Clutch · ₹$amount\n$hint"
            setTextColor(0xFFFFFFFF.toInt())
            textSize = 13f
            setPadding(32, 20, 32, 20)
            background = GradientDrawable().apply { setColor(0xEE1F2A24.toInt()); cornerRadius = 36f }
            setOnClickListener {
                startActivity(
                    Intent(this@CheckoutHelperService, MainActivity::class.java)
                        .putExtra("clutch.route", "/stores?q=$store&amount=$amount")
                        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
                )
                hide()
            }
        }
        val lp = WindowManager.LayoutParams(
            WindowManager.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.TYPE_ACCESSIBILITY_OVERLAY,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE,
            PixelFormat.TRANSLUCENT,
        ).apply { gravity = Gravity.TOP or Gravity.END; x = 24; y = 160 }
        (getSystemService(WINDOW_SERVICE) as WindowManager).addView(v, lp)
        bubble = v
        shownFor = key
        shownOver = pkg
        main.postDelayed(watch, WATCH_MS)
    }

    /** Leaving the shop or locking the phone sends no event here: look every second. */
    private val watch = object : Runnable {
        override fun run() {
            if (bubble == null) return
            val locked = getSystemService(KeyguardManager::class.java).isKeyguardLocked
            if (locked || rootInActiveWindow?.packageName?.toString() != shownOver) hide()
            else main.postDelayed(this, WATCH_MS)
        }
    }

    private val screenOff = object : BroadcastReceiver() {
        override fun onReceive(c: Context, i: Intent) = hide()
    }

    override fun onServiceConnected() {
        super.onServiceConnected()
        registerReceiver(screenOff, IntentFilter(Intent.ACTION_SCREEN_OFF))
        listening = true
    }

    private fun hide() {
        main.removeCallbacks(watch)
        bubble?.let { (getSystemService(WINDOW_SERVICE) as WindowManager).removeView(it) }
        bubble = null
        shownFor = null
    }

    override fun onInterrupt() = hide()

    override fun onDestroy() {
        hide()
        if (listening) unregisterReceiver(screenOff)
        super.onDestroy()
    }

    companion object {
        const val PREFS = "clutch_checkout"
        private const val WATCH_MS = 1000L
        val STORES = mapOf(
            "in.amazon.mShop.android.shopping" to "Amazon",
            "com.flipkart.android" to "Flipkart",
            "in.swiggy.android" to "Swiggy",
            "com.application.zomato" to "Zomato",
            "com.myntra.android" to "Myntra",
        )
        private val PAY_CUES = listOf("payment", "pay now", "place order", "proceed to pay", "select a payment")
        private val TOTAL_CUES = listOf("order total", "total amount", "amount payable", "to pay", "total payable", "grand total", "bill total")
    }
}
