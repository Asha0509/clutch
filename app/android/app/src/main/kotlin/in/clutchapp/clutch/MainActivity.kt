package `in`.clutchapp.clutch

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.provider.Telephony
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/** `clutch/sms`: read-only access to the bank SMS in the inbox. Clutch never sends SMS. */
class MainActivity : FlutterFragmentActivity() {
    private var pending: MethodChannel.Result? = null
    private val prefs by lazy { getSharedPreferences("clutch_sms", MODE_PRIVATE) }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "clutch/sms")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "status" -> result.success(status())
                    "request" -> request(result)
                    "inbox" -> {
                        val since = (call.argument<Number>("since") ?: 0).toLong()
                        Thread { // off the UI thread: 180 days can be thousands of rows
                            val rows = try { inbox(since) } catch (e: SecurityException) { emptyList() }
                            runOnUiThread { result.success(rows) }
                        }.start()
                    }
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

    private fun granted() =
        checkSelfPermission(Manifest.permission.READ_SMS) == PackageManager.PERMISSION_GRANTED

    private fun status(): String = when {
        granted() -> "granted"
        prefs.getBoolean("restricted", false) -> "restricted"
        prefs.getBoolean("asked", false) -> "denied"
        else -> "notAsked"
    }

    private fun request(result: MethodChannel.Result) {
        if (granted()) return result.success("granted")
        if (pending != null) return result.error("busy", "A request is already open", null)
        pending = result
        prefs.edit().putBoolean("first", !prefs.getBoolean("asked", false)).putBoolean("asked", true).apply()
        requestPermissions(arrayOf(Manifest.permission.READ_SMS), 42)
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
        pending?.success(if (ok) "granted" else status())
        pending = null
    }

    /** Messages from letter sender IDs (banks use DLT headers like VM-HDFCBK), oldest first. */
    private fun inbox(since: Long): List<Map<String, Any>> {
        val out = ArrayList<Map<String, Any>>()
        contentResolver.query(
            Telephony.Sms.Inbox.CONTENT_URI,
            arrayOf(Telephony.Sms.ADDRESS, Telephony.Sms.BODY, Telephony.Sms.DATE),
            "${Telephony.Sms.DATE} >= ?",
            arrayOf(since.toString()),
            "${Telephony.Sms.DATE} ASC",
        )?.use { c ->
            while (c.moveToNext()) {
                val sender = c.getString(0) ?: continue
                if (sender.none { it.isLetter() }) continue // people, not banks
                out.add(mapOf("sender" to sender, "body" to (c.getString(1) ?: ""), "at" to c.getLong(2)))
            }
        }
        return out
    }
}
