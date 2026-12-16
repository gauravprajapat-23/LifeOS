package com.gauravprajapat.lifeos

import android.content.Context
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.AtomicFile
import java.io.File
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import java.nio.charset.StandardCharsets
import java.security.KeyStore
import java.security.SecureRandom
import javax.crypto.AEADBadTagException
import javax.crypto.Cipher
import javax.crypto.KeyGenerator
import javax.crypto.SecretKey
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.spec.SecretKeySpec

internal class CryptoFailure(val code: String) : Exception(code)

/**
 * Device-bound record encryption. This service is not vault authentication,
 * biometric/PIN access control, streaming file encryption or portable backup.
 * Initialization is deliberately explicit; key loss never triggers recreation.
 */
internal class AndroidRecordCrypto(context: Context) {
    private val directory = File(context.noBackupFilesDir, "lifeos-key-material-v1")
    private val marker = File(directory, "initialization-marker")
    private val wrapped = File(directory, "wrapped-record-key")

    fun state(): String = try {
        locked {
            val store = keyStore()
            val current = classify(store)
            if (current == "ready") {
                val dataKey = loadDataKey(store)
                dataKey.fill(0)
            }
            current
        }
    } catch (_: Exception) {
        "unavailable"
    }

    /**
     * Caller must independently establish a fresh logical store (no surviving
     * encrypted data). Any existing key artifact, including interrupted
     * initialization, refuses fresh initialization rather than resetting.
     */
    fun initializeFreshStore() = locked {
        val store = keyStore()
        if (classify(store) != "uninitialized") {
            throw CryptoFailure("already_initialized")
        }
        // Write the tombstone first: process death at ANY subsequent point
        // leaves an unavailable generation, not an invitation to make new keys.
        writeAtomic(marker, MARKER)
        val wrappingKey = KeyGenerator.getInstance(
            KeyProperties.KEY_ALGORITHM_AES, "AndroidKeyStore",
        ).apply {
            init(
                KeyGenParameterSpec.Builder(
                    WRAP_ALIAS,
                    KeyProperties.PURPOSE_ENCRYPT or KeyProperties.PURPOSE_DECRYPT,
                )
                    .setKeySize(256)
                    .setBlockModes(KeyProperties.BLOCK_MODE_GCM)
                    .setEncryptionPaddings(KeyProperties.ENCRYPTION_PADDING_NONE)
                    .setRandomizedEncryptionRequired(true)
                    .build(),
            )
        }.generateKey()
        val keyBytes = ByteArray(KEY_BYTES).also { SecureRandom().nextBytes(it) }
        try {
            val cipher = Cipher.getInstance(TRANSFORMATION)
            cipher.init(Cipher.ENCRYPT_MODE, wrappingKey)
            cipher.updateAAD(WRAP_AAD)
            val encrypted = cipher.doFinal(keyBytes)
            val nonce = cipher.iv
            if (nonce.size != NONCE_BYTES || encrypted.size != KEY_BYTES + TAG_BYTES) {
                throw CryptoFailure("security_unavailable")
            }
            writeAtomic(wrapped, WRAP_HEADER + nonce + encrypted)
            // Verify authenticated accessibility before reporting success.
            val persisted = loadDataKey(keyStore())
            try {
                if (!java.security.MessageDigest.isEqual(keyBytes, persisted)) {
                    throw CryptoFailure("security_unavailable")
                }
            } finally {
                persisted.fill(0)
            }
        } finally {
            keyBytes.fill(0)
        }
    }

    fun seal(namespace: String, id: String, field: String, plaintext: ByteArray): ByteArray {
        if (plaintext.size > MAX_PLAINTEXT_BYTES) {
            throw CryptoFailure("invalid_input")
        }
        val aad = recordAad(namespace, id, field)
        return withRecordKey { key ->
            val cipher = Cipher.getInstance(TRANSFORMATION)
            // JCA is responsible for obtaining a fresh random GCM IV.
            cipher.init(Cipher.ENCRYPT_MODE, key, SecureRandom())
            cipher.updateAAD(aad)
            val encrypted = cipher.doFinal(plaintext)
            val nonce = cipher.iv
            if (nonce.size != NONCE_BYTES || encrypted.size != plaintext.size + TAG_BYTES) {
                throw CryptoFailure("security_unavailable")
            }
            RECORD_HEADER + nonce + encrypted
        }
    }

    fun open(namespace: String, id: String, field: String, envelope: ByteArray): ByteArray {
        if (envelope.size !in OVERHEAD_BYTES..MAX_ENVELOPE_BYTES) {
            throw CryptoFailure("invalid_input")
        }
        if (!envelope.copyOfRange(0, RECORD_HEADER.size).contentEquals(RECORD_HEADER)) {
            throw CryptoFailure("unsupported_format")
        }
        val aad = recordAad(namespace, id, field)
        return withRecordKey { key ->
            val cipher = Cipher.getInstance(TRANSFORMATION)
            val nonce = envelope.copyOfRange(
                RECORD_HEADER.size, RECORD_HEADER.size + NONCE_BYTES,
            )
            cipher.init(Cipher.DECRYPT_MODE, key, GCMParameterSpec(TAG_BYTES * 8, nonce))
            cipher.updateAAD(aad)
            try {
                // Return nothing unless doFinal has authenticated the whole record.
                cipher.doFinal(envelope, RECORD_HEADER.size + NONCE_BYTES,
                    envelope.size - RECORD_HEADER.size - NONCE_BYTES)
            } catch (_: AEADBadTagException) {
                throw CryptoFailure("authentication_failed")
            }
        }
    }

    private fun recordAad(namespace: String, id: String, field: String): ByteArray {
        validateIdentifier(namespace, 64)
        validateIdentifier(id, 128)
        validateIdentifier(field, 64)
        val parts = listOf(namespace, id, field).map { it.toByteArray(StandardCharsets.US_ASCII) }
        // Length prefixes avoid ambiguous concatenation. The complete format
        // header (including key generation) is authenticated as well.
        val aad = ByteBuffer.allocate(RECORD_AAD_PREFIX.size + RECORD_HEADER.size +
            parts.sumOf { 4 + it.size })
        aad.put(RECORD_AAD_PREFIX)
        aad.put(RECORD_HEADER)
        parts.forEach { bytes ->
            aad.putInt(bytes.size)
            aad.put(bytes)
        }
        return aad.array()
    }

    private fun validateIdentifier(value: String, maximum: Int) {
        if (value.length !in 1..maximum || !IDENTIFIER.matches(value)) {
            throw CryptoFailure("invalid_input")
        }
    }

    private fun <T> withRecordKey(operation: (SecretKey) -> T): T = locked {
        val store = keyStore()
        when (classify(store)) {
            "uninitialized" -> throw CryptoFailure("not_initialized")
            "ready" -> Unit
            else -> throw CryptoFailure("security_unavailable")
        }
        val bytes = loadDataKey(store)
        try {
            operation(SecretKeySpec(bytes, "AES"))
        } finally {
            bytes.fill(0)
        }
    }

    private fun keyStore(): KeyStore =
        KeyStore.getInstance("AndroidKeyStore").apply { load(null) }

    private fun classify(store: KeyStore): String {
        val hasMarker = hasAtomicArtifact(marker)
        val hasWrapped = hasAtomicArtifact(wrapped)
        val hasAlias = store.containsAlias(WRAP_ALIAS)
        if (!hasMarker && !hasWrapped && !hasAlias) return "uninitialized"
        if (!hasMarker || !hasWrapped || !hasAlias) return "unavailable"
        return if (readExact(marker, MARKER.size).contentEquals(MARKER)) {
            "ready"
        } else {
            "unavailable"
        }
    }

    private fun loadDataKey(store: KeyStore): ByteArray {
        val wrappingKey = store.getKey(WRAP_ALIAS, null) as? SecretKey
            ?: throw CryptoFailure("security_unavailable")
        val bytes = readExact(wrapped, WRAP_HEADER.size + NONCE_BYTES + KEY_BYTES + TAG_BYTES)
        if (!bytes.copyOfRange(0, WRAP_HEADER.size).contentEquals(WRAP_HEADER)) {
            throw CryptoFailure("security_unavailable")
        }
        val nonce = bytes.copyOfRange(WRAP_HEADER.size, WRAP_HEADER.size + NONCE_BYTES)
        val cipher = Cipher.getInstance(TRANSFORMATION)
        cipher.init(Cipher.DECRYPT_MODE, wrappingKey, GCMParameterSpec(TAG_BYTES * 8, nonce))
        cipher.updateAAD(WRAP_AAD)
        val plain = cipher.doFinal(bytes, WRAP_HEADER.size + NONCE_BYTES, KEY_BYTES + TAG_BYTES)
        if (plain.size != KEY_BYTES) {
            plain.fill(0)
            throw CryptoFailure("security_unavailable")
        }
        return plain
    }

    private fun hasAtomicArtifact(file: File): Boolean =
        file.exists() || File(file.path + ".bak").exists() || File(file.path + ".new").exists()

    private fun readExact(file: File, size: Int): ByteArray {
        // Bounded even when an unexpected local file is malformed or large.
        return AtomicFile(file).openRead().use { stream ->
            val output = ByteArray(size)
            var offset = 0
            while (offset < size) {
                val count = stream.read(output, offset, size - offset)
                if (count <= 0) throw CryptoFailure("security_unavailable")
                offset += count
            }
            if (stream.read() != -1) throw CryptoFailure("security_unavailable")
            output
        }
    }

    private fun writeAtomic(file: File, bytes: ByteArray) {
        val atomic = AtomicFile(file)
        val output = atomic.startWrite()
        try {
            output.write(bytes)
            // AtomicFile syncs before replacing the committed file.
            atomic.finishWrite(output)
        } catch (error: Exception) {
            atomic.failWrite(output)
            throw error
        }
        if (!readExact(file, bytes.size).contentEquals(bytes)) {
            throw CryptoFailure("security_unavailable")
        }
    }

    private fun <T> locked(operation: () -> T): T = synchronized(PROCESS_LOCK) {
        if ((!directory.exists() && !directory.mkdirs()) || !directory.isDirectory) {
            throw CryptoFailure("security_unavailable")
        }
        // Coordinate concurrent native activities/processes as well as calls
        // arriving through the Flutter background task queue.
        RandomAccessFile(File(directory, "key-lifecycle.lock"), "rw").use { lockFile ->
            lockFile.channel.lock().use { operation() }
        }
    }

    companion object {
        private val PROCESS_LOCK = Any()
        private const val WRAP_ALIAS = "com.gauravprajapat.lifeos.record-wrap.v1"
        private const val TRANSFORMATION = "AES/GCM/NoPadding"
        private const val KEY_BYTES = 32
        private const val NONCE_BYTES = 12
        private const val TAG_BYTES = 16
        private const val MAX_PLAINTEXT_BYTES = 1024 * 1024
        private val IDENTIFIER = Regex("[A-Za-z0-9_.:-]+")
        private val MARKER = "LifeOS record encryption generation 1".toByteArray(StandardCharsets.US_ASCII)
        private val WRAP_HEADER = byteArrayOf(0x4c, 0x4f, 0x57, 0x4b, 1)
        private val WRAP_AAD = "LifeOS:record-key:wrap:1".toByteArray(StandardCharsets.US_ASCII) + WRAP_HEADER
        private val RECORD_AAD_PREFIX =
            "LifeOS:record:AAD:".toByteArray(StandardCharsets.US_ASCII)
        private val RECORD_HEADER = byteArrayOf(0x4c, 0x4f, 0x53, 0x45, 1, 0, 0, 0, 1)
        private val OVERHEAD_BYTES = RECORD_HEADER.size + NONCE_BYTES + TAG_BYTES
        private val MAX_ENVELOPE_BYTES = MAX_PLAINTEXT_BYTES + OVERHEAD_BYTES
    }
}
