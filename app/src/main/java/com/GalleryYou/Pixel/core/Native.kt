package com.GalleryYou.Pixel.core

import android.graphics.Bitmap
import android.util.Log

/**
 * Puente al núcleo en Rust (rust/ → libpixelcore.so).
 * Si la librería no carga (ABI rara), [ok] es false y la app usa el camino Kotlin de respaldo.
 */
object Native {
    val ok: Boolean = try {
        System.loadLibrary("pixelcore")
        true
    } catch (t: Throwable) {
        Log.w("PixelCore", "Rust core no disponible, usando respaldo Kotlin", t)
        false
    }

    @JvmStatic external fun version(): String
    @JvmStatic external fun isNewer(remote: String, local: String): Boolean
    /** [versión, notas, urlApk ("" si no hay), tamaño] o null si el JSON no es válido */
    @JvmStatic external fun parseRelease(json: String): Array<String>?
    @JvmStatic external fun formatDuration(ms: Long): String
    @JvmStatic external fun formatSize(bytes: Long): String
    @JvmStatic external fun thumbSize(columns: Int): Int
    @JvmStatic external fun dayKey(millis: Long, offsetMs: Int): Int
    @JvmStatic external fun sortByDateDesc(dates: LongArray): IntArray
    /** [nÁlbumes, (n, índices...)...] */
    @JvmStatic external fun albumsLayout(buckets: LongArray, dates: LongArray): IntArray
    /** Índices donde empieza cada día */
    @JvmStatic external fun groupByDay(dates: LongArray, offsets: IntArray): IntArray
    @JvmStatic external fun editColorMatrix(brightness: Int, contrast: Int, saturation: Int, warmth: Int, filter: Int): FloatArray
    @JvmStatic external fun aspectRect(key: Int, w: Int, h: Int): FloatArray
    @JvmStatic external fun opsSize(w: Int, h: Int, ops: IntArray): IntArray
    @JvmStatic external fun renderRows(
        src: IntArray, sw: Int, sh: Int, ops: IntArray,
        cropLeft: Int, cropTop: Int, outW: Int, rowStart: Int, rows: Int,
        colors: FloatArray?, out: IntArray,
    ): Boolean

    /**
     * Giro/espejo + recorte + color sobre un Bitmap, hecho en Rust por franjas
     * (memoria pico: la foto original + una franja). Devuelve null si algo falla.
     */
    fun render(src: Bitmap, ops: IntArray, left: Int, top: Int, outW: Int, outH: Int, colors: FloatArray?): Bitmap? {
        if (!ok || outW <= 0 || outH <= 0) return null
        return try {
            val sw = src.width
            val sh = src.height
            val pixels = IntArray(sw * sh)
            src.getPixels(pixels, 0, sw, 0, 0, sw, sh)
            val out = Bitmap.createBitmap(outW, outH, Bitmap.Config.ARGB_8888)
            val band = maxOf(1, minOf(outH, (4 shl 20) / maxOf(1, outW)))
            val strip = IntArray(outW * band)
            var y = 0
            while (y < outH) {
                val rows = minOf(band, outH - y)
                if (!renderRows(pixels, sw, sh, ops, left, top, outW, y, rows, colors, strip)) return null
                out.setPixels(strip, 0, outW, 0, y, outW, rows)
                y += rows
            }
            out
        } catch (t: Throwable) {
            Log.w("PixelCore", "render falló", t)
            null
        }
    }
}
