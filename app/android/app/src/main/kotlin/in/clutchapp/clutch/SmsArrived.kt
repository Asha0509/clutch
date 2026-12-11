package `in`.clutchapp.clutch

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.provider.Telephony
import androidx.work.Data
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.WorkManager
import dev.fluttercommunity.workmanager.BackgroundWorker
import java.util.concurrent.TimeUnit

/**
 * A bank SMS arrived while Clutch is closed or in the background: start the
 * Dart "sms-arrived" job (background.dart), which reads the inbox like the
 * app does. The message itself is not read or kept here. While the app is on
 * screen MainActivity's own receiver handles it, so the two never sync at once.
 */
class SmsArrived : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (MainActivity.visible) return
        val fromBank = Telephony.Sms.Intents.getMessagesFromIntent(intent)
            .any { (it.originatingAddress ?: "").any { c -> c.isLetter() } }
        if (!fromBank) return
        val job = OneTimeWorkRequestBuilder<BackgroundWorker>()
            .setInputData(Data.Builder().putString(BackgroundWorker.DART_TASK_KEY, "sms-arrived").build())
            .setInitialDelay(20, TimeUnit.SECONDS) // a burst of SMS → one read
            .build()
        WorkManager.getInstance(context).enqueueUniqueWork("sms-arrived", ExistingWorkPolicy.KEEP, job)
    }
}
