package vn.edu.qnu.petcare.petcare_mobile

import android.app.Activity
import android.content.Intent
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream

class MainActivity : FlutterActivity() {
    private val maxBytes = 5 * 1024 * 1024
    private val pickDocument = 7021
    private val exportDocument = 7022
    private var pending: MethodChannel.Result? = null
    private var pendingExport: ByteArray? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "petcare/pet_documents")
            .setMethodCallHandler { call, result ->
                if (pending != null) {
                    result.error("PET_DOCUMENT_IO", null, null)
                    return@setMethodCallHandler
                }
                val intent: Intent
                val request: Int
                when (call.method) {
                    "pick" -> {
                        request = pickDocument
                        intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = "*/*"
                            putExtra(Intent.EXTRA_MIME_TYPES, arrayOf("application/pdf", "image/jpeg", "image/png", "image/webp"))
                        }
                    }
                    "save" -> {
                        val bytes = call.argument<ByteArray>("bytes")
                        val name = call.argument<String>("name")
                        val mime = call.argument<String>("mime")
                        if (bytes == null || bytes.isEmpty() || bytes.size > maxBytes || name.isNullOrBlank() ||
                            mime !in listOf("application/pdf", "image/webp")) {
                            result.error("PET_DOCUMENT_IO", null, null)
                            return@setMethodCallHandler
                        }
                        pendingExport = bytes
                        request = exportDocument
                        intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                            addCategory(Intent.CATEGORY_OPENABLE)
                            type = mime
                            putExtra(Intent.EXTRA_TITLE, name)
                        }
                    }
                    else -> {
                        result.notImplemented()
                        return@setMethodCallHandler
                    }
                }
                pending = result
                try {
                    startActivityForResult(intent, request)
                } catch (_: Exception) {
                    pending = null
                    pendingExport = null
                    result.error("PET_DOCUMENT_IO", null, null)
                }
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != pickDocument && requestCode != exportDocument) return
        val reply = pending ?: return
        val export = pendingExport
        val uri = data?.data
        pendingExport = null
        if (resultCode != Activity.RESULT_OK || uri == null) {
            pending = null
            reply.success(null)
            return
        }

        Thread {
            try {
                val response: Any = if (requestCode == exportDocument) {
                    val bytes = requireNotNull(export)
                    checkNotNull(contentResolver.openOutputStream(uri, "wt")).use { it.write(bytes) }
                    true
                } else {
                    val name = contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
                        ?.use { if (it.moveToFirst()) it.getString(0) else null }
                        ?: throw IllegalStateException("Missing document name")
                    val bytes = checkNotNull(contentResolver.openInputStream(uri)).use { stream ->
                        val target = ByteArrayOutputStream()
                        val buffer = ByteArray(16384)
                        while (true) {
                            val count = stream.read(buffer)
                            if (count < 0) break
                            if (target.size() + count > maxBytes) throw IllegalArgumentException("Document exceeds limit")
                            target.write(buffer, 0, count)
                        }
                        if (target.size() == 0) throw IllegalArgumentException("Empty document")
                        target.toByteArray()
                    }
                    mapOf("name" to name, "bytes" to bytes)
                }
                runOnUiThread { pending = null; reply.success(response) }
            } catch (_: IllegalArgumentException) {
                runOnUiThread { pending = null; reply.error("INVALID_PET_DOCUMENT_SIZE", null, null) }
            } catch (_: Exception) {
                runOnUiThread { pending = null; reply.error("PET_DOCUMENT_IO", null, null) }
            }
        }.start()
    }
}
