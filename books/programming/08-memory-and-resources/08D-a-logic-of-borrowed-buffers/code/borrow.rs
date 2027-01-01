#[derive(Clone, Copy, Debug, PartialEq, Eq)]
enum Slot {
    Free,
    Shared(u8),
    Exclusive(u8),
}

const CLIENTS: u8 = 3;
const WIDTH: usize = 8;

fn change(slot: Slot, op: &str, client: u8) -> Option<Slot> {
    if client >= CLIENTS { return None; }
    let bit = 1u8 << client;
    match (slot, op) {
        (Slot::Free, "read+") => Some(Slot::Shared(bit)),
        (Slot::Shared(mask), "read+") if mask & bit == 0 => Some(Slot::Shared(mask | bit)),
        (Slot::Shared(mask), "read-") if mask & bit != 0 => {
            let rest = mask & !bit;
            Some(if rest == 0 { Slot::Free } else { Slot::Shared(rest) })
        }
        (Slot::Free, "write+") => Some(Slot::Exclusive(client)),
        (Slot::Exclusive(holder), "write-") if holder == client => Some(Slot::Free),
        _ => None,
    }
}

fn can_read(slot: Slot, client: u8) -> bool {
    client < CLIENTS && match slot {
        Slot::Free => false,
        Slot::Shared(mask) => mask & (1 << client) != 0,
        Slot::Exclusive(holder) => holder == client,
    }
}

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
struct Bank {
    permissions: [Slot; 2],
    data: [[u8; WIDTH]; 2],
}
impl Bank {
    fn new() -> Self {
        let mut data = [[0; WIDTH]; 2];
        data[0][0] = 11;
        data[1][0] = 22;
        Self { permissions: [Slot::Free; 2], data }
    }

    fn execute(&mut self, op: &str, i: usize, client: u8, index: usize, value: u8) -> Option<String> {
        if client >= CLIENTS { return None; }
        let slot = *self.permissions.get(i)?;
        match op {
            "get" if can_read(slot,client) => Some(self.data[i].get(index)?.to_string()),
            "put" if slot == Slot::Exclusive(client) => {
                *self.data[i].get_mut(index)? = value;
                Some("ok".into())
            }
            "get" | "put" => None,
            _ => {
                self.permissions[i] = change(slot,op,client)?;
                Some("ok".into())
            }
        }
    }
}

fn run_trace() {
    let mut bank = Bank::new();
    for line in include_str!("../data/trace.csv").lines().skip(1) {
        let row: Vec<_> = line.split(',').collect();
        let [op,buffer,actor,index,value,expected] = row.as_slice() else { panic!("trace row"); };
        let buffer: usize = buffer.parse().unwrap();
        let before = bank;
        let got = bank.execute(op,buffer,actor.parse().unwrap(),index.parse().unwrap(),value.parse().unwrap());
        assert_eq!(got.as_deref().unwrap_or("denied"), *expected, "{line}");
        if got.is_none() {
            assert_eq!(bank,before,"refusal must not change state");
        } else if buffer < 2 {
            let other = 1-buffer;
            assert_eq!(bank.permissions[other],before.permissions[other]);
            assert_eq!(bank.data[other],before.data[other]);
        }
    }
    assert_eq!((bank.data[0][0],bank.data[1][0]),(37,17));
}

fn exhaustive_permissions() {
    let modes = [Slot::Free,Slot::Shared(1),Slot::Shared(2),Slot::Shared(3),
        Slot::Shared(4),Slot::Shared(5),Slot::Shared(6),Slot::Shared(7),
        Slot::Exclusive(0),Slot::Exclusive(1),Slot::Exclusive(2)];
    for mode in modes {
        for actor in 0..CLIENTS {
            for op in ["read+","read-","write+","write-"] {
                let got=change(mode,op,actor);
                let mut holders=[false;CLIENTS as usize];
                if let Slot::Shared(mask)=mode {
                    for (i,h) in holders.iter_mut().enumerate() { *h = mask & (1<<i)!=0; }
                }
                let writer = if let Slot::Exclusive(c)=mode { Some(c) } else { None };
                let held=holders[usize::from(actor)];
                let valid=match op {
                    "read+" => writer.is_none() && !held,
                    "read-" => held,
                    "write+" => writer.is_none() && !holders.iter().any(|&b|b),
                    "write-" => writer == Some(actor),
                    _ => unreachable!(),
                };
                assert_eq!(got.is_some(),valid);
                if let Some(new)=got {
                    let updated_readers=match op {
                        "read+" => {holders[usize::from(actor)]=true;holders}
                        "read-" => {holders[usize::from(actor)]=false;holders}
                        _ => holders,
                    };
                    let updated_writer=match op {"write+"=>Some(actor),"write-"=>None,_=>writer};
                    for client in 0..CLIENTS {
                        assert_eq!(new==Slot::Exclusive(client),updated_writer==Some(client));
                        assert_eq!(can_read(new,client),
                                   updated_writer==Some(client)||updated_readers[usize::from(client)]);
                    }
                }
            }
        }
    }
}

fn main() {
    run_trace();
    exhaustive_permissions();
    println!("21 trace rows and 132 permission transitions checked");
    println!("final byte 0 of buffers: 37,17");
}
