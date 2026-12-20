package com.yumcore.pill_reminder

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Listens for reboot, package update, clock/timezone jumps, and exact-alarm
 * permission changes so Flutter reconciles the rolling notification window
 * immediately when active or on next resume/launch.
 */
class RescheduleBroadcastReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val action = intent?.action ?: return
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit()
            .putBoolean(KEY_PENDING_RECONCILE, true)
            .putString(KEY_LAST_SYSTEM_EVENT, action)
            .putLong(KEY_LAST_EVENT_TS, System.currentTimeMillis())
            .apply()
    }

    companion object {
        const val PREFS_NAME = "hydrodose_native_reliability"
        const val KEY_PENDING_RECONCILE = "pending_reconcile"
        const val KEY_LAST_SYSTEM_EVENT = "last_system_event"
        const val KEY_LAST_EVENT_TS = "last_event_ts"
    }
}
