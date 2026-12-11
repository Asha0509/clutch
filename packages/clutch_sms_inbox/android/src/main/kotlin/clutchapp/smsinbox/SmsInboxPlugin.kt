package clutchapp.smsinbox

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.os.Handler
import android.os.Looper
import android.provider.Telephony
import com.google.android.gms.auth.api.identity.AuthorizationRequest
import com.google.android.gms.auth.api.identity.Identity
import com.google.android.gms.common.api.Scope
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodChannel

/**
 * clutch/sms_inbox: "granted" → bool; "inbox" {since: epoch ms} → [{sender, body, at}];
 * "gmailToken" → Google's pass for gmail.readonly if already allowed, else null (never asks).
 * Works in any engine, so WorkManager's background jobs can read SMS and Gmail.
 */
class SmsInboxPlugin : FlutterPlugin {
    private var channel: MethodChannel? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, "clutch/sms_inbox").also {
            it.setMethodCallHandler { call, result ->
                if (call.method == "granted") {
                    return@setMethodCallHandler result.success(
                        context.checkSelfPermission(Manifest.permission.READ_SMS) == PackageManager.PERMISSION_GRANTED,
                    )
                }
                if (call.method == "gmailToken") {
                    val request = AuthorizationRequest.builder()
                        .setRequestedScopes(listOf(Scope("https://www.googleapis.com/auth/gmail.readonly")))
                        .build()
                    Identity.getAuthorizationClient(context).authorize(request)
                        .addOnSuccessListener { r -> result.success(if (r.hasResolution()) null else r.accessToken) }
                        .addOnFailureListener { result.success(null) }
                    return@setMethodCallHandler
                }
                if (call.method != "inbox") return@setMethodCallHandler result.notImplemented()
                val since = (call.argument<Number>("since") ?: 0).toLong()
                val main = Handler(Looper.getMainLooper())
                Thread { // off the UI thread: 180 days can be thousands of rows
                    val rows = try { inbox(context, since) } catch (e: SecurityException) { emptyList() }
                    main.post { result.success(rows) }
                }.start()
            }
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
    }

    private fun inbox(context: Context, since: Long): List<Map<String, Any>> {
        if (context.checkSelfPermission(Manifest.permission.READ_SMS) != PackageManager.PERMISSION_GRANTED) {
            return emptyList()
        }
        val out = ArrayList<Map<String, Any>>()
        context.contentResolver.query(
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
