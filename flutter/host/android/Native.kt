package com.GalleryYou.Pixel.core

object Native {
    val available: Boolean = try {
        System.loadLibrary("pixelcore")
        true
    } catch (_: Throwable) {
        false
    }

    @JvmStatic external fun version(): String
    @JvmStatic external fun formatDuration(ms: Long): String
    @JvmStatic external fun formatSize(bytes: Long): String
    @JvmStatic external fun thumbSize(columns: Int): Int
    @JvmStatic external fun dayKey(millis: Long, offsetMs: Int): Int
    @JvmStatic external fun sortByDateDesc(dates: LongArray): IntArray
    @JvmStatic external fun albumsLayout(buckets: LongArray, dates: LongArray): IntArray
    @JvmStatic external fun groupByDay(dates: LongArray, offsets: IntArray): IntArray
}
