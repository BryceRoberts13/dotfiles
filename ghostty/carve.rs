// ghostty-carve — 3D SDF wood-carving ASCII art + macOS system-info header for Ghostty.
// Layout B ("Website-Mirror Split"): editorial info + live carve bar on the left,
// large rotating 3D ASCII sculpture on the right, full-width subtle hairline above prompt.
// Ported from bryceroberts13.github.io (src/scripts/ascii.ts, hero.ts, objects.ts).
// Compile: rustc -O -o ~/.config/ghostty/ghostty-carve ~/.config/ghostty/carve.rs

use std::collections::HashMap;
use std::env;
use std::ffi::{CStr, CString};
use std::fs;
use std::io::{self, Read, Write};
use std::os::raw::{c_char, c_int, c_uint, c_ulong, c_void};
use std::path::PathBuf;
use std::process;
use std::sync::atomic::{AtomicBool, Ordering};
use std::thread;
use std::time::{Duration, Instant, SystemTime, UNIX_EPOCH};

const END_FRAME: f64 = 1400.0;
const START_FRAME: f64 = 380.0;
const CELL_ASPECT: f64 = 0.50;
const RAMP: &[u8; 10] = b" .:-=+*#%@";
const CHIPS_CHARS: &[char; 5] = &[',', '\'', '~', '`', '-'];
const BAR_LEN: usize = 24;

static STOP_FLAG: AtomicBool = AtomicBool::new(false);

extern "C" fn handle_signal(_sig: c_int) {
    STOP_FLAG.store(true, Ordering::SeqCst);
}

#[repr(C)]
struct Timeval {
    tv_sec: i64,
    tv_usec: i32,
}

#[repr(C)]
#[derive(Default)]
struct VmStatistics64 {
    free_count: u32,
    active_count: u32,
    inactive_count: u32,
    wire_count: u32,
    zero_fill_count: u64,
    reactivations: u64,
    pageins: u64,
    pageouts: u64,
    faults: u64,
    cow_faults: u64,
    lookups: u64,
    hits: u64,
    purges: u64,
    purgeable_count: u32,
    speculative_count: u32,
    decompressions: u64,
    compressions: u64,
    swapins: u64,
    swapouts: u64,
    compressor_page_count: u32,
    throttled_count: u32,
    external_page_count: u32,
    internal_page_count: u32,
    total_uncompressed_pages_in_compressor: u64,
}

#[repr(C)]
#[derive(Clone, Copy)]
struct Termios {
    c_iflag: c_ulong,
    c_oflag: c_ulong,
    c_cflag: c_ulong,
    c_lflag: c_ulong,
    c_cc: [u8; 20],
    c_ispeed: c_ulong,
    c_ospeed: c_ulong,
}

#[repr(C)]
struct Winsize {
    ws_row: u16,
    ws_col: u16,
    ws_xpixel: u16,
    ws_ypixel: u16,
}

const HOST_VM_INFO64: c_int = 4;
const HOST_VM_INFO64_COUNT: u32 = (std::mem::size_of::<VmStatistics64>() / 4) as u32;
const SIGINT: c_int = 2;
const SIGPIPE: c_int = 13;
const SIGTERM: c_int = 15;
const STDIN_FILENO: c_int = 0;
const STDOUT_FILENO: c_int = 1;
const TCSANOW: c_int = 0;
const ICANON: c_ulong = 0x0000_0100;
const ECHO: c_ulong = 0x0000_0008;
const VMIN: usize = 16;
const VTIME: usize = 17;
const TIOCGWINSZ: c_ulong = 0x4008_7468;

extern "C" {
    fn signal(sig: c_int, handler: extern "C" fn(c_int)) -> usize;
    fn gethostname(name: *mut c_char, len: usize) -> c_int;
    fn sysctlbyname(
        name: *const c_char,
        oldp: *mut c_void,
        oldlenp: *mut usize,
        newp: *const c_void,
        newlen: usize,
    ) -> c_int;
    fn mach_host_self() -> c_uint;
    fn host_statistics64(
        host_priv: c_uint,
        flavor: c_int,
        host_info_out: *mut c_void,
        host_info_out_cnt: *mut u32,
    ) -> c_int;
    fn host_page_size(host: c_uint, out_page_size: *mut usize) -> c_int;
    fn tcgetattr(fd: c_int, termios_p: *mut Termios) -> c_int;
    fn tcsetattr(fd: c_int, optional_actions: c_int, termios_p: *const Termios) -> c_int;
    fn ioctl(fd: c_int, request: c_ulong, ...) -> c_int;
    fn isatty(fd: c_int) -> c_int;
}

// ---------- Colors & Theme ----------

#[derive(Clone, Copy)]
struct Rgb(u8, u8, u8);

impl Rgb {
    fn parse(hex: &str) -> Option<Self> {
        let h = hex.trim().trim_start_matches('#');
        if h.len() != 6 {
            return None;
        }
        let r = u8::from_str_radix(&h[0..2], 16).ok()?;
        let g = u8::from_str_radix(&h[2..4], 16).ok()?;
        let b = u8::from_str_radix(&h[4..6], 16).ok()?;
        Some(Rgb(r, g, b))
    }

    fn mix(self, other: Rgb, weight: f64) -> Rgb {
        let inv = 1.0 - weight;
        Rgb(
            (self.0 as f64 * weight + other.0 as f64 * inv).round().clamp(0.0, 255.0) as u8,
            (self.1 as f64 * weight + other.1 as f64 * inv).round().clamp(0.0, 255.0) as u8,
            (self.2 as f64 * weight + other.2 as f64 * inv).round().clamp(0.0, 255.0) as u8,
        )
    }

    fn write_fg(self, out: &mut String) {
        use std::fmt::Write;
        let _ = write!(out, "\x1b[38;2;{};{};{}m", self.0, self.1, self.2);
    }
}

struct Theme {
    label: String,
    dark: bool,
    base: Rgb,
    text: Rgb,
    subtext0: Rgb,
    overlay1: Rgb,
    surface1: Rgb,
    red: Rgb,
    peach: Rgb,
    yellow: Rgb,
    green: Rgb,
    teal: Rgb,
    blue: Rgb,
    mauve: Rgb,
    pink: Rgb,
}

impl Default for Theme {
    fn default() -> Self {
        Self {
            label: "Catppuccin Mocha".to_string(),
            dark: true,
            base: Rgb(0x1e, 0x1e, 0x2e),
            text: Rgb(0xcd, 0xd6, 0xf4),
            subtext0: Rgb(0xa6, 0xad, 0xc8),
            overlay1: Rgb(0x7f, 0x84, 0x9c),
            surface1: Rgb(0x45, 0x47, 0x5a),
            red: Rgb(0xf3, 0x8b, 0xa8),
            peach: Rgb(0xfa, 0xb3, 0x87),
            yellow: Rgb(0xf9, 0xe2, 0xaf),
            green: Rgb(0xa6, 0xe3, 0xa1),
            teal: Rgb(0x94, 0xe2, 0xd5),
            blue: Rgb(0x89, 0xb4, 0xfa),
            mauve: Rgb(0xcb, 0xa6, 0xf7),
            pink: Rgb(0xf5, 0xc2, 0xe7),
        }
    }
}

fn json_string_val(src: &str, key: &str) -> Option<String> {
    let pat = format!("\"{}\"", key);
    let pos = src.find(&pat)?;
    let rest = &src[pos + pat.len()..];
    let colon = rest.find(':')?;
    let after = rest[colon + 1..].trim_start();
    if !after.starts_with('"') {
        return None;
    }
    let body = &after[1..];
    let end = body.find('"')?;
    Some(body[..end].to_string())
}

fn json_bool_val(src: &str, key: &str) -> Option<bool> {
    let pat = format!("\"{}\"", key);
    let pos = src.find(&pat)?;
    let rest = &src[pos + pat.len()..];
    let colon = rest.find(':')?;
    let after = rest[colon + 1..].trim_start();
    if after.starts_with("true") {
        Some(true)
    } else if after.starts_with("false") {
        Some(false)
    } else {
        None
    }
}

fn load_theme() -> Theme {
    let mut t = Theme::default();
    let home = match env::var("HOME") {
        Ok(h) => h,
        Err(_) => return t,
    };
    let path = PathBuf::from(home).join(".config/theme/current.json");
    let raw = match fs::read_to_string(path) {
        Ok(s) => s,
        Err(_) => return t,
    };
    if let Some(label) = json_string_val(&raw, "label") {
        t.label = label;
    }
    if let Some(dark) = json_bool_val(&raw, "dark") {
        t.dark = dark;
    }
    let colors_slice = raw.find("\"colors\"").map(|i| &raw[i..]).unwrap_or(&raw);
    let get = |k: &str, fallback: Rgb| -> Rgb {
        json_string_val(colors_slice, k)
            .and_then(|v| Rgb::parse(&v))
            .unwrap_or(fallback)
    };
    t.base = get("base", t.base);
    t.text = get("text", t.text);
    t.subtext0 = get("subtext0", t.subtext0);
    t.overlay1 = get("overlay1", t.overlay1);
    t.surface1 = get("surface1", t.surface1);
    t.red = get("red", t.red);
    t.peach = get("peach", t.peach);
    t.yellow = get("yellow", t.yellow);
    t.green = get("green", t.green);
    t.teal = get("teal", t.teal);
    t.blue = get("blue", t.blue);
    t.mauve = get("mauve", t.mauve);
    t.pink = get("pink", t.pink);
    t
}

#[derive(Clone, Copy)]
enum Topic {
    Wood,
    Leather,
    Code,
    Film,
}

impl Theme {
    fn topic_accent(&self, topic: Topic) -> Rgb {
        match topic {
            Topic::Wood => self.yellow,
            Topic::Leather => self.peach,
            Topic::Code => self.green,
            Topic::Film => self.blue,
        }
    }

    fn palette_dots(&self) -> [Rgb; 8] {
        [
            self.red,
            self.peach,
            self.yellow,
            self.green,
            self.teal,
            self.blue,
            self.mauve,
            self.pink,
        ]
    }
}

// ---------- 3D SDF Sculptures (from ascii.ts & objects.ts) ----------

#[derive(Clone, Copy)]
enum ShapeId {
    Cage,
    Airpods,
    Whale,
    Lobbying,
    Chain,
    Belts,
    Rice,
    Wallets,
    Song,
    Tools,
}

struct Carving {
    id: ShapeId,
    name: &'static str,
    what: &'static str,
    topic: Topic,
    block: [f64; 3],
    deep: f64,
    yaw: f64,
    tilt: f64,
    zoom_scale: f64,
}

const HERO: &[Carving] = &[
    Carving { id: ShapeId::Cage,     name: "cage",     what: "ball in a cage",           topic: Topic::Wood,    block: [0.50, 1.15, 0.50], deep: 0.42, yaw: 0.60, tilt: 0.36, zoom_scale: 0.96 },
    Carving { id: ShapeId::Airpods,  name: "airpods",  what: "first version, with clip", topic: Topic::Leather, block: [1.28, 0.76, 0.42], deep: 0.42, yaw: 0.60, tilt: 0.36, zoom_scale: 0.90 },
    Carving { id: ShapeId::Whale,    name: "whale",    what: "the whale from Moby Dick", topic: Topic::Film,    block: [1.30, 0.62, 0.80], deep: 0.75, yaw: 0.20, tilt: 0.30, zoom_scale: 0.86 },
    Carving { id: ShapeId::Lobbying, name: "lobbying", what: "who influences whom",      topic: Topic::Code,    block: [1.00, 1.02, 0.72], deep: 0.60, yaw: 0.60, tilt: 0.36, zoom_scale: 0.94 },
    Carving { id: ShapeId::Chain,    name: "chain",    what: "wooden chain",             topic: Topic::Wood,    block: [0.38, 1.32, 0.38], deep: 0.40, yaw: 0.60, tilt: 0.36, zoom_scale: 0.96 },
    Carving { id: ShapeId::Belts,    name: "belts",    what: "coiled strap",             topic: Topic::Leather, block: [1.05, 0.36, 0.95], deep: 0.30, yaw: 0.60, tilt: 0.60, zoom_scale: 0.88 },
    Carving { id: ShapeId::Rice,     name: "rice",     what: "a few keys",               topic: Topic::Code,    block: [1.02, 0.32, 0.75], deep: 0.30, yaw: 0.60, tilt: 0.75, zoom_scale: 0.90 },
    Carving { id: ShapeId::Wallets,  name: "wallets",  what: "bifold, wave pockets",     topic: Topic::Leather, block: [0.98, 0.54, 0.64], deep: 0.60, yaw: 0.30, tilt: 0.36, zoom_scale: 0.88 },
    Carving { id: ShapeId::Song,     name: "song",     what: "film reel",                topic: Topic::Film,    block: [0.97, 0.97, 0.12], deep: 0.26, yaw: 0.40, tilt: 0.36, zoom_scale: 0.94 },
    Carving { id: ShapeId::Tools,    name: "tools",    what: "a gear",                   topic: Topic::Code,    block: [0.92, 0.92, 0.20], deep: 0.30, yaw: 0.40, tilt: 0.36, zoom_scale: 0.94 },
];

#[inline]
fn hypot2(a: f64, b: f64) -> f64 {
    (a * a + b * b).sqrt()
}

#[inline]
fn hypot3(a: f64, b: f64, c: f64) -> f64 {
    (a * a + b * b + c * c).sqrt()
}

#[inline]
fn sdf_box(x: f64, y: f64, z: f64, a: f64, b: f64, c: f64, r: f64) -> f64 {
    let p = x.abs() - a + r;
    let q = y.abs() - b + r;
    let s = z.abs() - c + r;
    hypot3(p.max(0.0), q.max(0.0), s.max(0.0)) + p.max(q).max(s).min(0.0) - r
}

#[inline]
fn sdf_cap(x: f64, y: f64, z: f64, a: [f64; 3], b: [f64; 3], r: f64) -> f64 {
    let (u, v, w) = (x - a[0], y - a[1], z - a[2]);
    let (p, q, s) = (b[0] - a[0], b[1] - a[1], b[2] - a[2]);
    let h = ((u * p + v * q + w * s) / (p * p + q * q + s * s)).clamp(0.0, 1.0);
    hypot3(u - p * h, v - q * h, w - s * h) - r
}

#[inline]
fn sdf_link(x: f64, y: f64, z: f64) -> f64 {
    (hypot2(x, (y.abs() - 0.22).max(0.0)) - 0.27).abs().max(z.abs()) - 0.09
}

const LOBBY_N: [[f64; 3]; 7] = [
    [0.0, 0.1, 0.0],
    [0.8, 0.5, 0.2],
    [-0.7, 0.6, 0.4],
    [0.6, -0.6, -0.4],
    [-0.8, -0.4, -0.2],
    [0.0, 0.85, -0.5],
    [-0.1, -0.8, 0.5],
];
const LOBBY_E: [[usize; 2]; 10] = [
    [0, 1], [0, 2], [0, 3], [0, 4], [1, 5],
    [2, 5], [3, 6], [4, 6], [1, 3], [2, 4],
];

#[inline]
fn eval_shape(shape: ShapeId, x: f64, y: f64, z: f64, low_res: bool) -> (f64, u8) {
    match shape {
        ShapeId::Cage => {
            let f = sdf_box(x, y, z, 0.5, 1.15, 0.5, 0.02)
                .max(-sdf_box(x, y, z, 0.33, 0.92, 2.0, 0.0))
                .max(-sdf_box(x, y, z, 2.0, 0.92, 0.33, 0.0));
            let b = hypot3(x, y + 0.5, z) - 0.37;
            (f.min(b), if b < f { 2 } else { 1 })
        }
        ShapeId::Chain => {
            let a = sdf_link(x, y - 0.72, z).min(sdf_link(x, y + 0.72, z));
            let b = sdf_link(z, y, x);
            (a.min(b), if b < a { 2 } else { 1 })
        }
        ShapeId::Whale => {
            let t = ((x + 1.0) * 0.5).clamp(0.0, 1.0);
            let v = y + 0.12 - 0.62 * t * t * t;
            let r = 0.44 * (t * 7.0 + 0.12).sqrt().min(1.0) * (1.0 - t).powf(0.75) + 0.045;
            let az = z.abs();
            let b = ((hypot2(v, z) - r) * 0.62).max(x.abs() - 1.0);
            let f = sdf_box(x - 0.98 - 0.42 * az, v, z, 0.13, 0.045, 0.52, 0.04) * 0.8;
            let g = sdf_box(
                x + 0.3 - 0.4 * (az - 0.4),
                v + 0.22 + 0.5 * (az - 0.4),
                az - 0.52,
                0.14,
                0.045,
                0.26,
                0.04,
            ) * 0.8;
            let m = if ((v + 0.12).abs() < 0.022 && x < -0.45) || hypot2(x + 0.42, v + 0.02) < 0.05 {
                2
            } else {
                1
            };
            (b.min(f).min(g), m)
        }
        ShapeId::Airpods => {
            let b = sdf_box(x, y, z, 0.85, 0.74, 0.4, 0.3);
            let g = hypot2(hypot2(x + 1.06, y - 0.2) - 0.17, z) - 0.05;
            let s = hypot3(x - 0.05, y + 0.02, (z - 0.4) * 1.6) - 0.13;
            let d = b.min(g).min(s);
            let m = if d == g
                || d == s
                || (y - 0.27).abs() < 0.03
                || (z.abs() < 0.05 && (y.atan2(x) * 22.0).sin() > 0.0)
            {
                2
            } else {
                1
            };
            (d, m)
        }
        ShapeId::Wallets => {
            let a = x.abs();
            let u = a * 0.86 + z * 0.5;
            let w = -a * 0.5 + z * 0.86;
            let d = sdf_box(u - 0.5, y, w, 0.52, 0.5, 0.06, 0.04);
            let wave = 0.05 * (u * 11.0).sin();
            let pocket = w > 0.0
                && ((y - 0.22 - wave).abs() < 0.035
                    || (y + 0.02 - wave).abs() < 0.035
                    || (y + 0.26 - wave).abs() < 0.035);
            (d, if pocket { 2 } else { 1 })
        }
        ShapeId::Belts => {
            let r = hypot2(x, z);
            let s = (r - 0.3) / 0.18 - z.atan2(x) / std::f64::consts::TAU;
            let c = (s - s.round()) * 0.18;
            let b = (c.abs() - 0.05)
                .max(y.abs() - 0.24)
                .max(r - 0.92)
                .max(0.26 - r)
                * 0.6;
            let k = sdf_box(x - 0.98, y, z, 0.05, 0.34, 0.3, 0.03)
                .max(-sdf_box(x - 0.98, y, z, 1.0, 0.22, 0.18, 0.0));
            (b.min(k), if k < b { 2 } else { 1 })
        }
        ShapeId::Lobbying => {
            let mut d = 9.0_f64;
            let mut m = 1_u8;
            let edge_r = if low_res { 0.048 } else { 0.025 };
            for &[a, b] in &LOBBY_E {
                d = d.min(sdf_cap(x, y, z, LOBBY_N[a], LOBBY_N[b], edge_r));
            }
            for (i, n) in LOBBY_N.iter().enumerate() {
                let rad = if i == 0 { 0.25 } else { 0.15 };
                let s = hypot3(x - n[0], y - n[1], z - n[2]) - rad;
                if s < d {
                    d = s;
                    m = if i == 0 { 2 } else { 1 };
                }
            }
            (d, m)
        }
        ShapeId::Rice => {
            let i = ((x / 0.46 - 0.5).round() + 0.5).clamp(-1.5, 1.5);
            let k = (z / 0.44).round().clamp(-1.0, 1.0);
            let a = sdf_box(x - i * 0.46, y - 0.14, z - k * 0.44, 0.19, 0.14, 0.18, 0.06);
            let b = sdf_box(x, y + 0.08, z, 1.0, 0.07, 0.72, 0.04);
            let m = if a < b && (i - 0.5).abs() < 1e-6 && k.abs() < 1e-6 {
                2
            } else {
                1
            };
            (a.min(b), m)
        }
        ShapeId::Tools => {
            let r = hypot2(x, y);
            let t = if (y.atan2(x) * 9.0).cos() > 0.0 { 0.88 } else { 0.70 };
            let d = (r - t).max(z.abs() - 0.17).max(0.22 - r) * 0.6;
            (d, if r < 0.42 { 2 } else { 1 })
        }
        ShapeId::Song => {
            let r = hypot2(x, y);
            let a = y.atan2(x) / std::f64::consts::TAU * 5.0;
            let q = (a - a.round()) * std::f64::consts::TAU / 5.0;
            let h = 0.23 - hypot2(r * q.cos() - 0.55, r * q.sin());
            let d = (r - 0.95).max(z.abs() - 0.09).max(h).max(0.07 - r);
            (d, if r < 0.22 { 2 } else { 1 })
        }
    }
}

#[inline]
fn noise3(a: f64, b: f64, c: f64) -> f64 {
    let n = (a * 127.1 + b * 311.7 + c * 74.7).sin() * 43758.5;
    n - n.floor()
}

fn fit_carving(carving: &Carving) -> f64 {
    let b = carving.block;
    let h = hypot2(b[0], b[2]);
    (h / 1.02).max(b[1] * 0.95 + h * 0.36) * 1.03 * carving.zoom_scale
}

struct Chip {
    x: f64,
    y: f64,
    v: f64,
    h: f64,
    c: char,
}

struct Rng(u64);
impl Rng {
    fn new(seed: u64) -> Self {
        Self(seed | 1)
    }
    fn next_f64(&mut self) -> f64 {
        let mut x = self.0;
        x ^= x << 13;
        x ^= x >> 7;
        x ^= x << 17;
        self.0 = x;
        ((x >> 11) as f64) / ((1u64 << 53) as f64)
    }
}

struct Canvas {
    cols: usize,
    rows: usize,
    chars: Vec<u8>,
    layers: Vec<u8>,
}

impl Canvas {
    fn new(cols: usize, rows: usize) -> Self {
        Self {
            cols,
            rows,
            chars: vec![b' '; cols * rows],
            layers: vec![0; cols * rows],
        }
    }

    fn render(
        &mut self,
        carving: &Carving,
        yaw: f64,
        frame: f64,
        light: bool,
        chips: &HashMap<usize, char>,
    ) {
        let c = self.cols;
        let r = self.rows;
        let zoom = fit_carving(carving);
        let pitch = carving.tilt;
        let (cy, sy) = (yaw.cos(), yaw.sin());
        let (cp, sp) = (pitch.cos(), pitch.sin());
        let rv = [cy, 0.0, -sy];
        let uv = [-sy * sp, cp, -cy * sp];
        let fv = [-sy * cp, -sp, -cy * cp];
        let lv = [
            -0.52 * rv[0] + 0.62 * uv[0] - 0.59 * fv[0],
            -0.52 * rv[1] + 0.62 * uv[1] - 0.59 * fv[1],
            -0.52 * rv[2] + 0.62 * uv[2] - 0.59 * fv[2],
        ];
        let done = frame >= END_FRAME;
        let p = (frame / END_FRAME).clamp(0.0, 1.0);
        let k = if done {
            0.0
        } else {
            carving.deep * (1.0 - p).powf(2.1) + 0.004
        };
        let block = if done { None } else { Some(carving.block) };
        let half_c = c as f64 * 0.5;
        let half_r = r as f64 * 0.5;
        let low_res = r < 24;

        let eval = |x: f64, y: f64, z: f64| -> (f64, u8, bool) {
            let (t, m) = eval_shape(carving.id, x, y, z, low_res);
            if let Some(blk) = block {
                let n = noise3((x * 8.0).floor(), (y * 8.0).floor(), (z * 8.0).floor());
                let w = sdf_box(x, y, z, blk[0], blk[1], blk[2], 0.0)
                    .max(t - k - n * (k * 0.5).min(0.1));
                let rough = w < t - 0.004 || t > 0.03;
                (t.min(w), m, rough)
            } else {
                (t, m, false)
            }
        };

        for j in 0..r {
            let v = -((j as f64 + 0.5 - half_r) / half_r) * zoom;
            let row_off = j * c;
            for i in 0..c {
                let h = ((i as f64 + 0.5 - half_c) * CELL_ASPECT / half_r) * zoom;
                let ox = rv[0] * h + uv[0] * v - fv[0] * 3.0;
                let oy = rv[1] * h + uv[1] * v - fv[1] * 3.0;
                let oz = rv[2] * h + uv[2] * v - fv[2] * 3.0;
                let mut t = 1.0_f64;
                let mut hit = false;
                let mut mat = 1_u8;
                let mut rough = false;
                for _ in 0..56 {
                    if t >= 5.0 {
                        break;
                    }
                    let (q, m, rg) = eval(ox + fv[0] * t, oy + fv[1] * t, oz + fv[2] * t);
                    if q < 0.012 {
                        hit = true;
                        mat = m;
                        rough = rg;
                        break;
                    }
                    t += (q * 0.8).max(0.012);
                }
                let idx = row_off + i;
                if hit {
                    let x = ox + fv[0] * t;
                    let y = oy + fv[1] * t;
                    let z = oz + fv[2] * t;
                    let e = 0.02;
                    let a = eval(x + e, y - e, z - e).0;
                    let b = eval(x - e, y - e, z + e).0;
                    let cc = eval(x - e, y + e, z - e).0;
                    let g = eval(x + e, y + e, z + e).0;
                    let nx = a - b - cc + g;
                    let ny = -a - b + cc + g;
                    let nz = -a + b - cc + g;
                    let mag = hypot3(nx, ny, nz).max(1e-9);
                    let mut s = 0.2 + 0.85 * ((nx * lv[0] + ny * lv[1] + nz * lv[2]) / mag).max(0.0);
                    s += 0.09 * (hypot2(x * 1.1 + 0.3, z - 0.2) * 30.0 + y * 1.7 + (y * 5.0).sin() * 0.8).sin();
                    if light {
                        s = 1.12 - s;
                    }
                    let ri = (s * 9.0).round().clamp(1.0, 9.0) as usize;
                    self.chars[idx] = RAMP[ri];
                    self.layers[idx] = if rough { 0 } else { mat };
                } else if let Some(&ch) = chips.get(&idx) {
                    self.chars[idx] = ch as u8;
                    self.layers[idx] = 0;
                } else {
                    self.chars[idx] = b' ';
                    self.layers[idx] = 255;
                }
            }
        }
    }

    fn write_row(&self, row: usize, out: &mut String, l0: Rgb, l1: Rgb, l2: Rgb) {
        let start = row * self.cols;
        let mut cur_layer: u8 = 255;
        for i in 0..self.cols {
            let ch = self.chars[start + i];
            let l = self.layers[start + i];
            if ch == b' ' {
                out.push(' ');
            } else {
                if l != cur_layer {
                    match l {
                        0 => l0.write_fg(out),
                        1 => l1.write_fg(out),
                        _ => l2.write_fg(out),
                    }
                    cur_layer = l;
                }
                out.push(ch as char);
            }
        }
        if cur_layer != 255 {
            out.push_str("\x1b[0m");
        }
    }
}

// ---------- Native macOS System Info (<0.2 ms, zero subprocesses) ----------

struct SysInfo {
    user: String,
    host: String,
    os: String,
    chip: String,
    shell: String,
    uptime: String,
    memory_short: String,
    theme: String,
}

fn sysctl_str(name: &str) -> Option<String> {
    let cname = CString::new(name).ok()?;
    let mut len: usize = 0;
    unsafe {
        if sysctlbyname(cname.as_ptr(), std::ptr::null_mut(), &mut len, std::ptr::null(), 0) != 0 || len == 0 {
            return None;
        }
        let mut buf = vec![0u8; len];
        if sysctlbyname(cname.as_ptr(), buf.as_mut_ptr() as *mut c_void, &mut len, std::ptr::null(), 0) != 0 {
            return None;
        }
        if let Some(pos) = buf.iter().position(|&b| b == 0) {
            buf.truncate(pos);
        }
        String::from_utf8(buf).ok()
    }
}

fn sysctl_u64(name: &str) -> Option<u64> {
    let cname = CString::new(name).ok()?;
    let mut val: u64 = 0;
    let mut len = std::mem::size_of::<u64>();
    unsafe {
        if sysctlbyname(
            cname.as_ptr(),
            &mut val as *mut u64 as *mut c_void,
            &mut len,
            std::ptr::null(),
            0,
        ) == 0
        {
            Some(val)
        } else {
            None
        }
    }
}

fn get_hostname() -> String {
    let mut buf = [0u8; 256];
    let ok = unsafe { gethostname(buf.as_mut_ptr() as *mut c_char, buf.len()) };
    if ok == 0 {
        let s = unsafe { CStr::from_ptr(buf.as_ptr() as *const c_char) }
            .to_string_lossy()
            .into_owned();
        let trimmed = s.strip_suffix(".local").unwrap_or(&s);
        if !trimmed.is_empty() {
            return trimmed.to_string();
        }
    }
    "mac".to_string()
}

fn get_macos_version() -> String {
    let arch = env::consts::ARCH;
    let arch_short = if arch == "aarch64" { "arm64" } else { arch };
    if let Ok(plist) = fs::read_to_string("/System/Library/CoreServices/SystemVersion.plist") {
        if let Some(kpos) = plist.find("<key>ProductVersion</key>") {
            let rest = &plist[kpos..];
            if let Some(spos) = rest.find("<string>") {
                let val_start = &rest[spos + 8..];
                if let Some(epos) = val_start.find("</string>") {
                    return format!("macOS {} {}", &val_start[..epos], arch_short);
                }
            }
        }
    }
    format!("macOS {}", arch_short)
}

fn get_uptime() -> String {
    let cname = CString::new("kern.boottime").unwrap();
    let mut tv = Timeval { tv_sec: 0, tv_usec: 0 };
    let mut len = std::mem::size_of::<Timeval>();
    let ok = unsafe {
        sysctlbyname(
            cname.as_ptr(),
            &mut tv as *mut Timeval as *mut c_void,
            &mut len,
            std::ptr::null(),
            0,
        )
    };
    if ok != 0 || tv.tv_sec <= 0 {
        return "—".to_string();
    }
    let now = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|d| d.as_secs() as i64)
        .unwrap_or(tv.tv_sec);
    let secs = (now - tv.tv_sec).max(0) as u64;
    let days = secs / 86400;
    let hours = (secs % 86400) / 3600;
    let mins = (secs % 3600) / 60;
    if days > 0 {
        format!("{}d {}h {}m", days, hours, mins)
    } else if hours > 0 {
        format!("{}h {}m", hours, mins)
    } else {
        format!("{}m", mins)
    }
}

fn get_memory_short() -> String {
    let total = match sysctl_u64("hw.memsize") {
        Some(v) if v > 0 => v,
        _ => return "—".to_string(),
    };
    let host = unsafe { mach_host_self() };
    let mut page_size: usize = 16384;
    let mut vm = VmStatistics64::default();
    let mut count = HOST_VM_INFO64_COUNT;
    let ok = unsafe {
        let _ = host_page_size(host, &mut page_size);
        host_statistics64(
            host,
            HOST_VM_INFO64,
            &mut vm as *mut VmStatistics64 as *mut c_void,
            &mut count,
        )
    };
    let total_gib = total as f64 / (1024.0 * 1024.0 * 1024.0);
    if ok != 0 {
        return format!("{:.0} GiB", total_gib);
    }
    let used_pages = (vm.internal_page_count as u64)
        .saturating_sub(vm.purgeable_count as u64)
        .saturating_add(vm.wire_count as u64)
        .saturating_add(vm.compressor_page_count as u64);
    let used_bytes = used_pages.saturating_mul(page_size as u64);
    let used_gib = used_bytes as f64 / (1024.0 * 1024.0 * 1024.0);
    format!("{:.1} / {:.0} GiB", used_gib, total_gib)
}

fn gather_sysinfo(theme: &Theme) -> SysInfo {
    let user = env::var("USER").unwrap_or_else(|_| "user".to_string());
    let host = get_hostname();
    let chip = sysctl_str("machdep.cpu.brand_string").unwrap_or_else(|| "Apple Silicon".to_string());
    let shell_ver = env::var("ZSH_VERSION").unwrap_or_default();
    let shell = if shell_ver.is_empty() {
        "zsh".to_string()
    } else {
        format!("zsh {}", shell_ver)
    };
    SysInfo {
        user,
        host,
        os: get_macos_version(),
        chip,
        shell,
        uptime: get_uptime(),
        memory_short: get_memory_short(),
        theme: theme.label.clone(),
    }
}

// ---------- Layout B: Website-Mirror Split (Info Left, Big Carving Right) ----------

#[derive(Clone, Copy, PartialEq, Eq)]
enum Tier {
    Wide,    // Full 2-col spec grid on left + big 56x21 carving on right (>= 100 cols)
    Medium,  // Compact 1-col spec list on left + carving on right (72..99 cols)
    Compact, // Stacked centered carving + tight caption footer (44..71 cols, e.g. half-screen split)
}

struct Layout {
    tier: Tier,
    term_cols: usize,
    top_pad: usize,
    left_pad: usize,
    left_w: usize,
    art_col: usize, // 0-indexed column where art stage starts
    art_cols: usize,
    art_rows: usize,
    info_top: usize,    // 0-indexed row (relative to stage top 0) where info lines start
    title_row: usize,   // 1-indexed screen row of user@host
    caption_row: usize, // 1-indexed screen row of "<name> · <what>"
    bar_row: usize,     // 1-indexed screen row of progress bar
    bar_col: usize,     // 1-indexed screen col of progress bar & caption
    bar_len: usize,
    caption_max: usize,
}

fn compute_layout(term_cols: usize, term_rows: usize) -> Option<Layout> {
    if term_cols < 44 || term_rows < 18 {
        return None;
    }
    if term_cols >= 100 && term_rows >= 24 {
        let top_pad: usize = 1;
        let art_rows: usize = if term_rows >= 36 {
            21
        } else if term_rows >= 28 {
            18
        } else {
            16
        };
        let left_pad = 4;
        let right_pad = 4;
        let left_w = 50;
        let avail_art = term_cols.saturating_sub(left_pad + left_w + right_pad + 6);
        let art_cols = avail_art.clamp(42, 58);
        let art_col = term_cols.saturating_sub(right_pad + art_cols);
        // 10 info lines vertically centered inside art_rows
        let info_h = 10;
        let info_top = art_rows.saturating_sub(info_h) / 2;
        Some(Layout {
            tier: Tier::Wide,
            term_cols,
            top_pad,
            left_pad,
            left_w,
            art_col,
            art_cols,
            art_rows,
            info_top,
            title_row: top_pad + info_top + 1,
            caption_row: top_pad + info_top + 6 + 1,
            bar_row: top_pad + info_top + 7 + 1,
            bar_col: left_pad + 1,
            bar_len: BAR_LEN,
            caption_max: left_w,
        })
    } else if term_cols >= 72 && term_rows >= 20 {
        let top_pad: usize = 1;
        let art_rows: usize = if term_rows >= 28 { 17 } else { 15 };
        let left_pad = 2;
        let right_pad = 2;
        let left_w = 34;
        let avail_art = term_cols.saturating_sub(left_pad + left_w + right_pad + 3);
        let art_cols = avail_art.clamp(30, 46);
        let art_col = term_cols.saturating_sub(right_pad + art_cols);
        let info_h = 11;
        let info_top = art_rows.saturating_sub(info_h) / 2;
        Some(Layout {
            tier: Tier::Medium,
            term_cols,
            top_pad,
            left_pad,
            left_w,
            art_col,
            art_cols,
            art_rows,
            info_top,
            title_row: top_pad + info_top + 1,
            caption_row: top_pad + info_top + 7 + 1,
            bar_row: top_pad + info_top + 8 + 1,
            bar_col: left_pad + 1,
            bar_len: 18,
            caption_max: left_w,
        })
    } else {
        // Compact stacked layout (great for half-screen 66-col OmniWM splits!)
        let top_pad = 1;
        let art_rows = if term_rows >= 30 { 16 } else { 13 };
        let art_cols = (term_cols.saturating_sub(4)).min(48);
        let art_col = (term_cols.saturating_sub(art_cols)) / 2;
        let left_pad = 2;
        let caption_max = term_cols.saturating_sub(4);
        let bar_len = caption_max.saturating_sub(14).clamp(12, 24);
        Some(Layout {
            tier: Tier::Compact,
            term_cols,
            top_pad,
            left_pad,
            left_w: caption_max,
            art_col,
            art_cols,
            art_rows,
            info_top: 0,
            title_row: top_pad + art_rows + 2,
            caption_row: top_pad + art_rows + 3,
            bar_row: top_pad + art_rows + 4,
            bar_col: left_pad + 1,
            bar_len,
            caption_max,
        })
    }
}

fn truncate_chars(s: &str, max_len: usize) -> String {
    if s.chars().count() <= max_len {
        s.to_string()
    } else if max_len <= 1 {
        String::new()
    } else {
        let mut out: String = s.chars().take(max_len - 1).collect();
        out.push('…');
        out
    }
}

fn format_caption_line(carving: &Carving, theme: &Theme, max_w: usize) -> (String, usize) {
    let accent = theme.topic_accent(carving.topic);
    let plain = format!("{} · {}", carving.name, carving.what);
    let trunc = truncate_chars(&plain, max_w);
    let vis_len = trunc.chars().count();
    let mut s = String::new();
    let name_len = carving.name.chars().count();
    if vis_len >= name_len {
        accent.write_fg(&mut s);
        s.push_str(carving.name);
        theme.subtext0.write_fg(&mut s);
        let rest: String = trunc.chars().skip(name_len).collect();
        s.push_str(&rest);
    } else {
        accent.write_fg(&mut s);
        s.push_str(&trunc);
    }
    s.push_str("\x1b[0m");
    (s, vis_len)
}

fn format_bar_line(carving: &Carving, frame: f64, theme: &Theme, bar_len: usize) -> (String, usize) {
    let accent = theme.topic_accent(carving.topic);
    let p = (frame / END_FRAME).clamp(0.0, 1.0);
    let filled = ((p * bar_len as f64).round() as usize).min(bar_len);
    let empty = bar_len - filled;
    let mut s = String::new();
    if filled > 0 {
        accent.write_fg(&mut s);
        for _ in 0..filled {
            s.push('━');
        }
    }
    if empty > 0 {
        theme.surface1.write_fg(&mut s);
        for _ in 0..empty {
            s.push('─');
        }
    }
    s.push_str("  ");
    let suffix = if frame >= END_FRAME {
        accent.write_fg(&mut s);
        "carved     ".to_string()
    } else {
        theme.overlay1.write_fg(&mut s);
        format!("{:04} / {:04}", frame as usize, END_FRAME as usize)
    };
    let vis_len = bar_len + 2 + suffix.chars().count();
    s.push_str(&suffix);
    s.push_str("\x1b[0m");
    (s, vis_len)
}

fn format_dots_line(theme: &Theme, wide_spacing: bool) -> (String, usize) {
    let mut s = String::new();
    let sep = if wide_spacing { "  " } else { " " };
    let dots = theme.palette_dots();
    for (idx, c) in dots.iter().enumerate() {
        if idx > 0 {
            s.push_str(sep);
        }
        c.write_fg(&mut s);
        s.push('●');
    }
    s.push_str("\x1b[0m");
    let vis_len = dots.len() + (dots.len() - 1) * sep.len();
    (s, vis_len)
}

fn build_left_lines(
    info: &SysInfo,
    theme: &Theme,
    carving: &Carving,
    frame: f64,
    layout: &Layout,
) -> Vec<(String, usize)> {
    let accent = theme.topic_accent(carving.topic);
    let mut lines: Vec<(String, usize)> = Vec::new();

    // Title line: bold user@host with accent @
    let title_line = || -> (String, usize) {
        let mut s = String::new();
        let host_t = truncate_chars(&info.host, layout.left_w.saturating_sub(info.user.len() + 1));
        let vis = info.user.chars().count() + 1 + host_t.chars().count();
        s.push_str("\x1b[1m");
        theme.text.write_fg(&mut s);
        s.push_str(&info.user);
        accent.write_fg(&mut s);
        s.push('@');
        theme.text.write_fg(&mut s);
        s.push_str(&host_t);
        s.push_str("\x1b[0m");
        (s, vis)
    };

    match layout.tier {
        Tier::Wide => {
            // 0: user@host
            lines.push(title_line());

            // 1: os · chip subtitle
            {
                let sub = truncate_chars(&format!("{} · {}", info.os, info.chip), layout.left_w);
                let vis = sub.chars().count();
                let mut s = String::new();
                theme.subtext0.write_fg(&mut s);
                s.push_str(&sub);
                s.push_str("\x1b[0m");
                lines.push((s, vis));
            }

            // 2: spacer
            lines.push((String::new(), 0));

            // 3: shell + uptime (2-column spec grid)
            {
                let c1 = truncate_chars(&info.shell, 14);
                let c2 = truncate_chars(&info.uptime, 16);
                let mut s = String::new();
                theme.overlay1.write_fg(&mut s);
                s.push_str("shell   ");
                theme.text.write_fg(&mut s);
                s.push_str(&format!("{:<16}", c1));
                theme.overlay1.write_fg(&mut s);
                s.push_str("uptime  ");
                theme.text.write_fg(&mut s);
                s.push_str(&c2);
                s.push_str("\x1b[0m");
                let vis = 8 + 16 + 8 + c2.chars().count();
                lines.push((s, vis));
            }

            // 4: memory + theme (2-column spec grid)
            {
                let c1 = truncate_chars(&info.memory_short, 15);
                let c2 = truncate_chars(&info.theme, 18);
                let mut s = String::new();
                theme.overlay1.write_fg(&mut s);
                s.push_str("memory  ");
                theme.text.write_fg(&mut s);
                s.push_str(&format!("{:<16}", c1));
                theme.overlay1.write_fg(&mut s);
                s.push_str("theme   ");
                theme.subtext0.write_fg(&mut s);
                s.push_str(&c2);
                s.push_str("\x1b[0m");
                let vis = 8 + 16 + 8 + c2.chars().count();
                lines.push((s, vis));
            }

            // 5: spacer
            lines.push((String::new(), 0));

            // 6: live carving caption
            lines.push(format_caption_line(carving, theme, layout.caption_max));

            // 7: live progress bar
            lines.push(format_bar_line(carving, frame, theme, layout.bar_len));

            // 8: spacer
            lines.push((String::new(), 0));

            // 9: palette dots
            lines.push(format_dots_line(theme, true));
        }
        Tier::Medium => {
            lines.push(title_line());
            {
                let sub = truncate_chars(&format!("{} · {}", info.os, info.chip), layout.left_w);
                let vis = sub.chars().count();
                let mut s = String::new();
                theme.subtext0.write_fg(&mut s);
                s.push_str(&sub);
                s.push_str("\x1b[0m");
                lines.push((s, vis));
            }
            lines.push((String::new(), 0));
            let val_max = layout.left_w.saturating_sub(8);
            for (k, v, col) in [
                ("shell", info.shell.as_str(), theme.text),
                ("uptime", info.uptime.as_str(), theme.text),
                ("memory", info.memory_short.as_str(), theme.text),
            ] {
                let vt = truncate_chars(v, val_max);
                let vis = 8 + vt.chars().count();
                let mut s = String::new();
                theme.overlay1.write_fg(&mut s);
                s.push_str(&format!("{:<8}", k));
                col.write_fg(&mut s);
                s.push_str(&vt);
                s.push_str("\x1b[0m");
                lines.push((s, vis));
            }
            lines.push((String::new(), 0));
            lines.push(format_caption_line(carving, theme, layout.caption_max));
            lines.push(format_bar_line(carving, frame, theme, layout.bar_len));
            lines.push((String::new(), 0));
            lines.push(format_dots_line(theme, false));
        }
        Tier::Compact => {
            // Built inline below the stacked sculpture in run_first
        }
    }

    lines
}

// ---------- Simulation State ----------

struct Sim {
    index: usize,
    frame: f64,
    yaw: f64,
    hold: f64,
    chips: Vec<Chip>,
    rng: Rng,
}

impl Sim {
    fn new(index: usize, start_frame: f64, seed: u64) -> Self {
        let idx = index % HERO.len();
        Self {
            index: idx,
            frame: start_frame,
            yaw: HERO[idx].yaw,
            hold: 0.0,
            chips: Vec::new(),
            rng: Rng::new(seed),
        }
    }

    fn carving(&self) -> &'static Carving {
        &HERO[self.index]
    }

    fn pick(&mut self, next_idx: usize, start_frame: f64) {
        self.index = next_idx % HERO.len();
        self.yaw = HERO[self.index].yaw;
        self.frame = start_frame;
        self.hold = 0.0;
        self.chips.clear();
    }

    fn step(&mut self, dt: f64, cols: usize, rows: usize) {
        self.yaw += dt * 0.45;
        if self.frame < END_FRAME {
            self.frame = (self.frame + dt * 95.0).min(END_FRAME);
            if self.rng.next_f64() < 0.72 {
                let cidx = (self.rng.next_f64() * 5.0) as usize;
                self.chips.push(Chip {
                    x: cols as f64 * (0.30 + self.rng.next_f64() * 0.40),
                    y: rows as f64 * (0.35 + self.rng.next_f64() * 0.30),
                    v: 0.0,
                    h: (self.rng.next_f64() - 0.5) * 0.18 * cols as f64,
                    c: CHIPS_CHARS[cidx.min(4)],
                });
            }
        } else {
            self.hold += dt;
            if self.hold > 7.0 {
                self.pick(self.index + 1, 0.0);
                return;
            }
        }
        let max_y = (rows as f64) - 1.0;
        for ch in &mut self.chips {
            if ch.y >= max_y - 0.2 {
                continue;
            }
            ch.v += dt * 0.92 * rows as f64;
            ch.y = (ch.y + ch.v * dt).min(max_y);
            ch.x += ch.h * dt;
        }
        let c_lim = cols as f64;
        self.chips.retain(|ch| ch.x > 0.0 && ch.x < c_lim);
        if self.chips.len() > 90 {
            let drop_n = self.chips.len() - 90;
            self.chips.drain(0..drop_n);
        }
    }

    fn chip_map(&self, cols: usize, rows: usize) -> HashMap<usize, char> {
        let mut map = HashMap::with_capacity(self.chips.len());
        for ch in &self.chips {
            let xi = ch.x.floor() as isize;
            let yi = ch.y.floor() as isize;
            if xi >= 0 && xi < cols as isize && yi >= 0 && yi < rows as isize {
                map.insert(yi as usize * cols + xi as usize, ch.c);
            }
        }
        map
    }
}

// ---------- Modes ----------

fn write_divider(out: &mut String, term_cols: usize, theme: &Theme) {
    let div_col = theme.surface1.mix(theme.base, 0.65);
    let pad = 2;
    let width = term_cols.saturating_sub(pad * 2);
    for _ in 0..pad {
        out.push(' ');
    }
    div_col.write_fg(out);
    for _ in 0..width {
        out.push('─');
    }
    out.push_str("\x1b[0m\n");
}

fn run_first(index: usize, term_cols: usize, term_rows: usize, start_frame: f64) {
    let layout = match compute_layout(term_cols, term_rows) {
        Some(l) => l,
        None => return,
    };
    let theme = load_theme();
    let info = gather_sysinfo(&theme);
    let sim = Sim::new(index, start_frame, 0x9e37_79b9_7f4a_7c15);
    let carving = sim.carving();
    let accent = theme.topic_accent(carving.topic);
    let l0 = accent.mix(theme.base, 0.66);
    let l1 = theme.text;
    let l2 = accent;

    let mut canvas = Canvas::new(layout.art_cols, layout.art_rows);
    let empty_chips = HashMap::new();
    canvas.render(carving, sim.yaw, sim.frame, !theme.dark, &empty_chips);

    let mut out = String::with_capacity(layout.art_rows * 240);
    for _ in 0..layout.top_pad {
        out.push('\n');
    }

    match layout.tier {
        Tier::Wide | Tier::Medium => {
            let left_lines = build_left_lines(&info, &theme, carving, sim.frame, &layout);
            let left_pad_s = " ".repeat(layout.left_pad);
            for row in 0..layout.art_rows {
                let mut cur_col = 0;
                if row >= layout.info_top {
                    let ii = row - layout.info_top;
                    if ii < left_lines.len() && left_lines[ii].1 > 0 {
                        out.push_str(&left_pad_s);
                        out.push_str(&left_lines[ii].0);
                        cur_col = layout.left_pad + left_lines[ii].1;
                    }
                }
                if layout.art_col > cur_col {
                    for _ in 0..(layout.art_col - cur_col) {
                        out.push(' ');
                    }
                }
                canvas.write_row(row, &mut out, l0, l1, l2);
                out.push('\n');
            }
            out.push('\n');
            write_divider(&mut out, layout.term_cols, &theme);
            out.push('\n');
        }
        Tier::Compact => {
            let art_pad_s = " ".repeat(layout.art_col);
            for row in 0..layout.art_rows {
                out.push_str(&art_pad_s);
                canvas.write_row(row, &mut out, l0, l1, l2);
                out.push('\n');
            }
            out.push('\n');
            let lpad = " ".repeat(layout.left_pad);
            // Title + short sysinfo
            {
                let mut s = String::new();
                s.push_str(&lpad);
                s.push_str("\x1b[1m");
                theme.text.write_fg(&mut s);
                s.push_str(&info.user);
                accent.write_fg(&mut s);
                s.push('@');
                theme.text.write_fg(&mut s);
                s.push_str(&info.host);
                s.push_str("\x1b[0m");
                let used = info.user.chars().count() + 1 + info.host.chars().count();
                let rem = layout.caption_max.saturating_sub(used);
                if rem > 10 {
                    let extra = truncate_chars(&format!(" · {} · {}", info.os, info.memory_short), rem);
                    theme.overlay1.write_fg(&mut s);
                    s.push_str(&extra);
                    s.push_str("\x1b[0m");
                }
                s.push('\n');
                out.push_str(&s);
            }
            // Caption
            let (cap_s, _) = format_caption_line(carving, &theme, layout.caption_max);
            out.push_str(&lpad);
            out.push_str(&cap_s);
            out.push('\n');
            // Progress bar
            let (bar_s, _) = format_bar_line(carving, sim.frame, &theme, layout.bar_len);
            out.push_str(&lpad);
            out.push_str(&bar_s);
            out.push('\n');
            // Palette dots
            let (dots_s, _) = format_dots_line(&theme, false);
            out.push_str(&lpad);
            out.push_str(&dots_s);
            out.push('\n');
            write_divider(&mut out, layout.term_cols, &theme);
            out.push('\n');
        }
    }

    let mut stdout = io::stdout().lock();
    let _ = stdout.write_all(out.as_bytes());
    let _ = stdout.flush();
}

fn run_stream(index: usize, term_cols: usize, term_rows: usize, fps: u32, max_secs: u64) {
    let layout = match compute_layout(term_cols, term_rows) {
        Some(l) => l,
        None => return,
    };
    let theme = load_theme();
    let seed = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|d| d.as_nanos() as u64)
        .unwrap_or(42);
    let mut sim = Sim::new(index, START_FRAME, seed);
    let mut canvas = Canvas::new(layout.art_cols, layout.art_rows);
    let frame_dur = Duration::from_millis((1000 / fps.max(1).min(30)) as u64);
    let start_time = Instant::now();
    let max_dur = Duration::from_secs(max_secs);
    let mut last_tick = Instant::now();
    let art_col_1 = layout.art_col + 1;
    let user_len = env::var("USER").map(|u| u.chars().count()).unwrap_or(4);
    let at_col_1 = layout.left_pad + user_len + 1;
    let mut last_shape_idx = sim.index;

    let mut out = String::with_capacity(layout.art_rows * 240);
    let mut stdout = io::stdout().lock();
    if writeln!(stdout, "{}", process::id()).is_err() || stdout.flush().is_err() {
        return;
    }

    while !STOP_FLAG.load(Ordering::Relaxed) {
        thread::sleep(frame_dur);
        if STOP_FLAG.load(Ordering::Relaxed) {
            break;
        }
        let now = Instant::now();
        let dt = now.duration_since(last_tick).as_secs_f64().min(0.2);
        last_tick = now;

        let settling = now.duration_since(start_time) >= max_dur && sim.frame >= END_FRAME;
        if !settling {
            sim.step(dt, layout.art_cols, layout.art_rows);
        }

        let carving = sim.carving();
        let accent = theme.topic_accent(carving.topic);
        let l0 = accent.mix(theme.base, 0.66);
        let l1 = theme.text;
        let l2 = accent;
        let chips = sim.chip_map(layout.art_cols, layout.art_rows);
        canvas.render(carving, sim.yaw, sim.frame, !theme.dark, &chips);

        out.clear();
        // Synchronized update + save cursor
        out.push_str("\x1b[?2026h\x1b7");

        // 1. Repaint sculpture stage
        for row in 0..layout.art_rows {
            use std::fmt::Write;
            let _ = write!(out, "\x1b[{};{}H", layout.top_pad + row + 1, art_col_1);
            canvas.write_row(row, &mut out, l0, l1, l2);
        }

        // 2. If sculpture cycled to next object, refresh @ accent and caption line
        if sim.index != last_shape_idx {
            use std::fmt::Write;
            last_shape_idx = sim.index;
            let _ = write!(out, "\x1b[{};{}H\x1b[1m", layout.title_row, at_col_1);
            accent.write_fg(&mut out);
            out.push('@');
            out.push_str("\x1b[0m");

            let (cap_s, vis) = format_caption_line(carving, &theme, layout.caption_max);
            let _ = write!(out, "\x1b[{};{}H{}", layout.caption_row, layout.bar_col, cap_s);
            let pad = layout.caption_max.saturating_sub(vis);
            for _ in 0..pad {
                out.push(' ');
            }
        }

        // 3. Repaint live progress bar
        {
            use std::fmt::Write;
            let (bar_s, _) = format_bar_line(carving, sim.frame, &theme, layout.bar_len);
            let _ = write!(out, "\x1b[{};{}H{}", layout.bar_row, layout.bar_col, bar_s);
        }

        // Restore cursor + end synchronized update + newline record delimiter
        out.push_str("\x1b[0m\x1b8\x1b[?2026l\n");

        if stdout.write_all(out.as_bytes()).is_err() || stdout.flush().is_err() {
            break;
        }
        if settling {
            break;
        }
    }
}

fn get_winsize() -> (usize, usize) {
    let mut ws = Winsize {
        ws_row: 0,
        ws_col: 0,
        ws_xpixel: 0,
        ws_ypixel: 0,
    };
    if unsafe { ioctl(STDOUT_FILENO, TIOCGWINSZ, &mut ws) } == 0 && ws.ws_col > 0 && ws.ws_row > 0 {
        return (ws.ws_col as usize, ws.ws_row as usize);
    }
    if let Ok(tty) = fs::File::open("/dev/tty") {
        use std::os::unix::io::AsRawFd;
        if unsafe { ioctl(tty.as_raw_fd(), TIOCGWINSZ, &mut ws) } == 0 && ws.ws_col > 0 && ws.ws_row > 0 {
            return (ws.ws_col as usize, ws.ws_row as usize);
        }
    }
    (80, 24)
}

struct RawGuard(Option<Termios>);

impl RawGuard {
    fn enter() -> Self {
        unsafe {
            if isatty(STDIN_FILENO) == 0 {
                return RawGuard(None);
            }
            let mut orig: Termios = std::mem::zeroed();
            if tcgetattr(STDIN_FILENO, &mut orig) != 0 {
                return RawGuard(None);
            }
            let mut raw = orig;
            raw.c_lflag &= !(ICANON | ECHO);
            raw.c_cc[VMIN] = 0;
            raw.c_cc[VTIME] = 0;
            if tcsetattr(STDIN_FILENO, TCSANOW, &raw) == 0 {
                RawGuard(Some(orig))
            } else {
                RawGuard(None)
            }
        }
    }
}

impl Drop for RawGuard {
    fn drop(&mut self) {
        if let Some(orig) = self.0 {
            unsafe {
                let _ = tcsetattr(STDIN_FILENO, TCSANOW, &orig);
            }
        }
    }
}

fn run_interactive(start_idx: usize, start_from_zero: bool) {
    let theme = load_theme();
    let _raw = RawGuard::enter();
    let seed = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|d| d.as_nanos() as u64)
        .unwrap_or(99);
    let mut sim = Sim::new(start_idx, if start_from_zero { 0.0 } else { START_FRAME }, seed);
    let mut paused = false;

    let mut stdout = io::stdout().lock();
    let _ = stdout.write_all(b"\x1b[?1049h\x1b[?25l\x1b[2J");
    let _ = stdout.flush();

    let mut stdin = io::stdin();
    let mut keybuf = [0u8; 8];
    let frame_dur = Duration::from_millis(60);
    let mut last_tick = Instant::now();
    let mut out = String::with_capacity(8192);

    while !STOP_FLAG.load(Ordering::Relaxed) {
        if let Ok(n) = stdin.read(&mut keybuf) {
            if n > 0 {
                let mut i = 0;
                while i < n {
                    match keybuf[i] {
                        b'q' | b'Q' | 3 => {
                            STOP_FLAG.store(true, Ordering::SeqCst);
                            break;
                        }
                        27 => {
                            if i + 2 < n && keybuf[i + 1] == b'[' {
                                match keybuf[i + 2] {
                                    b'C' => sim.pick(sim.index + 1, 0.0),
                                    b'D' => sim.pick(sim.index + HERO.len() - 1, 0.0),
                                    _ => {}
                                }
                                i += 3;
                                continue;
                            } else {
                                STOP_FLAG.store(true, Ordering::SeqCst);
                                break;
                            }
                        }
                        b'n' | b'N' | b' ' => sim.pick(sim.index + 1, 0.0),
                        b'p' | b'P' => sim.pick(sim.index + HERO.len() - 1, 0.0),
                        b'r' | b'R' => sim.pick(sim.index, 0.0),
                        b'h' | b'a' => sim.yaw -= 0.18,
                        b'l' | b'd' => sim.yaw += 0.18,
                        b'k' => paused = !paused,
                        _ => {}
                    }
                    i += 1;
                }
            }
        }
        if STOP_FLAG.load(Ordering::Relaxed) {
            break;
        }

        let (tw, th) = get_winsize();
        let art_rows = th.saturating_sub(3).max(8);
        let art_cols = tw.saturating_sub(4).min((art_rows as f64 * 2.1) as usize).max(16);
        let pad_x = (tw.saturating_sub(art_cols)) / 2;
        let pad_y = (th.saturating_sub(art_rows + 2)) / 2;

        let now = Instant::now();
        let dt = now.duration_since(last_tick).as_secs_f64().min(0.2);
        last_tick = now;
        if !paused {
            sim.step(dt, art_cols, art_rows);
        }

        let carving = sim.carving();
        let accent = theme.topic_accent(carving.topic);
        let l0 = accent.mix(theme.base, 0.66);
        let l1 = theme.text;
        let l2 = accent;
        let mut canvas = Canvas::new(art_cols, art_rows);
        let chips = sim.chip_map(art_cols, art_rows);
        canvas.render(carving, sim.yaw, sim.frame, !theme.dark, &chips);

        out.clear();
        out.push_str("\x1b[?2026h\x1b[H\x1b[2J");
        let left = " ".repeat(pad_x);
        for row in 0..art_rows {
            use std::fmt::Write;
            let _ = write!(out, "\x1b[{};1H{}", pad_y + row + 1, left);
            canvas.write_row(row, &mut out, l0, l1, l2);
        }
        {
            use std::fmt::Write;
            let _ = write!(out, "\x1b[{};3H", th);
            accent.write_fg(&mut out);
            let _ = write!(out, "{}", carving.name);
            theme.overlay1.write_fg(&mut out);
            let _ = write!(out, " — {}  ", carving.what);
            theme.subtext0.write_fg(&mut out);
            let _ = write!(out, "frame {:04}/{:04}", sim.frame as usize, END_FRAME as usize);
            let hint = "n/space next · r recarve · h/l turn · q quit";
            if tw > 58 {
                let col = tw.saturating_sub(hint.len() + 1);
                let _ = write!(out, "\x1b[{};{}H", th, col);
                theme.overlay1.write_fg(&mut out);
                out.push_str(hint);
            }
            out.push_str("\x1b[0m");
        }
        out.push_str("\x1b[?2026l");
        let _ = stdout.write_all(out.as_bytes());
        let _ = stdout.flush();

        thread::sleep(frame_dur);
    }

    let _ = stdout.write_all(b"\x1b[0m\x1b[?25h\x1b[?1049l");
    let _ = stdout.flush();
}

fn find_shape(name: &str) -> Option<usize> {
    let lower = name.to_ascii_lowercase();
    HERO.iter().position(|c| c.name == lower)
}

fn main() {
    unsafe {
        signal(SIGINT, handle_signal);
        signal(SIGTERM, handle_signal);
        signal(SIGPIPE, handle_signal);
    }

    let args: Vec<String> = env::args().skip(1).collect();
    let mut mode = "interactive";
    let mut index: Option<usize> = None;
    let mut cols: usize = 0;
    let mut rows: usize = 0;
    let mut fps: u32 = 15;
    let mut max_secs: u64 = 180;
    let mut from_zero = false;
    let mut start_frame: f64 = START_FRAME;

    let mut i = 0;
    while i < args.len() {
        match args[i].as_str() {
            "--first" => mode = "first",
            "--stream" => mode = "stream",
            "--list" | "-l" => {
                for (idx, c) in HERO.iter().enumerate() {
                    println!("{:>2}  {:<10} {}", idx, c.name, c.what);
                }
                return;
            }
            "--count" => {
                println!("{}", HERO.len());
                return;
            }
            "--index" => {
                i += 1;
                if let Some(v) = args.get(i).and_then(|s| s.parse::<usize>().ok()) {
                    index = Some(v % HERO.len());
                }
            }
            "--shape" => {
                i += 1;
                if let Some(name) = args.get(i) {
                    if let Some(idx) = find_shape(name) {
                        index = Some(idx);
                    } else {
                        eprintln!("unknown shape: {} (try --list)", name);
                        process::exit(1);
                    }
                }
            }
            "--cols" => {
                i += 1;
                if let Some(v) = args.get(i).and_then(|s| s.parse::<usize>().ok()) {
                    cols = v;
                }
            }
            "--rows" => {
                i += 1;
                if let Some(v) = args.get(i).and_then(|s| s.parse::<usize>().ok()) {
                    rows = v;
                }
            }
            "--fps" => {
                i += 1;
                if let Some(v) = args.get(i).and_then(|s| s.parse::<u32>().ok()) {
                    fps = v;
                }
            }
            "--max-secs" => {
                i += 1;
                if let Some(v) = args.get(i).and_then(|s| s.parse::<u64>().ok()) {
                    max_secs = v;
                }
            }
            "--from-zero" => from_zero = true,
            "--frame" => {
                i += 1;
                if let Some(v) = args.get(i).and_then(|s| s.parse::<f64>().ok()) {
                    start_frame = v.clamp(0.0, END_FRAME);
                }
            }
            "--help" | "-h" => {
                println!("Usage: ghostty-carve [shape|--list|--from-zero]");
                println!("       ghostty-carve --first|--stream --index N --cols C --rows R");
                return;
            }
            other if !other.starts_with('-') => {
                if let Some(idx) = find_shape(other) {
                    index = Some(idx);
                } else {
                    eprintln!("unknown shape: {} (try --list)", other);
                    process::exit(1);
                }
            }
            other => {
                eprintln!("unknown flag: {}", other);
                process::exit(1);
            }
        }
        i += 1;
    }

    if cols == 0 || rows == 0 {
        let (wc, wr) = get_winsize();
        if cols == 0 {
            cols = wc;
        }
        if rows == 0 {
            rows = wr;
        }
    }

    let idx = index.unwrap_or_else(|| {
        let secs = SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .map(|d| d.as_secs() as usize)
            .unwrap_or(0);
        secs % HERO.len()
    });

    match mode {
        "first" => run_first(idx, cols, rows, start_frame),
        "stream" => run_stream(idx, cols, rows, fps, max_secs),
        _ => run_interactive(idx, from_zero),
    }
}
