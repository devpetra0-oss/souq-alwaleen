package com.activeitzone.activeecommercecmsdemoapp

import android.app.Application
import com.google.firebase.FirebaseApp

class App : Application() {
    override fun onCreate() {
        super.onCreate()
        // Initialize Firebase here so Flogger backend is ready before Firebase logs arrive.
        // FirebaseInitProvider (which runs before onCreate via ContentProvider) is removed
        // in AndroidManifest.xml to prevent double-init and early Flogger overflow.
        FirebaseApp.initializeApp(this)
    }
}
