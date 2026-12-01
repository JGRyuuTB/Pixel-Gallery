package com.GalleryYou.pixel_gallery

import android.content.ContentUris
import android.content.ContentValues
import android.os.Build
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import com.GalleryYou.Pixel.core.Native
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.galleryyou.pixel_gallery/media_trash"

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
                        "restore" -> result.success(updateTrash(call.argument<String>("uri"), false))
                        "deleteForever" -> result.success(deleteTrash(call.argument<String>("uri")))
                        "emptyTrash" -> {
                            readTrash().forEach { row ->
                                deleteTrash(row["uri"] as String)
                            }
                            result.success(null)
                        }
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
        val resolver = contentResolver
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
            resolver.query(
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
                    val uri = ContentUris.withAppendedId(collection, id)
                    val modified = cursor.getLong(dateColumn) * 1000L
                    val expires = if (expiresColumn >= 0 && !cursor.isNull(expiresColumn))
                        cursor.getLong(expiresColumn) * 1000L else modified + 30L * 86400000L
                    output.add(
                        mapOf(
                            "id" to id.toString(),
                            "uri" to uri.toString(),
                            "name" to (cursor.getString(nameColumn) ?: "Archivo"),
                            "dateMillis" to modified,
                            "expiresMillis" to expires,
                            "isVideo" to isVideo
                        )
                    )
                }
            }
        }
        return output.sortedByDescending { it["dateMillis"] as Long }
    }

    private fun updateTrash(rawUri: String?, trashed: Boolean): Boolean {
        val uri = android.net.Uri.parse(rawUri ?: throw IllegalArgumentException("URI ausente"))
        val values = ContentValues().apply {
            put(MediaStore.MediaColumns.IS_TRASHED, if (trashed) 1 else 0)
        }
        return contentResolver.update(uri, values, null, null) > 0
    }

    private fun deleteTrash(rawUri: String?): Boolean {
        val uri = android.net.Uri.parse(rawUri ?: throw IllegalArgumentException("URI ausente"))
        return contentResolver.delete(uri, null, null) > 0
    }
}
