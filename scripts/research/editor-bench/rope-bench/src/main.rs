// what: same workload on each text buffer: build from a file, 10k random 1-byte inserts, 100k line->offset lookups,
//       a full scan for a needle, a snapshot clone. Prints one TSV row per buffer with ms and peak RSS.
// use:  rope-bench <file> <ropey|xi>
use std::time::Instant;
fn rss_mb() -> f64 {
    let mut u: libc_rusage = unsafe { std::mem::zeroed() };
    unsafe { getrusage(0, &mut u) };
    u.maxrss as f64 / 1048576.0 // macOS: bytes
}
#[repr(C)] struct libc_rusage { utime: [i64; 2], stime: [i64; 2], maxrss: i64, rest: [i64; 13] }
extern "C" { fn getrusage(who: i32, u: *mut libc_rusage) -> i32; }
struct Lcg(u64);
impl Lcg { fn next(&mut self, n: usize) -> usize { self.0 = self.0.wrapping_mul(6364136223846793005).wrapping_add(1442695040888963407); ((self.0 >> 33) as usize) % n.max(1) } }
fn ms(t: Instant) -> f64 { t.elapsed().as_secs_f64() * 1000.0 }
fn main() {
    let a: Vec<String> = std::env::args().collect();
    let text = std::fs::read_to_string(&a[1]).unwrap();
    let base = rss_mb();
    let mut r = Lcg(7);
    let (build, ins, look, scan, snap, found);
    match a[2].as_str() {
        "ropey" => {
            let t = Instant::now(); let mut rope = ropey::Rope::from_str(&text); build = ms(t);
            let t = Instant::now();
            for _ in 0..10_000 { let c = r.next(rope.len_chars()); rope.insert_char(c, 'x'); } ins = ms(t);
            let t = Instant::now(); let lines = rope.len_lines(); let mut s = 0usize;
            for _ in 0..100_000 { s = s.wrapping_add(rope.line_to_byte(r.next(lines))); } look = ms(t); std::hint::black_box(s);
            let t = Instant::now(); let mut f = None; let mut off = 0;
            for ch in rope.chunks() { if let Some(i) = memchr::memmem::find(ch.as_bytes(), b"NEEDLE-AT") { f = Some(off + i); break; } off += ch.len(); }
            scan = ms(t); found = f.is_some();
            let t = Instant::now(); let c = rope.clone(); snap = ms(t) * 1000.0; std::hint::black_box(c);
        }
        "xi" => {
            let t = Instant::now(); let mut rope = xi_rope::Rope::from(text.as_str()); build = ms(t);
            let t = Instant::now();
            for _ in 0..10_000 { let mut c = r.next(rope.len()); while !rope.is_codepoint_boundary(c) { c -= 1; } rope.edit(c..c, "x"); } ins = ms(t);
            let t = Instant::now(); let lines = rope.measure::<xi_rope::LinesMetric>() + 1; let mut s = 0usize;
            for _ in 0..100_000 { s = s.wrapping_add(rope.offset_of_line(r.next(lines))); } look = ms(t); std::hint::black_box(s);
            let t = Instant::now(); let mut f = None; let mut off = 0;
            for ch in rope.iter_chunks(..) { if let Some(i) = memchr::memmem::find(ch.as_bytes(), b"NEEDLE-AT") { f = Some(off + i); break; } off += ch.len(); }
            scan = ms(t); found = f.is_some();
            let t = Instant::now(); let c = rope.clone(); snap = ms(t) * 1000.0; std::hint::black_box(c);
        }
        _ => panic!("buffer: ropey|xi"),
    }
    println!("{}\t{:.1}\t{:.1}\t{:.2}\t{:.1}\t{:.1}\t{}\t{:.0}", a[2], build, ins, look, scan, snap, found, rss_mb() - base);
}
