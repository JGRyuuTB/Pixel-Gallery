//! JNI mínimo hecho a mano (sin crates): solo las funciones de la tabla JNINativeInterface que usamos.
#![allow(non_camel_case_types, clippy::missing_safety_doc)]

use std::ffi::c_void;

pub type jint = i32;
pub type jlong = i64;
pub type jfloat = f32;
pub type jboolean = u8;
pub type jsize = jint;
pub type jobject = *mut c_void;
pub type jclass = jobject;
pub type jstring = jobject;
pub type jarray = jobject;
pub type jintArray = jarray;
pub type jlongArray = jarray;
pub type jfloatArray = jarray;
pub type jobjectArray = jarray;

#[repr(transparent)]
pub struct JNIEnv(*const *const c_void);

// Índices de jni.h (JNINativeInterface)
const FIND_CLASS: usize = 6;
const EXCEPTION_CHECK: usize = 228;
const EXCEPTION_CLEAR: usize = 17;
const DELETE_LOCAL_REF: usize = 23;
const NEW_STRING: usize = 163;
const GET_STRING_LENGTH: usize = 164;
const GET_ARRAY_LENGTH: usize = 171;
const NEW_OBJECT_ARRAY: usize = 172;
const SET_OBJECT_ARRAY_ELEMENT: usize = 174;
const NEW_INT_ARRAY: usize = 179;
const NEW_FLOAT_ARRAY: usize = 181;
const GET_INT_ARRAY_REGION: usize = 203;
const GET_LONG_ARRAY_REGION: usize = 204;
const GET_FLOAT_ARRAY_REGION: usize = 205;
const SET_INT_ARRAY_REGION: usize = 211;
const SET_FLOAT_ARRAY_REGION: usize = 213;
const GET_STRING_REGION: usize = 220;
const GET_PRIMITIVE_ARRAY_CRITICAL: usize = 222;
const RELEASE_PRIMITIVE_ARRAY_CRITICAL: usize = 223;

macro_rules! jfn {
    ($env:expr, $idx:expr, fn($($t:ty),*) -> $r:ty) => {{
        let table: *const *const c_void = (*$env).0;
        let f: *const c_void = *table.add($idx);
        std::mem::transmute::<*const c_void, unsafe extern "system" fn(*mut JNIEnv $(, $t)*) -> $r>(f)
    }};
}

impl JNIEnv {
    #[inline]
    unsafe fn me(&mut self) -> *mut JNIEnv {
        self as *mut JNIEnv
    }

    pub unsafe fn exception_pending(&mut self) -> bool {
        let e = self.me();
        jfn!(e, EXCEPTION_CHECK, fn() -> jboolean)(e) != 0
    }

    pub unsafe fn exception_clear(&mut self) {
        let e = self.me();
        jfn!(e, EXCEPTION_CLEAR, fn() -> ())(e)
    }

    pub unsafe fn delete_local(&mut self, o: jobject) {
        let e = self.me();
        jfn!(e, DELETE_LOCAL_REF, fn(jobject) -> ())(e, o)
    }

    pub unsafe fn array_len(&mut self, a: jarray) -> usize {
        if a.is_null() {
            return 0;
        }
        let e = self.me();
        jfn!(e, GET_ARRAY_LENGTH, fn(jarray) -> jsize)(e, a).max(0) as usize
    }

    /// Lee un java.lang.String como UTF-16 (seguro con emojis, a diferencia de GetStringUTFChars).
    pub unsafe fn get_string(&mut self, s: jstring) -> String {
        if s.is_null() {
            return String::new();
        }
        let e = self.me();
        let len = jfn!(e, GET_STRING_LENGTH, fn(jstring) -> jsize)(e, s).max(0);
        let mut buf = vec![0u16; len as usize];
        if len > 0 {
            jfn!(e, GET_STRING_REGION, fn(jstring, jsize, jsize, *mut u16) -> ())(e, s, 0, len, buf.as_mut_ptr());
        }
        String::from_utf16_lossy(&buf)
    }

    pub unsafe fn new_string(&mut self, s: &str) -> jstring {
        let utf16: Vec<u16> = s.encode_utf16().collect();
        let e = self.me();
        jfn!(e, NEW_STRING, fn(*const u16, jsize) -> jstring)(e, utf16.as_ptr(), utf16.len() as jsize)
    }

    pub unsafe fn get_longs(&mut self, a: jlongArray) -> Vec<i64> {
        let n = self.array_len(a);
        let mut v = vec![0i64; n];
        if n > 0 {
            let e = self.me();
            jfn!(e, GET_LONG_ARRAY_REGION, fn(jarray, jsize, jsize, *mut i64) -> ())(e, a, 0, n as jsize, v.as_mut_ptr());
        }
        v
    }

    pub unsafe fn get_ints(&mut self, a: jintArray) -> Vec<i32> {
        let n = self.array_len(a);
        let mut v = vec![0i32; n];
        if n > 0 {
            let e = self.me();
            jfn!(e, GET_INT_ARRAY_REGION, fn(jarray, jsize, jsize, *mut i32) -> ())(e, a, 0, n as jsize, v.as_mut_ptr());
        }
        v
    }

    pub unsafe fn get_floats(&mut self, a: jfloatArray) -> Vec<f32> {
        let n = self.array_len(a);
        let mut v = vec![0f32; n];
        if n > 0 {
            let e = self.me();
            jfn!(e, GET_FLOAT_ARRAY_REGION, fn(jarray, jsize, jsize, *mut f32) -> ())(e, a, 0, n as jsize, v.as_mut_ptr());
        }
        v
    }

    pub unsafe fn new_ints(&mut self, data: &[i32]) -> jintArray {
        let e = self.me();
        let arr = jfn!(e, NEW_INT_ARRAY, fn(jsize) -> jarray)(e, data.len() as jsize);
        if !arr.is_null() && !data.is_empty() {
            jfn!(e, SET_INT_ARRAY_REGION, fn(jarray, jsize, jsize, *const i32) -> ())(e, arr, 0, data.len() as jsize, data.as_ptr());
        }
        arr
    }

    pub unsafe fn new_floats(&mut self, data: &[f32]) -> jfloatArray {
        let e = self.me();
        let arr = jfn!(e, NEW_FLOAT_ARRAY, fn(jsize) -> jarray)(e, data.len() as jsize);
        if !arr.is_null() && !data.is_empty() {
            jfn!(e, SET_FLOAT_ARRAY_REGION, fn(jarray, jsize, jsize, *const f32) -> ())(e, arr, 0, data.len() as jsize, data.as_ptr());
        }
        arr
    }

    pub unsafe fn new_string_array(&mut self, items: &[&str]) -> jobjectArray {
        let e = self.me();
        let cls = jfn!(e, FIND_CLASS, fn(*const u8) -> jclass)(e, b"java/lang/String\0".as_ptr());
        if cls.is_null() {
            return std::ptr::null_mut();
        }
        let arr = jfn!(e, NEW_OBJECT_ARRAY, fn(jsize, jclass, jobject) -> jarray)(e, items.len() as jsize, cls, std::ptr::null_mut());
        if arr.is_null() {
            return arr;
        }
        for (i, s) in items.iter().enumerate() {
            let js = self.new_string(s);
            let e = self.me();
            jfn!(e, SET_OBJECT_ARRAY_ELEMENT, fn(jarray, jsize, jobject) -> ())(e, arr, i as jsize, js);
            self.delete_local(js);
        }
        self.delete_local(cls);
        arr
    }

    /// Acceso directo (sin copia) a un array primitivo. Entre get y release no se puede llamar a JNI.
    pub unsafe fn critical(&mut self, a: jarray) -> *mut c_void {
        let e = self.me();
        jfn!(e, GET_PRIMITIVE_ARRAY_CRITICAL, fn(jarray, *mut jboolean) -> *mut c_void)(e, a, std::ptr::null_mut())
    }

    pub unsafe fn release_critical(&mut self, a: jarray, p: *mut c_void, mode: jint) {
        let e = self.me();
        jfn!(e, RELEASE_PRIMITIVE_ARRAY_CRITICAL, fn(jarray, *mut c_void, jint) -> ())(e, a, p, mode)
    }
}

pub const JNI_ABORT: jint = 2;
