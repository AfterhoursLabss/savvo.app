package com.oxvishall.savvo

import android.app.Application
import android.content.SharedPreferences

/**
 * Watches the figures Dart saves for the home screen widget and paints it
 * again when they change. Here, not in [MainActivity], because payments are
 * also saved by the background task while no screen is open.
 */
class SavvoApplication : Application() {
    // Held here: SharedPreferences forgets a listener nothing else keeps.
    private val onChange = SharedPreferences.OnSharedPreferenceChangeListener { _, key ->
        if (key == WidgetSnapshot.KEY) QuickAddWidget.refresh(this)
    }

    override fun onCreate() {
        super.onCreate()
        getSharedPreferences(WidgetSnapshot.PREFS, MODE_PRIVATE)
            .registerOnSharedPreferenceChangeListener(onChange)
    }
}
