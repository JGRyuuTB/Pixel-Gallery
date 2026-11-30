//! Editor de fotos: matrices de color (idénticas a android.graphics.ColorMatrix), recortes y render por píxeles.

pub type Cm = [f32; 20];

pub const IDENTITY: Cm = [
    1., 0., 0., 0., 0., //
    0., 1., 0., 0., 0., //
    0., 0., 1., 0., 0., //
    0., 0., 0., 1., 0.,
];

/// a * b (misma fórmula que ColorMatrix.setConcat)
fn concat(a: &Cm, b: &Cm) -> Cm {
    let mut t = [0f32; 20];
    for j in 0..4 {
        let r = j * 5;
        for i in 0..4 {
            t[r + i] = a[r] * b[i] + a[r + 1] * b[5 + i] + a[r + 2] * b[10 + i] + a[r + 3] * b[15 + i];
        }
        t[r + 4] = a[r] * b[4] + a[r + 1] * b[9] + a[r + 2] * b[14] + a[r + 3] * b[19] + a[r + 4];
    }
    t
}

fn post(cm: &mut Cm, p: Cm) {
    *cm = concat(&p, cm);
}

fn sat(s: f32) -> Cm {
    let inv = 1. - s;
    let (r, g, b) = (0.213 * inv, 0.715 * inv, 0.072 * inv);
    [
        r + s, g, b, 0., 0., //
        r, g + s, b, 0., 0., //
        r, g, b + s, 0., 0., //
        0., 0., 0., 1., 0.,
    ]
}

fn contrast(c: f32) -> Cm {
    let t = 128. * (1. - c);
    [
        c, 0., 0., 0., t, //
        0., c, 0., 0., t, //
        0., 0., c, 0., t, //
        0., 0., 0., 1., 0.,
    ]
}

fn shift(r: f32, g: f32, b: f32) -> Cm {
    [
        1., 0., 0., 0., r, //
        0., 1., 0., 0., g, //
        0., 0., 1., 0., b, //
        0., 0., 0., 1., 0.,
    ]
}

/// Filtro base (0 = original) + brillo, contraste, saturación y calidez (-100..100).
pub fn edit_colors(brightness: i32, contrast_v: i32, saturation: i32, warmth: i32, filter: i32) -> Cm {
    let mut cm = IDENTITY;
    match filter {
        1 => {
            post(&mut cm, sat(1.35));
            post(&mut cm, contrast(1.08));
        }
        2 => {
            post(&mut cm, shift(-14., 2., 22.));
            post(&mut cm, sat(1.05));
        }
        3 => post(&mut cm, shift(24., 6., -22.)),
        4 => {
            post(&mut cm, sat(0.));
            post(&mut cm, contrast(1.1));
        }
        5 => post(
            &mut cm,
            [
                0.393, 0.769, 0.189, 0., 0., //
                0.349, 0.686, 0.168, 0., 0., //
                0.272, 0.534, 0.131, 0., 0., //
                0., 0., 0., 1., 0.,
            ],
        ),
        6 => {
            post(&mut cm, contrast(0.82));
            post(&mut cm, shift(16., 16., 16.));
            post(&mut cm, sat(0.78));
        }
        7 => {
            post(&mut cm, contrast(1.35));
            post(&mut cm, sat(0.85));
            post(&mut cm, shift(-8., -8., -8.));
        }
        _ => {}
    }
    if saturation != 0 {
        post(&mut cm, sat((1. + saturation as f32 / 100.).clamp(0., 2.)));
    }
    if contrast_v != 0 {
        post(&mut cm, contrast(1. + contrast_v as f32 / 100. * 0.5));
    }
    if brightness != 0 {
        let b = brightness as f32 / 100. * 60.;
        post(&mut cm, shift(b, b, b));
    }
    if warmth != 0 {
        let w = warmth as f32 / 100.;
        post(&mut cm, shift(w * 28., w * 4., -w * 28.));
    }
    cm
}

/// Proporción del recorte: 0 libre, 1 original, 2 1:1, 3 4:3, 4 3:4, 5 16:9, otro 9:16. None = libre.
pub fn aspect_value(key: i32, w: i32, h: i32) -> Option<f32> {
    match key {
        0 => None,
        1 => (h > 0).then(|| w as f32 / h as f32),
        2 => Some(1.),
        3 => Some(4. / 3.),
        4 => Some(3. / 4.),
        5 => Some(16. / 9.),
        _ => Some(9. / 16.),
    }
}

/// Rectángulo normalizado [l, t, r, b] más grande y centrado con esa proporción.
pub fn aspect_rect(a: Option<f32>, w: i32, h: i32) -> [f32; 4] {
    let a = match a {
        Some(a) if w > 0 && h > 0 => a,
        _ => return [0., 0., 1., 1.],
    };
    let img = w as f32 / h as f32;
    if a >= img {
        let nh = img / a;
        [0., (1. - nh) / 2., 1., (1. + nh) / 2.]
    } else {
        let nw = a / img;
        [(1. - nw) / 2., 0., (1. + nw) / 2., 1.]
    }
}

pub const OP_ROTATE: i32 = 0;
pub const OP_FLIP_H: i32 = 1;
pub const OP_FLIP_V: i32 = 2;

/// Tamaño final tras giros/espejos.
pub fn ops_size(w: i32, h: i32, ops: &[i32]) -> (i32, i32) {
    let rotations = ops.iter().filter(|&&o| o == OP_ROTATE).count();
    if rotations % 2 == 1 {
        (h, w)
    } else {
        (w, h)
    }
}

/// Mapa afín entero: píxel destino (x, y) → píxel origen (ax*x + bx*y + cx, ay*x + by*y + cy).
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Affine {
    ax: i64,
    bx: i64,
    cx: i64,
    ay: i64,
    by: i64,
    cy: i64,
}

impl Affine {
    const ID: Affine = Affine { ax: 1, bx: 0, cx: 0, ay: 0, by: 1, cy: 0 };

    /// self ∘ g  (primero g, luego self)
    fn after(self, g: Affine) -> Affine {
        Affine {
            ax: self.ax * g.ax + self.bx * g.ay,
            bx: self.ax * g.bx + self.bx * g.by,
            cx: self.ax * g.cx + self.bx * g.cy + self.cx,
            ay: self.ay * g.ax + self.by * g.ay,
            by: self.ay * g.bx + self.by * g.by,
            cy: self.ay * g.cx + self.by * g.cy + self.cy,
        }
    }

    #[inline]
    fn map(&self, x: i64, y: i64) -> (i64, i64) {
        (self.ax * x + self.bx * y + self.cx, self.ay * x + self.by * y + self.cy)
    }
}

/// Inversa de la cadena de operaciones: del espacio final al píxel de la foto original.
pub fn inverse_ops(w: i32, h: i32, ops: &[i32]) -> Affine {
    let (mut cw, mut ch) = (w as i64, h as i64);
    let mut dims = Vec::with_capacity(ops.len());
    for &op in ops {
        dims.push((cw, ch));
        if op == OP_ROTATE {
            std::mem::swap(&mut cw, &mut ch);
        }
    }
    // inv = inv_0 ∘ inv_1 ∘ ... ∘ inv_n-1  (se aplica primero la última)
    let mut inv = Affine::ID;
    for (i, &op) in ops.iter().enumerate() {
        let (cw, ch) = dims[i];
        let step = match op {
            // adelante: (x, y) → (ch-1-y, x)  ⇒  atrás: (X, Y) → (Y, ch-1-X)
            OP_ROTATE => Affine { ax: 0, bx: 1, cx: 0, ay: -1, by: 0, cy: ch - 1 },
            OP_FLIP_H => Affine { ax: -1, bx: 0, cx: cw - 1, ay: 0, by: 1, cy: 0 },
            OP_FLIP_V => Affine { ax: 1, bx: 0, cx: 0, ay: 0, by: -1, cy: ch - 1 },
            _ => Affine::ID,
        };
        inv = inv.after(step);
    }
    inv
}

/// Tablas en punto fijo (×1024) para aplicar la matriz de color sin floats por píxel.
pub struct ColorLut {
    t: [[[i32; 256]; 4]; 4],
    off: [i32; 4],
}

impl ColorLut {
    pub fn new(cm: &Cm) -> ColorLut {
        let mut t = [[[0i32; 256]; 4]; 4];
        let mut off = [0i32; 4];
        for k in 0..4 {
            for c in 0..4 {
                let f = cm[k * 5 + c];
                for v in 0..256 {
                    t[k][c][v] = (f * v as f32 * 1024.).round() as i32;
                }
            }
            off[k] = (cm[k * 5 + 4] * 1024.).round() as i32 + 512;
        }
        ColorLut { t, off }
    }

    #[inline]
    pub fn apply(&self, argb: u32) -> u32 {
        let a = (argb >> 24) as usize;
        let r = ((argb >> 16) & 0xff) as usize;
        let g = ((argb >> 8) & 0xff) as usize;
        let b = (argb & 0xff) as usize;
        let ch = |k: usize| -> u32 {
            let t = &self.t[k];
            let v = (t[0][r] + t[1][g] + t[2][b] + t[3][a] + self.off[k]) >> 10;
            v.clamp(0, 255) as u32
        };
        (ch(3) << 24) | (ch(0) << 16) | (ch(1) << 8) | ch(2)
    }
}

pub fn is_identity(cm: &Cm) -> bool {
    cm.iter().zip(IDENTITY.iter()).all(|(a, b)| (a - b).abs() < 1e-6)
}

/// Dibuja filas [row_start, row_start+rows) del resultado (giro + recorte + color) en `out` (ARGB, ancho out_w).
#[allow(clippy::too_many_arguments)]
pub fn render_rows(
    src: &[u32],
    sw: i32,
    sh: i32,
    ops: &[i32],
    crop_left: i32,
    crop_top: i32,
    out_w: i32,
    row_start: i32,
    rows: i32,
    cm: Option<&Cm>,
    out: &mut [u32],
) {
    if sw <= 0 || sh <= 0 || out_w <= 0 || rows <= 0 {
        return;
    }
    let inv = inverse_ops(sw, sh, ops);
    let lut = cm.filter(|c| !is_identity(c)).map(ColorLut::new);
    let (sw64, sh64) = (sw as i64, sh as i64);
    let width = out_w as usize;
    let needed = width * rows as usize;
    if out.len() < needed || src.len() < (sw as usize) * (sh as usize) {
        return;
    }
    let out = &mut out[..needed];
    let threads = std::thread::available_parallelism().map(|n| n.get()).unwrap_or(1).min(8);
    let chunk_rows = ((rows as usize) + threads - 1) / threads;
    std::thread::scope(|s| {
        for (ci, chunk) in out.chunks_mut(chunk_rows.max(1) * width).enumerate() {
            let lut = lut.as_ref();
            s.spawn(move || {
                for (ri, line) in chunk.chunks_mut(width).enumerate() {
                    let y = (row_start as i64) + (ci * chunk_rows + ri) as i64 + crop_top as i64;
                    for (xi, px) in line.iter_mut().enumerate() {
                        let x = xi as i64 + crop_left as i64;
                        let (sx, sy) = inv.map(x, y);
                        let sx = sx.clamp(0, sw64 - 1);
                        let sy = sy.clamp(0, sh64 - 1);
                        let p = src[(sy * sw64 + sx) as usize];
                        *px = match lut {
                            Some(l) => l.apply(p),
                            None => p,
                        };
                    }
                }
            });
        }
    });
}

#[cfg(test)]
mod tests {
    use super::*;

    fn forward(w: i32, h: i32, ops: &[i32], src: &[u32]) -> (i32, i32, Vec<u32>) {
        // aplica las ops una a una de forma ingenua para comparar
        let (mut cw, mut ch) = (w, h);
        let mut img = src.to_vec();
        for &op in ops {
            let mut n = vec![0u32; img.len()];
            match op {
                OP_ROTATE => {
                    for y in 0..ch {
                        for x in 0..cw {
                            let (nx, ny) = (ch - 1 - y, x);
                            n[(ny * ch + nx) as usize] = img[(y * cw + x) as usize];
                        }
                    }
                    std::mem::swap(&mut cw, &mut ch);
                }
                OP_FLIP_H => {
                    for y in 0..ch {
                        for x in 0..cw {
                            n[(y * cw + (cw - 1 - x)) as usize] = img[(y * cw + x) as usize];
                        }
                    }
                }
                _ => {
                    for y in 0..ch {
                        for x in 0..cw {
                            n[((ch - 1 - y) * cw + x) as usize] = img[(y * cw + x) as usize];
                        }
                    }
                }
            }
            img = n;
        }
        (cw, ch, img)
    }

    #[test]
    fn ops_match_naive() {
        let (w, h) = (5, 3);
        let src: Vec<u32> = (0..15).collect();
        let cases: [&[i32]; 6] = [&[], &[0], &[0, 1], &[1, 0, 2], &[0, 0, 0], &[2, 0, 1, 0]];
        for ops in cases {
            let (fw, fh, expect) = forward(w, h, ops, &src);
            assert_eq!(ops_size(w, h, ops), (fw, fh));
            let mut out = vec![0u32; (fw * fh) as usize];
            render_rows(&src, w, h, ops, 0, 0, fw, 0, fh, None, &mut out);
            assert_eq!(out, expect, "ops {ops:?}");
        }
    }

    #[test]
    fn crop_and_color() {
        let src: Vec<u32> = (0..16).map(|i| 0xff000000 | i).collect();
        let mut out = vec![0u32; 2];
        render_rows(&src, 4, 4, &[], 1, 2, 2, 1, 1, None, &mut out);
        assert_eq!(out, vec![0xff00000d, 0xff00000e]);
        let gray = edit_colors(0, 0, -100, 0, 0);
        let l = ColorLut::new(&gray);
        let p = l.apply(0xffff0000);
        assert_eq!(p >> 16 & 0xff, p >> 8 & 0xff);
        assert_eq!(ColorLut::new(&IDENTITY).apply(0x80123456), 0x80123456);
        assert!(is_identity(&edit_colors(0, 0, 0, 0, 0)));
    }

    #[test]
    fn aspect() {
        assert_eq!(aspect_rect(None, 10, 10), [0., 0., 1., 1.]);
        let r = aspect_rect(aspect_value(2, 200, 100), 200, 100);
        assert!((r[0] - 0.25).abs() < 1e-6 && (r[2] - 0.75).abs() < 1e-6);
    }
}
