//! Pixel Gallery — núcleo en Rust.
//! La UI (Jetpack Compose / Material You) llama aquí vía JNI: clase com.GalleryYou.Pixel.core.Native.

pub mod editor;
pub mod jni;
pub mod media;
pub mod update;

use jni::*;
use std::panic::{catch_unwind, AssertUnwindSafe};

/// Ningún pánico cruza la frontera JNI: si algo falla se devuelve un valor neutro.
fn guard<T>(fallback: T, f: impl FnOnce() -> T) -> T {
    catch_unwind(AssertUnwindSafe(f)).unwrap_or(fallback)
}

const NULL: jobject = std::ptr::null_mut();

#[no_mangle]
pub extern "system" fn Java_com_GalleryYou_Pixel_core_Native_version(env: &mut JNIEnv, _: jclass) -> jstring {
    guard(NULL, || unsafe { env.new_string(env!("CARGO_PKG_VERSION")) })
}

#[no_mangle]
pub extern "system" fn Java_com_GalleryYou_Pixel_core_Native_isNewer(
    env: &mut JNIEnv,
    _: jclass,
    remote: jstring,
    local: jstring,
) -> jboolean {
    guard(0, || unsafe {
        let (r, l) = (env.get_string(remote), env.get_string(local));
        update::is_newer(&r, &l) as jboolean
    })
}

#[no_mangle]
pub extern "system" fn Java_com_GalleryYou_Pixel_core_Native_parseRelease(
    env: &mut JNIEnv,
    _: jclass,
    json: jstring,
) -> jobjectArray {
    guard(NULL, || unsafe {
        let s = env.get_string(json);
        match update::parse_release(&s) {
            Some(r) => {
                let size = r.size.to_string();
                env.new_string_array(&[&r.version, &r.notes, &r.apk_url, &size])
            }
            None => NULL,
        }
    })
}

#[no_mangle]
pub extern "system" fn Java_com_GalleryYou_Pixel_core_Native_formatDuration(env: &mut JNIEnv, _: jclass, ms: jlong) -> jstring {
    guard(NULL, || unsafe { env.new_string(&media::format_duration(ms)) })
}

#[no_mangle]
pub extern "system" fn Java_com_GalleryYou_Pixel_core_Native_formatSize(env: &mut JNIEnv, _: jclass, bytes: jlong) -> jstring {
    guard(NULL, || unsafe { env.new_string(&media::format_size(bytes)) })
}

#[no_mangle]
pub extern "system" fn Java_com_GalleryYou_Pixel_core_Native_thumbSize(_: &mut JNIEnv, _: jclass, columns: jint) -> jint {
    media::thumb_size(columns)
}

#[no_mangle]
pub extern "system" fn Java_com_GalleryYou_Pixel_core_Native_dayKey(_: &mut JNIEnv, _: jclass, ms: jlong, offset: jint) -> jint {
    guard(0, || media::day_key(ms, offset as i64))
}

#[no_mangle]
pub extern "system" fn Java_com_GalleryYou_Pixel_core_Native_sortByDateDesc(env: &mut JNIEnv, _: jclass, dates: jlongArray) -> jintArray {
    guard(NULL, || unsafe {
        let d = env.get_longs(dates);
        env.new_ints(&media::sort_desc(&d))
    })
}

#[no_mangle]
pub extern "system" fn Java_com_GalleryYou_Pixel_core_Native_albumsLayout(
    env: &mut JNIEnv,
    _: jclass,
    buckets: jlongArray,
    dates: jlongArray,
) -> jintArray {
    guard(NULL, || unsafe {
        let (b, d) = (env.get_longs(buckets), env.get_longs(dates));
        env.new_ints(&media::albums_layout(&b, &d))
    })
}

#[no_mangle]
pub extern "system" fn Java_com_GalleryYou_Pixel_core_Native_groupByDay(
    env: &mut JNIEnv,
    _: jclass,
    dates: jlongArray,
    offsets: jintArray,
) -> jintArray {
    guard(NULL, || unsafe {
        let (d, o) = (env.get_longs(dates), env.get_ints(offsets));
        env.new_ints(&media::group_by_day(&d, &o))
    })
}

#[no_mangle]
pub extern "system" fn Java_com_GalleryYou_Pixel_core_Native_editColorMatrix(
    env: &mut JNIEnv,
    _: jclass,
    brightness: jint,
    contrast: jint,
    saturation: jint,
    warmth: jint,
    filter: jint,
) -> jfloatArray {
    guard(NULL, || unsafe { env.new_floats(&editor::edit_colors(brightness, contrast, saturation, warmth, filter)) })
}

#[no_mangle]
pub extern "system" fn Java_com_GalleryYou_Pixel_core_Native_aspectRect(
    env: &mut JNIEnv,
    _: jclass,
    key: jint,
    w: jint,
    h: jint,
) -> jfloatArray {
    guard(NULL, || unsafe { env.new_floats(&editor::aspect_rect(editor::aspect_value(key, w, h), w, h)) })
}

#[no_mangle]
pub extern "system" fn Java_com_GalleryYou_Pixel_core_Native_opsSize(
    env: &mut JNIEnv,
    _: jclass,
    w: jint,
    h: jint,
    ops: jintArray,
) -> jintArray {
    guard(NULL, || unsafe {
        let o = env.get_ints(ops);
        let (a, b) = editor::ops_size(w, h, &o);
        env.new_ints(&[a, b])
    })
}

/// Render del editor por franjas: giro/espejo + recorte + matriz de color, multihilo, sin copiar la foto.
#[no_mangle]
pub extern "system" fn Java_com_GalleryYou_Pixel_core_Native_renderRows(
    env: &mut JNIEnv,
    _: jclass,
    src: jintArray,
    sw: jint,
    sh: jint,
    ops: jintArray,
    crop_left: jint,
    crop_top: jint,
    out_w: jint,
    row_start: jint,
    rows: jint,
    colors: jfloatArray,
    out: jintArray,
) -> jboolean {
    guard(0, || unsafe {
        let ops_v = env.get_ints(ops);
        let cm: Option<editor::Cm> = if colors.is_null() {
            None
        } else {
            let c = env.get_floats(colors);
            (c.len() == 20).then(|| {
                let mut a = [0f32; 20];
                a.copy_from_slice(&c);
                a
            })
        };
        let (src_len, out_len) = (env.array_len(src), env.array_len(out));
        if src_len < (sw.max(0) as usize) * (sh.max(0) as usize) || out_len < (out_w.max(0) as usize) * (rows.max(0) as usize) {
            return 0;
        }
        let sp = env.critical(src) as *const u32;
        if sp.is_null() {
            return 0;
        }
        let op = env.critical(out) as *mut u32;
        if op.is_null() {
            env.release_critical(src, sp as *mut _, JNI_ABORT);
            return 0;
        }
        let s = std::slice::from_raw_parts(sp, src_len);
        let o = std::slice::from_raw_parts_mut(op, out_len);
        let ok = catch_unwind(AssertUnwindSafe(|| {
            editor::render_rows(s, sw, sh, &ops_v, crop_left, crop_top, out_w, row_start, rows, cm.as_ref(), o)
        }))
        .is_ok();
        env.release_critical(out, op as *mut _, 0);
        env.release_critical(src, sp as *mut _, JNI_ABORT);
        ok as jboolean
    })
}
