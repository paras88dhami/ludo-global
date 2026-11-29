package com.local.ludo_global

import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.local.ludo_global/privacy"
        ).setMethodCallHandler { call, result ->
            if (call.method == "openPrivacyPolicy") {
                try {
                    val url = Uri.parse("https://paras88dhami.github.io/ludo-privacy/")
                    val intent = Intent(Intent.ACTION_VIEW, url)
                    startActivity(intent)
                    result.success(null)
                } catch (error: Exception) {
                    result.error(
                        "BROWSER_UNAVAILABLE",
                        "Could not open the Privacy Policy.",
                        null
                    )
                }
            } else if (call.method == "openFeedback") {
                val formUrl = call.argument<String>("formUrl").orEmpty()
                val formUri = Uri.parse(formUrl)
                val isGoogleForm = formUri.scheme == "https" &&
                    (formUri.host == "forms.gle" ||
                        (formUri.host == "docs.google.com" &&
                            formUri.path.orEmpty().startsWith("/forms/")))

                if (isGoogleForm) {
                    try {
                        startActivity(Intent(Intent.ACTION_VIEW, formUri))
                        result.success(null)
                        return@setMethodCallHandler
                    } catch (_: Exception) {
                        // Fall back to email if a browser is unavailable.
                    }
                }

                try {
                    val emailUri = Uri.parse(
                        "mailto:parasparepsd@gmail.com?subject=Ludo%20Global%20Feedback"
                    )
                    startActivity(Intent(Intent.ACTION_SENDTO, emailUri))
                    result.success(null)
                } catch (error: Exception) {
                    result.error(
                        "FEEDBACK_UNAVAILABLE",
                        "Could not open the feedback form or email app.",
                        null
                    )
                }
            } else {
                result.notImplemented()
            }
        }
    }
}
