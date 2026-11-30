//! Actualizador: comparación de versiones y lectura del JSON de la API de GitHub Releases.

fn parts(v: &str) -> Vec<i64> {
    v.trim()
        .trim_start_matches(['v', 'V'])
        .split(['.', '-'])
        .filter_map(|p| p.parse::<i64>().ok())
        .collect()
}

pub fn is_newer(remote: &str, local: &str) -> bool {
    let (r, l) = (parts(remote), parts(local));
    for i in 0..r.len().max(l.len()) {
        let a = r.get(i).copied().unwrap_or(0);
        let b = l.get(i).copied().unwrap_or(0);
        if a != b {
            return a > b;
        }
    }
    false
}

#[derive(Debug, Clone, PartialEq)]
pub enum Json {
    Null,
    Bool(bool),
    Num(f64),
    Str(String),
    Arr(Vec<Json>),
    Obj(Vec<(String, Json)>),
}

impl Json {
    pub fn get(&self, key: &str) -> Option<&Json> {
        match self {
            Json::Obj(kv) => kv.iter().find(|(k, _)| k == key).map(|(_, v)| v),
            _ => None,
        }
    }
    pub fn as_str(&self) -> Option<&str> {
        match self {
            Json::Str(s) => Some(s),
            _ => None,
        }
    }
}

struct P<'a> {
    b: &'a [u8],
    i: usize,
}

impl<'a> P<'a> {
    fn ws(&mut self) {
        while self.i < self.b.len() && matches!(self.b[self.i], b' ' | b'\t' | b'\n' | b'\r') {
            self.i += 1;
        }
    }
    fn eat(&mut self, c: u8) -> Option<()> {
        self.ws();
        (self.b.get(self.i) == Some(&c)).then(|| self.i += 1)
    }
    fn lit(&mut self, s: &str, v: Json) -> Option<Json> {
        self.b[self.i..].starts_with(s.as_bytes()).then(|| {
            self.i += s.len();
            v
        })
    }
    fn hex4(&mut self) -> Option<u32> {
        let s = std::str::from_utf8(self.b.get(self.i..self.i + 4)?).ok()?;
        self.i += 4;
        u32::from_str_radix(s, 16).ok()
    }
    fn string(&mut self) -> Option<String> {
        self.eat(b'"')?;
        let mut out: Vec<u8> = Vec::new();
        loop {
            let c = *self.b.get(self.i)?;
            self.i += 1;
            match c {
                b'"' => return String::from_utf8(out).ok(),
                b'\\' => {
                    let e = *self.b.get(self.i)?;
                    self.i += 1;
                    let ch: char = match e {
                        b'"' => '"',
                        b'\\' => '\\',
                        b'/' => '/',
                        b'b' => '\u{8}',
                        b'f' => '\u{c}',
                        b'n' => '\n',
                        b'r' => '\r',
                        b't' => '\t',
                        b'u' => {
                            let hi = self.hex4()?;
                            if (0xD800..0xDC00).contains(&hi) && self.b[self.i..].starts_with(b"\\u") {
                                self.i += 2;
                                let lo = self.hex4()?;
                                char::from_u32(0x10000 + ((hi - 0xD800) << 10) + (lo.wrapping_sub(0xDC00) & 0x3ff))
                                    .unwrap_or('\u{fffd}')
                            } else {
                                char::from_u32(hi).unwrap_or('\u{fffd}')
                            }
                        }
                        _ => return None,
                    };
                    let mut buf = [0u8; 4];
                    out.extend_from_slice(ch.encode_utf8(&mut buf).as_bytes());
                }
                _ => out.push(c),
            }
        }
    }
    fn value(&mut self, depth: u32) -> Option<Json> {
        if depth > 64 {
            return None;
        }
        self.ws();
        match *self.b.get(self.i)? {
            b'"' => self.string().map(Json::Str),
            b'{' => {
                self.i += 1;
                let mut kv = Vec::new();
                if self.eat(b'}').is_some() {
                    return Some(Json::Obj(kv));
                }
                loop {
                    let k = self.string()?;
                    self.eat(b':')?;
                    kv.push((k, self.value(depth + 1)?));
                    if self.eat(b',').is_none() {
                        self.eat(b'}')?;
                        return Some(Json::Obj(kv));
                    }
                }
            }
            b'[' => {
                self.i += 1;
                let mut v = Vec::new();
                if self.eat(b']').is_some() {
                    return Some(Json::Arr(v));
                }
                loop {
                    v.push(self.value(depth + 1)?);
                    if self.eat(b',').is_none() {
                        self.eat(b']')?;
                        return Some(Json::Arr(v));
                    }
                }
            }
            b't' => self.lit("true", Json::Bool(true)),
            b'f' => self.lit("false", Json::Bool(false)),
            b'n' => self.lit("null", Json::Null),
            _ => {
                let start = self.i;
                while self.i < self.b.len() && matches!(self.b[self.i], b'-' | b'+' | b'.' | b'e' | b'E' | b'0'..=b'9') {
                    self.i += 1;
                }
                std::str::from_utf8(&self.b[start..self.i]).ok()?.parse().ok().map(Json::Num)
            }
        }
    }
}

pub fn parse(s: &str) -> Option<Json> {
    let mut p = P { b: s.as_bytes(), i: 0 };
    let v = p.value(0)?;
    p.ws();
    (p.i == p.b.len()).then_some(v)
}

/// Datos útiles de /releases/latest: versión (sin "v"), notas, URL del primer .apk ("" si no hay) y tamaño.
#[derive(Debug, PartialEq)]
pub struct Release {
    pub version: String,
    pub notes: String,
    pub apk_url: String,
    pub size: i64,
}

pub fn parse_release(json: &str) -> Option<Release> {
    let root = parse(json)?;
    let version = root.get("tag_name")?.as_str()?.trim().trim_start_matches(['v', 'V']).to_string();
    let notes = root.get("body").and_then(Json::as_str).unwrap_or("").trim().to_string();
    let mut apk_url = String::new();
    let mut size = 0i64;
    if let Some(Json::Arr(assets)) = root.get("assets") {
        for a in assets {
            let name = a.get("name").and_then(Json::as_str).unwrap_or("");
            if name.to_ascii_lowercase().ends_with(".apk") {
                apk_url = a.get("browser_download_url").and_then(Json::as_str).unwrap_or("").to_string();
                size = match a.get("size") {
                    Some(Json::Num(n)) => *n as i64,
                    _ => 0,
                };
                break;
            }
        }
    }
    Some(Release { version, notes, apk_url, size })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn versions() {
        assert!(is_newer("1.18.0", "1.17.9"));
        assert!(is_newer("v1.17.10", "1.17.9"));
        assert!(!is_newer("1.17.9", "1.17.9"));
        assert!(!is_newer("1.17", "1.17.0"));
        assert!(is_newer("2", "1.99.99-nightly.5"));
    }

    #[test]
    fn release() {
        let j = r#"{"tag_name":" v1.18.0","body":"Hola ñ 🦀\n","assets":[
            {"name":"notes.txt","browser_download_url":"x","size":1},
            {"name":"Pixel-Gallery-You.APK","browser_download_url":"https://e/a.apk","size":12345678}],"draft":false,"x":null,"n":-1.5e2}"#;
        let r = parse_release(j).unwrap();
        assert_eq!(r.version, "1.18.0");
        assert_eq!(r.notes, "Hola ñ 🦀");
        assert_eq!(r.apk_url, "https://e/a.apk");
        assert_eq!(r.size, 12345678);
        assert!(parse_release("{bad").is_none());
        assert_eq!(parse_release(r#"{"tag_name":"1.0","body":null}"#).unwrap().notes, "");
    }
}
