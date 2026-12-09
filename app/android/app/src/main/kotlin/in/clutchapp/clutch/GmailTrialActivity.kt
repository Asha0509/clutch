package `in`.clutchapp.clutch

import android.os.Bundle
import android.util.Base64
import android.view.WindowManager
import android.widget.ScrollView
import android.widget.TextView
import androidx.activity.ComponentActivity
import androidx.activity.result.IntentSenderRequest
import androidx.activity.result.contract.ActivityResultContracts
import com.google.android.gms.auth.api.identity.AuthorizationRequest
import com.google.android.gms.auth.api.identity.Identity
import com.google.android.gms.common.api.Scope
import org.json.JSONObject
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder

/**
 * Gmail trial (docs/gmail-plan.md step 1), opened from the launcher shortcut.
 * Asks Google for read-only Gmail access, finds Kotak's emails and shows only
 * counts and yes/no answers: no amounts, subjects or text. Nothing is saved
 * except the day permission was first given; the access pass stays in memory.
 */
class GmailTrialActivity : ComponentActivity() {
    private lateinit var out: TextView
    private val lines = mutableListOf<String>()
    private val prefs by lazy { getSharedPreferences("clutch_gmail_trial", MODE_PRIVATE) }
    private val client by lazy { Identity.getAuthorizationClient(this) }

    private val consent = registerForActivityResult(ActivityResultContracts.StartIntentSenderForResult()) { r ->
        try {
            val token = client.getAuthorizationResultFromIntent(r.data).accessToken
            if (token == null) say("No permission given.") else read(token, asked = true)
        } catch (e: Exception) {
            say("No permission given (${e.javaClass.simpleName}).")
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Test builds only: an old shortcut can outlive an update to a release build.
        if (!packageManager.getPackageInfo(packageName, 0).versionName.orEmpty().contains("-test")) {
            finish()
            return
        }
        window.setFlags(WindowManager.LayoutParams.FLAG_SECURE, WindowManager.LayoutParams.FLAG_SECURE)
        out = TextView(this).apply { setPadding(48, 96, 48, 48); textSize = 16f }
        setContentView(ScrollView(this).apply { addView(out) })
        say("Gmail trial\n\nAsking Google…")
        val request = AuthorizationRequest.builder()
            .setRequestedScopes(listOf(Scope("https://www.googleapis.com/auth/gmail.readonly")))
            .build()
        client.authorize(request)
            .addOnSuccessListener { r ->
                val pending = r.pendingIntent
                if (r.hasResolution() && pending != null) {
                    consent.launch(IntentSenderRequest.Builder(pending.intentSender).build())
                } else {
                    r.accessToken?.let { read(it, asked = false) } ?: say("Google gave no access pass.")
                }
            }
            .addOnFailureListener { say("Google refused: ${it.message}") }
    }

    private fun say(line: String) = runOnUiThread {
        lines += line
        out.text = lines.joinToString("\n")
    }

    private fun read(token: String, asked: Boolean) {
        val now = System.currentTimeMillis()
        val first = prefs.getLong("first", 0L).takeIf { it > 0 } ?: now.also { prefs.edit().putLong("first", it).apply() }
        say(if (asked) "Permission: Google asked you now." else "Permission: already given, no Google screen.")
        say("Days since you first gave permission: ${(now - first) / 86_400_000}")
        Thread {
            try {
                // Kotak may send from kotak.com or the new kotak.bank.in.
                val q = URLEncoder.encode("from:(kotak.com OR kotak.bank.in) newer_than:90d", "UTF-8")
                val list = get(token, "messages?maxResults=50&q=$q")
                val ids = list.optJSONArray("messages")?.let { a -> (0 until a.length()).map { a.getJSONObject(it).getString("id") } }
                    ?: emptyList()
                say("Kotak emails in the last 90 days: ${ids.size}${if (ids.size == 50) "+" else ""}\n")
                ids.take(5).forEachIndexed { i, id -> say(check(i + 1, get(token, "messages/$id?format=full"))) }
                say("\nDone. Nothing was saved. Tell Claude what you see here.")
            } catch (e: Exception) {
                say("Reading Gmail failed: ${e.message}")
            }
        }.start()
    }

    private fun get(token: String, path: String): JSONObject {
        val c = URL("https://gmail.googleapis.com/gmail/v1/users/me/$path").openConnection() as HttpURLConnection
        c.setRequestProperty("Authorization", "Bearer $token")
        c.connectTimeout = 20_000
        c.readTimeout = 20_000
        val code = c.responseCode
        if (code != 200) throw IllegalStateException("Gmail answered $code")
        return JSONObject(c.inputStream.bufferedReader().use { it.readText() })
    }

    /** One email → yes/no lines. Only Gmail's own (topmost) sender check counts. */
    private fun check(n: Int, m: JSONObject): String {
        val payload = m.getJSONObject("payload")
        val headers = payload.optJSONArray("headers")
        val h = (0 until (headers?.length() ?: 0)).map { headers!!.getJSONObject(it) }
        val from = h.firstOrNull { it.optString("name").equals("From", true) }?.optString("value") ?: "?"
        val address = Regex("[^<\\s]+@[^>\\s]+").find(from)?.value ?: from
        val auth = h.firstOrNull {
            it.optString("name").equals("Authentication-Results", true) && it.optString("value").trimStart().startsWith("mx.google.com")
        }?.optString("value") ?: ""
        val dmarc = Regex("dmarc=(\\w+)[^;]*header\\.from=([\\w.-]+)").find(auth)
        val passed = dmarc != null && dmarc.groupValues[1] == "pass" &&
            (dmarc.groupValues[2] == "kotak.com" || dmarc.groupValues[2].endsWith(".kotak.com") || dmarc.groupValues[2] == "kotak.bank.in")
        val text = body(payload).replace(Regex("<[^>]+>"), " ").replace("&nbsp;", " ")
        val amount = Regex("(?i)(rs\\.?|inr|₹)\\s*[0-9][0-9,]*(\\.[0-9]{1,2})?").containsMatchIn(text)
        val kind = when {
            Regex("(?i)debited|spent|paid|sent").containsMatchIn(text) -> "payment out"
            Regex("(?i)credited|received").containsMatchIn(text) -> "money in"
            else -> "other"
        }
        val date = java.text.SimpleDateFormat("d MMM", java.util.Locale.ENGLISH).format(java.util.Date(m.optString("internalDate").toLongOrNull() ?: 0))
        return "Email $n · $date · $address\n  sender check passed: ${if (passed) "yes" else "NO"} · amount found: ${if (amount) "yes" else "no"} · $kind"
    }

    private fun body(part: JSONObject): String {
        val data = part.optJSONObject("body")?.optString("data").orEmpty()
        val own = if (data.isNotEmpty() && part.optString("mimeType").startsWith("text/"))
            String(Base64.decode(data, Base64.URL_SAFE), Charsets.UTF_8) else ""
        val parts = part.optJSONArray("parts") ?: return own
        return own + (0 until parts.length()).joinToString(" ") { body(parts.getJSONObject(it)) }
    }
}
