package `in`.clutchapp.clutch

import android.Manifest
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.provider.Settings
import android.provider.Telephony
import android.view.WindowManager
import com.google.android.gms.auth.api.identity.AuthorizationRequest
import com.google.android.gms.auth.api.identity.Identity
import com.google.android.gms.common.api.Scope
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/** `clutch/sms`: read-only access to the bank SMS in the inbox. Clutch never sends SMS. */
class MainActivity : FlutterFragmentActivity() {
    private var pending: MethodChannel.Result? = null
    private var channel: MethodChannel? = null

    /** While the app process is alive: a bank SMS arrived → Dart re-reads the inbox. */
    private val arrived = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            val fromBank = Telephony.Sms.Intents.getMessagesFromIntent(intent)
                .any { (it.originatingAddress ?: "").any { c -> c.isLetter() } }
            // Off screen, SmsArrived's background job reads it instead (never both at once).
            if (fromBank && visible) channel?.invokeMethod("arrived", null)
        }
    }
    private var listening = false
    private val prefs by lazy { getSharedPreferences("clutch_sms", MODE_PRIVATE) }

    // `clutch/app`: how the app was opened (Quick Settings tile, Share), the
    // PDF picker and the app version.
    private var app: MethodChannel? = null
    private var launch: Map<String, String>? = null
    private var picking: MethodChannel.Result? = null
    private var pickingAs = "statement.pdf"

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        clearFiles() // a statement whose password was never typed, a scanned photo
        launch = launchOf(intent)
        // SPEC §8: no screenshots or recents thumbnails; every screen shows money.
        // Allowed by default during team testing (screenshots, screen sharing);
        // Settings → Privacy turns the block on.
        applySecure()
        // The Gmail trial's launcher shortcut (0.2.0 test builds) is gone.
        if (Build.VERSION.SDK_INT >= 25) {
            getSystemService(android.content.pm.ShortcutManager::class.java)?.dynamicShortcuts = emptyList()
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        app = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "clutch/app").also {
            it.setMethodCallHandler { call, result ->
                when (call.method) {
                    "takeLaunch" -> { result.success(launch); launch = null }
                    "version" -> result.success(packageManager.getPackageInfo(packageName, 0).versionName)
                    "uptime" -> result.success(SystemClock.elapsedRealtime())
                    "gmailToken" -> gmailToken(call.argument<Boolean>("interactive") == true, result)
                    "screenshotsAllowed" -> result.success(screen.getBoolean("allowed", true))
                    "setScreenshotsAllowed" -> {
                        screen.edit().putBoolean("allowed", call.argument<Boolean>("allowed") == true).commit()
                        applySecure()
                        result.success(null)
                    }
                    "pickPdf" -> {
                        if (picking != null) return@setMethodCallHandler result.error("busy", null, null)
                        picking = result
                        pickingAs = "statement.pdf"
                        startActivityForResult(
                            Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("application/pdf"),
                            43,
                        )
                    }
                    "pickPdfs" -> {
                        if (picking != null) return@setMethodCallHandler result.error("busy", null, null)
                        picking = result
                        startActivityForResult(
                            Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE)
                                .setType("application/pdf").putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true),
                            44,
                        )
                    }
                    "pickImage" -> {
                        if (picking != null) return@setMethodCallHandler result.error("busy", null, null)
                        picking = result
                        pickingAs = "scan.jpg"
                        startActivityForResult(
                            Intent(Intent.ACTION_OPEN_DOCUMENT).addCategory(Intent.CATEGORY_OPENABLE).setType("image/*"),
                            43,
                        )
                    }
                    "pdfText" -> {
                        val path = call.argument<String>("path")!!
                        val password = call.argument<String>("password") ?: ""
                        Thread {
                            val out = pdfText(path, password)
                            runOnUiThread {
                                when {
                                    out == "\u0000password" -> result.error("password", null, null)
                                    // The error's class only: the debug report says why, never what.
                                    out.startsWith("\u0000") -> result.error("unreadable", out.substring(1), null)
                                    else -> result.success(out)
                                }
                            }
                        }.start()
                    }
                    "clearFiles" -> {
                        clearFiles()
                        val cp = getSharedPreferences(CheckoutHelperService.PREFS, MODE_PRIVATE)
                        val e = cp.edit()
                        cp.all.keys.filter { it.startsWith("hint:") }.forEach { e.remove(it) }
                        e.apply()
                        getSharedPreferences("clutch_gmail_trial", MODE_PRIVATE).edit().clear().apply()
                        screen.edit().clear().commit()
                        applySecure()
                        result.success(null)
                    }
                    "deletePdf" -> { File(call.argument<String>("path")!!).delete(); result.success(null) }
                    "checkout" -> {
                        val cp = getSharedPreferences(CheckoutHelperService.PREFS, MODE_PRIVATE)
                        val on = Settings.Secure.getString(contentResolver, Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES)
                            ?.contains("$packageName/") == true
                        result.success(mapOf(
                            "available" to helperDeclared(),
                            "serviceOn" to on,
                            "apps" to CheckoutHelperService.STORES.map { (pkg, label) ->
                                mapOf("pkg" to pkg, "label" to label, "enabled" to cp.getBoolean("app:$pkg", true))
                            },
                        ))
                    }
                    "setCheckoutApp" -> {
                        getSharedPreferences(CheckoutHelperService.PREFS, MODE_PRIVATE).edit()
                            .putBoolean("app:${call.argument<String>("pkg")}", call.argument<Boolean>("enabled") == true).apply()
                        result.success(null)
                    }
                    "checkoutHints" -> {
                        val e = getSharedPreferences(CheckoutHelperService.PREFS, MODE_PRIVATE).edit()
                        (call.arguments as Map<*, *>).forEach { (store, hint) -> e.putString("hint:$store", hint as String) }
                        e.apply()
                        result.success(null)
                    }
                    "openAccessibility" -> {
                        startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        }
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "clutch/sms")
        listen()
        channel!!.setMethodCallHandler { call, result ->
                when (call.method) {
                    "status" -> result.success(status())
                    "request" -> request(result)
                    "openSettings" -> {
                        startActivity(
                            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, Uri.parse("package:$packageName"))
                        )
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    override fun onResume() {
        super.onResume()
        visible = true
    }

    override fun onPause() {
        visible = false
        super.onPause()
    }

    companion object {
        /** On screen: its own receiver reads new SMS, so [SmsArrived] stays quiet. */
        @Volatile var visible = false
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        launchOf(intent)?.let { app?.invokeMethod("launch", it) }
    }

    @Deprecated("Activity result API needs a ComponentActivity rewrite; this is enough here")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == 44) {
            val clip = data?.clipData
            val uris = if (resultCode != RESULT_OK) emptyList()
                else if (clip != null) (0 until minOf(clip.itemCount, 24)).map { clip.getItemAt(it).uri }
                else listOfNotNull(data?.data)
            val reply = picking
            picking = null
            Thread {
                val paths = uris.mapIndexedNotNull { i, u -> copyToCache(u, "statement-$i.pdf") }
                runOnUiThread { reply?.success(paths) }
            }.start()
            return
        }
        if (requestCode == 45) {
            val reply = gmailWaiting
            gmailWaiting = null
            val token = try {
                Identity.getAuthorizationClient(this).getAuthorizationResultFromIntent(data).accessToken
            } catch (e: Exception) {
                null // said no, or Google refused (not a test user)
            }
            reply?.success(token)
            return
        }
        if (requestCode != 43) return
        val uri = data?.data
        picking?.success(if (resultCode == RESULT_OK && uri != null) copyToCache(uri, pickingAs) else null)
        picking = null
    }

    private var gmailWaiting: MethodChannel.Result? = null

    private val screen by lazy { getSharedPreferences("clutch_screen", MODE_PRIVATE) }

    private fun applySecure() {
        if (screen.getBoolean("allowed", true)) {
            window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
        } else {
            window.setFlags(WindowManager.LayoutParams.FLAG_SECURE, WindowManager.LayoutParams.FLAG_SECURE)
        }
    }

    /**
     * Google's pass for reading Gmail (docs/gmail-plan.md). Android's own
     * authorization: no password and no server; the pass goes to Dart, in
     * memory only. Not [interactive]: null instead of showing Google's screen.
     */
    private fun gmailToken(interactive: Boolean, result: MethodChannel.Result) {
        val request = AuthorizationRequest.builder()
            .setRequestedScopes(listOf(Scope("https://www.googleapis.com/auth/gmail.readonly")))
            .build()
        Identity.getAuthorizationClient(this).authorize(request)
            .addOnSuccessListener { r ->
                val pending = r.pendingIntent
                when {
                    !r.hasResolution() -> result.success(r.accessToken)
                    !interactive || pending == null || gmailWaiting != null -> result.success(null)
                    else -> {
                        gmailWaiting = result
                        @Suppress("DEPRECATION")
                        startIntentSenderForResult(pending.intentSender, 45, null, 0, 0, 0)
                    }
                }
            }
            .addOnFailureListener { result.success(null) }
    }

    /** Tile → {route}; shared text → {text}; shared PDF → {pdf: cached path}. */
    private fun launchOf(intent: Intent?): Map<String, String>? {
        intent ?: return null
        intent.getStringExtra("clutch.route")?.let { return mapOf("route" to it) }
        if (intent.action != Intent.ACTION_SEND) return null
        if (intent.type == "application/pdf") {
            @Suppress("DEPRECATION")
            val uri = intent.getParcelableExtra<Uri>(Intent.EXTRA_STREAM) ?: return null
            // Its own file: a later share must not replace one still waiting for its card (audit run-2).
            return copyToCache(uri, "statement-shared-${System.nanoTime()}.pdf")?.let { mapOf("pdf" to it) }
        }
        val text = listOfNotNull(
            intent.getStringExtra(Intent.EXTRA_SUBJECT),
            intent.getStringExtra(Intent.EXTRA_TEXT),
        ).joinToString(" ")
        return if (text.isBlank()) null else mapOf("text" to text)
    }

    /** Text of a (possibly password-protected) PDF; "\u0000password" when the password is wrong. */
    private fun pdfText(path: String, password: String): String = try {
        com.tom_roush.pdfbox.android.PDFBoxResourceLoader.init(applicationContext)
        com.tom_roush.pdfbox.pdmodel.PDDocument.load(File(path), password).use { doc ->
            com.tom_roush.pdfbox.text.PDFTextStripper().apply { sortByPosition = true }.getText(doc)
        }
    } catch (e: com.tom_roush.pdfbox.pdmodel.encryption.InvalidPasswordException) {
        "\u0000password"
    } catch (e: Throwable) {
        "\u0000" + e.javaClass.simpleName // also a PDF built to run out of memory or stack
    }

    /**
     * Statements stay in the app's private cache, never on shared storage.
     * Any app can share to Clutch: only content links, and at most 30 MB.
     */
    private fun copyToCache(uri: Uri, name: String = "statement.pdf"): String? {
        if (uri.scheme != "content") return null
        val out = File(cacheDir, name)
        return try {
            contentResolver.openInputStream(uri)!!.use { input ->
                out.outputStream().use { o ->
                    val buf = ByteArray(64 * 1024)
                    var total = 0L
                    while (true) {
                        val n = input.read(buf)
                        if (n < 0) break
                        total += n
                        require(total <= 30L * 1024 * 1024)
                        o.write(buf, 0, n)
                    }
                }
            }
            out.path
        } catch (e: Exception) {
            out.delete()
            null
        }
    }

    private fun clearFiles() {
        cacheDir.listFiles()
            ?.filter { it.name == "scan.jpg" || (it.name.startsWith("statement") && it.name.endsWith(".pdf")) }
            ?.forEach { it.delete() }
    }

    private fun granted() =
        checkSelfPermission(Manifest.permission.READ_SMS) == PackageManager.PERMISSION_GRANTED

    private fun listen() {
        if (listening ||
            checkSelfPermission(Manifest.permission.RECEIVE_SMS) != PackageManager.PERMISSION_GRANTED
        ) return
        // Protected broadcast: only the system can send SMS_RECEIVED.
        val filter = IntentFilter(Telephony.Sms.Intents.SMS_RECEIVED_ACTION)
        if (Build.VERSION.SDK_INT >= 33) {
            registerReceiver(arrived, filter, Context.RECEIVER_EXPORTED) // sent by the system
        } else {
            registerReceiver(arrived, filter)
        }
        listening = true
    }

    override fun onDestroy() {
        if (listening) unregisterReceiver(arrived)
        listening = false
        super.onDestroy()
    }

    /** False in the "lite" and "play" builds, whose manifests drop the checkout helper. */
    private fun helperDeclared(): Boolean = try {
        packageManager.getServiceInfo(android.content.ComponentName(this, CheckoutHelperService::class.java), 0)
        true
    } catch (e: PackageManager.NameNotFoundException) {
        false
    }

    /** False in the "lite" build, whose manifest drops READ_SMS (Play Protect sideload block). */
    private fun smsDeclared(): Boolean = try {
        @Suppress("DEPRECATION")
        packageManager.getPackageInfo(packageName, PackageManager.GET_PERMISSIONS)
            .requestedPermissions?.contains(Manifest.permission.READ_SMS) == true
    } catch (e: PackageManager.NameNotFoundException) {
        false
    }

    private fun status(): String = when {
        !smsDeclared() -> "denied"
        granted() -> "granted"
        prefs.getBoolean("restricted", false) -> "restricted"
        prefs.getBoolean("asked", false) -> "denied"
        else -> "notAsked"
    }

    private fun request(result: MethodChannel.Result) {
        if (!smsDeclared()) return result.success("denied") // lite build: nothing to ask for
        if (granted()) return result.success("granted")
        if (pending != null) return result.error("busy", "A request is already open", null)
        pending = result
        prefs.edit().putBoolean("first", !prefs.getBoolean("asked", false)).putBoolean("asked", true).apply()
        requestPermissions(arrayOf(Manifest.permission.READ_SMS, Manifest.permission.RECEIVE_SMS), 42)
    }

    override fun onRequestPermissionsResult(code: Int, permissions: Array<out String>, results: IntArray) {
        super.onRequestPermissionsResult(code, permissions, results)
        if (code != 42) return
        val ok = results.isNotEmpty() && results[0] == PackageManager.PERMISSION_GRANTED
        // Sideloaded apps on Android 13+ get "restricted setting": the dialog never
        // shows, so the very first request comes back denied with no rationale.
        val restricted = !ok && Build.VERSION.SDK_INT >= 33 &&
            prefs.getBoolean("first", false) &&
            !shouldShowRequestPermissionRationale(Manifest.permission.READ_SMS)
        prefs.edit().putBoolean("restricted", restricted && !ok).apply()
        if (ok) listen()
        pending?.success(if (ok) "granted" else status())
        pending = null
    }

}
