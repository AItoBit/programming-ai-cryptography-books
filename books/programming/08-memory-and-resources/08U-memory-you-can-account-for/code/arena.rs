const CAPACITY: usize = 32;

#[derive(Clone, Copy)]
struct Span {
    start: usize,
    len: usize,
    epoch: u64,
}

struct Arena {
    bytes: [u8; CAPACITY],
    used: usize,
    epoch: u64,
}

impl Arena {
    fn new() -> Self {
        Self { bytes: [0; CAPACITY], used: 0, epoch: 0 }
    }

    fn store(&mut self, bytes: &[u8]) -> Option<Span> {
        let n = bytes.len();
        if n == 0 || n > CAPACITY - self.used {
            return None;
        }
        let span = Span { start: self.used, len: n, epoch: self.epoch };
        self.bytes[self.used..self.used + n].copy_from_slice(bytes);
        self.used += n;
        Some(span)
    }

    fn resolve(&self, span: Span) -> Option<&[u8]> {
        if span.epoch != self.epoch || span.len == 0 ||
            span.start > self.used || span.len > self.used - span.start {
            return None;
        }
        self.bytes.get(span.start..span.start + span.len)
    }

    fn reset(&mut self) -> bool {
        let Some(next) = self.epoch.checked_add(1) else { return false };
        self.epoch = next;
        self.used = 0;
        true
    }

    fn map(&self) -> String {
        (0..CAPACITY).map(|i| if i < self.used { '#' } else { '.' }).collect()
    }
}

fn main() {
    let mut arena = Arena::new();
    let a = arena.store(b"hello").unwrap();
    let b = arena.store(b"!").unwrap();
    assert_eq!((a.start,b.start),(0,5));
    assert_eq!(arena.resolve(a),Some(b"hello".as_slice()));
    assert_eq!(arena.resolve(b),Some(b"!".as_slice()));
    println!("used={} free={}\n{}", arena.used, CAPACITY - arena.used, arena.map());

    assert!(arena.store(&[0;27]).is_none());
    assert!(arena.store(&[]).is_none());
    assert!(arena.resolve(Span {start: usize::MAX, len: 1, epoch: 0}).is_none());
    assert!(arena.resolve(Span {start: 5, len: 2, epoch: 0}).is_none());
    assert_eq!(arena.used,6);
    assert_eq!(arena.resolve(a),Some(b"hello".as_slice()));
    assert!(arena.reset());
    assert!(arena.resolve(a).is_none());
    println!("reset used={} free={}\n{}", arena.used, CAPACITY - arena.used, arena.map());
    let full = arena.store(&[0;CAPACITY]).unwrap();
    assert!(arena.resolve(full).is_some() && arena.resolve(a).is_none());
    assert!(arena.store(b"!").is_none());
    println!("full used={} free={}\n{}", arena.used, CAPACITY - arena.used, arena.map());
    arena.epoch = u64::MAX;
    assert!(!arena.reset());
    assert_eq!(arena.used, CAPACITY);

    for n in 0..=CAPACITY {
        for k in 0..=CAPACITY {
            let mut trial = Arena::new();
            if n > 0 { trial.store(&[0; CAPACITY][..n]).unwrap(); }
            let result = trial.store(&[0; CAPACITY][..k]);
            assert_eq!(result.is_some(), k > 0 && n + k <= CAPACITY);
            if let Some(span) = result {
                assert_eq!(span.start, n);
                assert!(trial.resolve(span).is_some());
            }
            assert_eq!(trial.used, n + if result.is_some() { k } else { 0 });
            assert!(trial.reset());
            assert_eq!(trial.used, 0);
        }
    }
    println!("1089 bounded request pairs verified");
}