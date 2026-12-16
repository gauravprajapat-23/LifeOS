package com.gauravprajapat.lifeos

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.StandardMethodCodec

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        val security = AndroidRecordCrypto(applicationContext)
        val background = messenger.makeBackgroundTaskQueue()
        MethodChannel(
            messenger,
            "lifeos.security/records.v1",
            StandardMethodCodec.INSTANCE,
            background,
        ).setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "state" -> result.success(security.state())
                    "initializeFreshStore" -> {
                        security.initializeFreshStore()
                        result.success(null)
                    }
                    "seal", "open" -> {
                        val namespace = call.argument<String>("namespace")
                            ?: throw CryptoFailure("invalid_input")
                        val id = call.argument<String>("recordId")
                            ?: throw CryptoFailure("invalid_input")
                        val field = call.argument<String>("field")
                            ?: throw CryptoFailure("invalid_input")
                        val bytes = call.argument<ByteArray>("bytes")
                            ?: throw CryptoFailure("invalid_input")
                        try {
                            val transformed = if (call.method == "seal") {
                                security.seal(namespace, id, field, bytes)
                            } else {
                                security.open(namespace, id, field, bytes)
                            }
                            result.success(transformed)
                            // StandardMethodCodec encodes the reply synchronously before return,
                            // but the Flutter stack may still retain copies; zeroing is best effort.
                            transformed.fill(0)
                        } finally {
                            bytes.fill(0)
                        }
                    }
                    else -> result.notImplemented()
                }
            } catch (failure: CryptoFailure) {
                result.error(failure.code, null, null)
            } catch (_: ClassCastException) {
                result.error("invalid_input", null, null)
            } catch (_: Exception) {
                result.error("security_unavailable", null, null)
            }
        }
    }
}
