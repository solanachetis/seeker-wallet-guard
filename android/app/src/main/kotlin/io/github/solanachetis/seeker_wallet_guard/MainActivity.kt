package io.github.solanachetis.seeker_wallet_guard

import android.content.Intent
import android.os.Bundle
import core.SolanaRpc
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine

/** Seeker Connect launches the wallet from an androidx ComponentActivity: FlutterFragmentActivity is one. */
class MainActivity : FlutterFragmentActivity() {
    private val sharedText = SharedText()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (savedInstanceState == null) keepSharedText(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        keepSharedText(intent)
    }

    private fun keepSharedText(intent: Intent?) {
        if (intent?.action == Intent.ACTION_SEND && intent.type == "text/plain") {
            sharedText.set(intent.getStringExtra(Intent.EXTRA_TEXT))
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        GuardHostApi.setUp(flutterEngine.dartExecutor.binaryMessenger, GuardBridge({ SolanaRpc(it) }, BuildConfig.DEBUG, sharedText))
    }
}
