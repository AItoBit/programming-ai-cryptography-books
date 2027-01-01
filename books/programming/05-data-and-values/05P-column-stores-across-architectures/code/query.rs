use std::time::Instant;

#[repr(C)]
struct Row { k: u64, v: u64, extra: [u64;4] }
struct Data { rows: Vec<Row>, key: Vec<u64>, value: Vec<u64> }
fn setup(n: usize) -> Data {
    let mut d = Data { rows: Vec::with_capacity(n), key: Vec::with_capacity(n), value: Vec::with_capacity(n) };
    for i in 0..n as u64 {
        let (k,v)=((37*i+11)%97,(19*i+5)%101);
        d.rows.push(Row {k,v,extra:[i,i+1,i+2,i+3]});
        d.key.push(k); d.value.push(v);
    }
    d
}
fn query(d: &Data, col: bool, group: bool, cutoff: u64) -> [u64;8] {
    let mut out=[0;8];
    for i in 0..d.rows.len() {
        let (k,v) = if col {(d.key[i],d.value[i])} else {(d.rows[i].k,d.rows[i].v)};
        if k<cutoff { out[if group {k as usize%8} else {0}]+=v; }
    }
    out
}
fn main() {
    let args=std::env::args().collect::<Vec<_>>();
    let d=setup(args[1].parse().unwrap());
    let cutoff=args[2].parse().unwrap();
    for group in [false,true] {
        for p in 0..17 {
            for j in 0..2 {
                let col=(p+j)%2!=0;
                let started=Instant::now();
                let sums=query(&d,col,group,cutoff);
                let elapsed=started.elapsed().as_nanos();
                if p<2 {continue}
                print!("{},{},{},{},{}",if group {"group"} else {"scan"},p-1,j+1,if col {"column"} else {"row"},elapsed);
                for count in sums {print!(",{count}");}
                println!();
            }
        }
    }
}

