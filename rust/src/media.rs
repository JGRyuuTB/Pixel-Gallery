//! Lógica de la biblioteca: orden, álbumes, agrupación por día y formatos.

const DAY_MS: i64 = 86_400_000;

/// Permutación estable que ordena por fecha descendente (más nuevo primero).
pub fn sort_desc(dates: &[i64]) -> Vec<i32> {
    let mut idx: Vec<i32> = (0..dates.len() as i32).collect();
    idx.sort_by(|&a, &b| dates[b as usize].cmp(&dates[a as usize]));
    idx
}

/// Agrupa por bucket conservando el orden de la lista y ordena los álbumes por la fecha de su portada (el primero).
/// Salida plana: [nÁlbumes, (n, idx0..idxN-1)...]
pub fn albums_layout(bucket_ids: &[i64], dates: &[i64]) -> Vec<i32> {
    use std::collections::HashMap;
    let mut slot: HashMap<i64, usize> = HashMap::new();
    let mut groups: Vec<Vec<i32>> = Vec::new();
    for (i, &b) in bucket_ids.iter().enumerate() {
        let g = *slot.entry(b).or_insert_with(|| {
            groups.push(Vec::new());
            groups.len() - 1
        });
        groups[g].push(i as i32);
    }
    let cover = |g: &Vec<i32>| dates.get(g[0] as usize).copied().unwrap_or(0);
    groups.sort_by(|a, b| cover(b).cmp(&cover(a)));
    let mut out = Vec::with_capacity(1 + groups.len() + bucket_ids.len());
    out.push(groups.len() as i32);
    for g in groups {
        out.push(g.len() as i32);
        out.extend(g);
    }
    out
}

#[inline]
fn local_day(ms: i64, offset_ms: i64) -> i64 {
    (ms + offset_ms).div_euclid(DAY_MS)
}

/// Índices donde empieza cada grupo de días consecutivos (hora local, offsets por elemento).
pub fn group_by_day(dates: &[i64], offsets: &[i32]) -> Vec<i32> {
    let mut starts = Vec::new();
    let mut prev: Option<i64> = None;
    for (i, &t) in dates.iter().enumerate() {
        let off = offsets.get(i).copied().unwrap_or(0) as i64;
        let d = local_day(t, off);
        if prev != Some(d) {
            starts.push(i as i32);
            prev = Some(d);
        }
    }
    starts
}

/// Fecha civil (año, mes, día) desde días desde 1970-01-01 (algoritmo de Howard Hinnant).
fn civil(days: i64) -> (i64, u32, u32) {
    let z = days + 719_468;
    let era = z.div_euclid(146_097);
    let doe = z - era * 146_097;
    let yoe = (doe - doe / 1460 + doe / 36_524 - doe / 146_096) / 365;
    let y = yoe + era * 400;
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
    let mp = (5 * doy + 2) / 153;
    let d = (doy - (153 * mp + 2) / 5 + 1) as u32;
    let m = if mp < 10 { mp + 3 } else { mp - 9 } as u32;
    (if m <= 2 { y + 1 } else { y }, m, d)
}

fn is_leap(y: i64) -> bool {
    (y % 4 == 0 && y % 100 != 0) || y % 400 == 0
}

/// año * 1000 + día del año (1..366), igual que Calendar.YEAR * 1000 + DAY_OF_YEAR.
pub fn day_key(ms: i64, offset_ms: i64) -> i32 {
    let (y, m, d) = civil(local_day(ms, offset_ms));
    const CUM: [u32; 12] = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334];
    let mut doy = CUM[(m - 1) as usize] + d;
    if m > 2 && is_leap(y) {
        doy += 1;
    }
    (y * 1000 + doy as i64) as i32
}

pub fn format_duration(ms: i64) -> String {
    let total = (ms / 1000).max(0);
    let (h, m, s) = (total / 3600, (total % 3600) / 60, total % 60);
    if h > 0 {
        format!("{h}:{m:02}:{s:02}")
    } else {
        format!("{m}:{s:02}")
    }
}

pub fn format_size(bytes: i64) -> String {
    let kb = bytes as f64 / 1024.0;
    let mb = kb / 1024.0;
    let gb = mb / 1024.0;
    if gb >= 1.0 {
        format!("{gb:.2} GB")
    } else if mb >= 1.0 {
        format!("{mb:.1} MB")
    } else {
        format!("{kb:.0} KB")
    }
}

pub fn thumb_size(columns: i32) -> i32 {
    match columns {
        c if c >= 4 => 256,
        3 => 384,
        _ => 540,
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn formats() {
        assert_eq!(format_duration(65_000), "1:05");
        assert_eq!(format_duration(3_725_000), "1:02:05");
        assert_eq!(format_duration(-5), "0:00");
        assert_eq!(format_size(2048), "2 KB");
        assert_eq!(format_size(5 * 1024 * 1024 + 300_000), "5.3 MB");
        assert_eq!(format_size(3 * 1024 * 1024 * 1024), "3.00 GB");
    }

    #[test]
    fn days() {
        // 2024-03-01 00:00 UTC → leap year, day 61
        assert_eq!(day_key(1_709_251_200_000, 0), 2024061);
        // 2026-11-30 12:00 UTC → day 334
        assert_eq!(day_key(1_796_040_000_000, 0), 2026334);
        // Caracas (-4h): 2026-01-01 02:00 UTC is still 2025-12-31
        assert_eq!(day_key(1_767_232_800_000, -4 * 3_600_000), 2025365);
        let d = [3 * DAY_MS + 10, 3 * DAY_MS + 5, 2 * DAY_MS + 99, DAY_MS];
        assert_eq!(group_by_day(&d, &[0; 4]), vec![0, 2, 3]);
    }

    #[test]
    fn albums_and_sort() {
        assert_eq!(sort_desc(&[1, 5, 3, 5]), vec![1, 3, 2, 0]);
        let out = albums_layout(&[7, 9, 7, 8], &[100, 90, 80, 95]);
        assert_eq!(out, vec![3, 2, 0, 2, 1, 3, 1, 1]);
    }
}
