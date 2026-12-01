package com.GalleryYou.pixel_gallery

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import com.GalleryYou.Pixel.core.Native
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.galleryyou.pixel_gallery/media_trash"
    private val mediaRequestCode = 7314
    private var pendingMediaResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.galleryyou.pixel_gallery/rust")
            .setMethodCallHandler { call, result ->
                if (!Native.available) {
                    result.error("RUST_UNAVAILABLE", "El núcleo Rust no está cargado en esta ABI.", null)
                    return@setMethodCallHandler
                }
                try {
                    when (call.method) {
                        "version" -> result.success(Native.version())
                        "formatDuration" -> result.success(Native.formatDuration(call.argument<Number>("ms")!!.toLong()))
                        "formatSize" -> result.success(Native.formatSize(call.argument<Number>("bytes")!!.toLong()))
                        "thumbSize" -> result.success(Native.thumbSize(call.argument<Number>("columns")!!.toInt()))
                        "dayKey" -> result.success(Native.dayKey(call.argument<Number>("millis")!!.toLong(), call.argument<Number>("offsetMs")!!.toInt()))
                        "sortByDateDesc" -> result.success(Native.sortByDateDesc(call.argument<List<Number>>("dates")!!.map { it.toLong() }.toLongArray()).toList())
                        "groupByDay" -> result.success(Native.groupByDay(call.argument<List<Number>>("dates")!!.map { it.toLong() }.toLongArray(), call.argument<List<Number>>("offsets")!!.map { it.toInt() }.toIntArray()).toList())
                        "albumsLayout" -> result.success(Native.albumsLayout(call.argument<List<Number>>("buckets")!!.map { it.toLong() }.toLongArray(), call.argument<List<Number>>("dates")!!.map { it.toLong() }.toLongArray()).toList())
                        else -> result.notImplemented()
                    }
                } catch (error: Exception) {
                    result.error("RUST_CALL_FAILED", error.message ?: "Falló la llamada a Rust", null)
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
                    result.error("UNSUPPORTED", "La papelera multimedia requiere Android 11 o superior.", null)
                    return@setMethodCallHandler
                }
                try {
                    when (call.method) {
                        "listTrash" -> result.success(readTrash())
                        "restore" -> requestTrashChange(
                            listOf(Uri.parse(call.argument<String>("uri") ?: throw IllegalArgumentException("URI ausente"))),
                            false,
                            result
                        )
                        "deleteForever" -> requestPermanentDelete(
                            listOf(Uri.parse(call.argument<String>("uri") ?: throw IllegalArgumentException("URI ausente"))),
                            result
                        )
                        "emptyTrash" -> requestPermanentDelete(
                            readTrash().map { Uri.parse(it["uri"] as String) },
                            result
                        )
                        else -> result.notImplemented()
                    }
                } catch (security: SecurityException) {
                    result.error("PERMISSION", "Android no autorizó esta operación. Concede acceso a fotos y vídeos e inténtalo de nuevo.", security.message)
                } catch (error: Exception) {
                    result.error("MEDIA_STORE", error.message ?: "Error de MediaStore", null)
                }
            }
    }

    private fun readTrash(): List<Map<String, Any>> {
        val output = mutableListOf<Map<String, Any>>()
        val collections = listOf(
            MediaStore.Images.Media.EXTERNAL_CONTENT_URI to false,
            MediaStore.Video.Media.EXTERNAL_CONTENT_URI to true
        )
        val projection = arrayOf(
            MediaStore.MediaColumns._ID,
            MediaStore.MediaColumns.DISPLAY_NAME,
            MediaStore.MediaColumns.DATE_MODIFIED,
            MediaStore.MediaColumns.DATE_EXPIRES
        )
        for ((collection, isVideo) in collections) {
            contentResolver.query(
                collection,
                projection,
                "${MediaStore.MediaColumns.IS_TRASHED}=1",
                null,
                "${MediaStore.MediaColumns.DATE_MODIFIED} DESC"
            )?.use { cursor ->
                val idColumn = cursor.getColumnIndexOrThrow(MediaStore.MediaColumns._ID)
                val nameColumn = cursor.getColumnIndexOrThrow(MediaStore.MediaColumns.DISPLAY_NAME)
                val dateColumn = cursor.getColumnIndexOrThrow(MediaStore.MediaColumns.DATE_MODIFIED)
                val expiresColumn = cursor.getColumnIndex(MediaStore.MediaColumns.DATE_EXPIRES)
                while (cursor.moveToNext()) {
                    val id = cursor.getLong(idColumn)
                    val uri = android.content.ContentUris.withAppendedId(collection, id)
                    val modified = cursor.getLong(dateColumn) * 1000L
                    val expires = if (expiresColumn >= 0 && !cursor.isNull(expiresColumn))
                        cursor.getLong(expiresColumn) * 1000L else modified + 30L * 86400000L
                    output.add(mapOf(
                        "id" to id.toString(),
                        "uri" to uri.toString(),
                        "name" to (cursor.getString(nameColumn) ?: "Archivo"),
                        "dateMillis" to modified,
                        "expiresMillis" to expires,
                        "isVideo" to isVideo
                    ))
                }
            }
        }
        return output.sortedByDescending { it["dateMillis"] as Long }
    }

    private fun requestTrashChange(uris: List<Uri>, trashed: Boolean, result: MethodChannel.Result) {
        if (uris.isEmpty()) {
            result.success(true)
            return
        }
        val request = MediaStore.createTrashRequest(contentResolver, uris, trashed)
        launchMediaRequest(request.intentSender, result)
    }

    private fun requestPermanentDelete(uris: List<Uri>, result: MethodChannel.Result) {
        if (uris.isEmpty()) {
            result.success(true)
            return
        }
        val request = MediaStore.createDeleteRequest(contentResolver, uris)
        launchMediaRequest(request.intentSender, result)
    }

    private fun launchMediaRequest(sender: android.content.IntentSender, result: MethodChannel.Result) {
        if (pendingMediaResult != null) {
            result.error("REQUEST_IN_PROGRESS", "Ya hay una operación de archivos pendiente.", null)
            return
        }
        pendingMediaResult = result
        try {
            startIntentSenderForResult(sender, mediaRequestCode, null, 0, 0, 0)
        } catch (error: Exception) {
            pendingMediaResult = null
            result.error("MEDIA_REQUEST", error.message ?: "No se pudo solicitar autorización a Android.", null)
        }
    }

    @Deprecated("Retained for MediaStore user-consent result")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == mediaRequestCode) {
            pendingMediaResult?.success(resultCode == Activity.RESULT_OK)
            pendingMediaResult = null
        }
    }
}
