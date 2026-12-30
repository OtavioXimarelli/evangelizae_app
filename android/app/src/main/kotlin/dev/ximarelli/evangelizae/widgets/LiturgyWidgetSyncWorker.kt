package dev.ximarelli.evangelizae.widgets

import android.content.Context
import androidx.work.Worker
import androidx.work.WorkerParameters

/**
 * Periodic and on-demand WorkManager worker that fetches fresh daily liturgy
 * and updates all home-screen widgets without opening the Flutter app.
 */
class LiturgyWidgetSyncWorker(
    context: Context,
    params: WorkerParameters,
) : Worker(context, params) {
    override fun doWork(): Result {
        return when (LiturgyWidgetUpdater.syncNow(applicationContext)) {
            LiturgyWidgetUpdater.SyncOutcome.TRANSIENT_FAILURE ->
                if (runAttemptCount < 3) Result.retry() else Result.failure()
            else -> Result.success()
        }
    }
}
