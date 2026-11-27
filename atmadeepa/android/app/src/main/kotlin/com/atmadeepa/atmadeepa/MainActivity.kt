package com.atmadeepa.atmadeepa

import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            // Flutter's first frame uses the same centered bitmap. Remove the
            // native cover in place, without a separate system icon animation.
            splashScreen.setOnExitAnimationListener { view -> view.remove() }
        }
    }
}
