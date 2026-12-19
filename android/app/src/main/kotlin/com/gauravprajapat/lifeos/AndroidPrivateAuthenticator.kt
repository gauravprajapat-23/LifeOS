package com.gauravprajapat.lifeos

import android.Manifest
import android.app.Activity
import android.app.Application
import android.content.pm.PackageManager
import android.hardware.biometrics.BiometricManager.Authenticators.BIOMETRIC_STRONG
import android.hardware.biometrics.BiometricManager.Authenticators.DEVICE_CREDENTIAL
import android.hardware.biometrics.BiometricPrompt
import android.os.Build
import android.os.Bundle
import android.os.CancellationSignal
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Source-only framework authenticator. Do not attach it until the reviewed
 * feature composition root and USE_BIOMETRIC permission are enabled.
 * Neither a device-lock setting nor presence of a stored key is proof of auth.
 */
internal class AndroidPrivateAuthenticator(
    private val activity: Activity,
    messenger: BinaryMessenger,
) : Application.ActivityLifecycleCallbacks, AutoCloseable {
    private val channel = MethodChannel(messenger, "lifeos.security/private_auth.v1")
    private val handler = Handler(Looper.getMainLooper())
    private var current: Attempt? = null
    private var closed = false

    init {
        check(Looper.myLooper() == Looper.getMainLooper())
        activity.application.registerActivityLifecycleCallbacks(this)
        channel.setMethodCallHandler(::onMethod)
    }

    private fun onMethod(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "authenticate") {
            result.notImplemented()
            return
        }
        val scope = (call.arguments as? Map<*, *>)?.get("scope")
        val title = when (scope) {
            "records" -> "Unlock LifeOS records"
            "vault" -> "Unlock LifeOS vault"
            else -> {
                result.success("unavailable")
                return
            }
        }
        if (closed || current != null ||
            Build.VERSION.SDK_INT < Build.VERSION_CODES.R ||
            activity.isFinishing || activity.isDestroyed ||
            !activity.hasWindowFocus() ||
            activity.checkSelfPermission(Manifest.permission.USE_BIOMETRIC) !=
                PackageManager.PERMISSION_GRANTED
        ) {
            result.success("unavailable")
            return
        }
        authenticateApi30(title, result)
    }

    @android.annotation.TargetApi(Build.VERSION_CODES.R)
    private fun authenticateApi30(title: String, result: MethodChannel.Result) {
        val attempt = Attempt(result)
        current = attempt
        attempt.timeout = Runnable { finish(attempt, "cancelled", cancelPrompt = true) }
        handler.postDelayed(attempt.timeout, 60_000L)
        try {
            val prompt = BiometricPrompt.Builder(activity)
                .setTitle(title)
                .setAllowedAuthenticators(BIOMETRIC_STRONG or DEVICE_CREDENTIAL)
                .setConfirmationRequired(true)
                .build()
            prompt.authenticate(
                attempt.cancelSignal,
                activity.mainExecutor,
                object : BiometricPrompt.AuthenticationCallback() {
                    override fun onAuthenticationSucceeded(
                        result: BiometricPrompt.AuthenticationResult,
                    ) {
                        val recognized = result.authenticationType ==
                            BiometricPrompt.AUTHENTICATION_RESULT_TYPE_BIOMETRIC ||
                            result.authenticationType ==
                            BiometricPrompt.AUTHENTICATION_RESULT_TYPE_DEVICE_CREDENTIAL
                        val usable = recognized && !activity.isFinishing && !activity.isDestroyed
                        finish(attempt, if (usable) "authenticated" else "unavailable")
                    }

                    override fun onAuthenticationError(code: Int, error: CharSequence) {
                        val outcome = when (code) {
                            BiometricPrompt.BIOMETRIC_ERROR_CANCELED,
                            BiometricPrompt.BIOMETRIC_ERROR_USER_CANCELED,
                            BiometricPrompt.BIOMETRIC_ERROR_NEGATIVE_BUTTON -> "cancelled"
                            BiometricPrompt.BIOMETRIC_ERROR_LOCKOUT,
                            BiometricPrompt.BIOMETRIC_ERROR_LOCKOUT_PERMANENT -> "denied"
                            else -> "unavailable"
                        }
                        finish(attempt, outcome)
                    }

                    // A nonterminal biometric mismatch does not resolve the
                    // attempt; Android still owns retries and lockout.
                },
            )
        } catch (_: RuntimeException) {
            finish(attempt, "unavailable", cancelPrompt = true)
        }
    }

    private fun finish(attempt: Attempt, outcome: String, cancelPrompt: Boolean = false) {
        if (current !== attempt) return
        current = null
        handler.removeCallbacks(attempt.timeout)
        if (cancelPrompt) {
            try {
                attempt.cancelSignal.cancel()
            } catch (_: RuntimeException) {
                // The local attempt is already revoked, even if OS cancellation fails.
            }
        }
        attempt.result.success(outcome)
    }

    override fun close() {
        check(Looper.myLooper() == Looper.getMainLooper())
        if (closed) return
        closed = true
        channel.setMethodCallHandler(null)
        activity.application.unregisterActivityLifecycleCallbacks(this)
        current?.let { finish(it, "cancelled", cancelPrompt = true) }
    }

    override fun onActivityStopped(activity: Activity) {
        if (activity === this.activity) {
            current?.let { finish(it, "cancelled", cancelPrompt = true) }
        }
    }

    override fun onActivityDestroyed(activity: Activity) {
        if (activity === this.activity) close()
    }

    override fun onActivityCreated(activity: Activity, saved: Bundle?) = Unit
    override fun onActivityStarted(activity: Activity) = Unit
    override fun onActivityResumed(activity: Activity) = Unit
    override fun onActivityPaused(activity: Activity) = Unit
    override fun onActivitySaveInstanceState(activity: Activity, state: Bundle) = Unit

    private class Attempt(val result: MethodChannel.Result) {
        val cancelSignal = CancellationSignal()
        lateinit var timeout: Runnable
    }
}
