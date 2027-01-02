use std::{env, fs, path::Path, process};
use wasmi::{Config, Engine, Linker, Module, Store, StoreLimits, StoreLimitsBuilder, TypedFunc};
use wasmi::core::TrapCode;

const PAGE: usize = 65536;
const PIXELS: [(i32, i32); 6] = [(0,0),(1,0),(2,0),(0,1),(1,1),(2,1)];

struct Manifest {
    abi: u32,
    capability: String,
}

impl Manifest {
    fn parse(data: &str) -> Result<Self, String> {
        let fields: Vec<_> = data.split_whitespace().collect();
        match fields.as_slice() {
            ["abi", n, "capability", cap] => Ok(Self {
                abi: n.parse().map_err(|_| "bad ABI")?,
                capability: cap.to_string(),
            }),
            _ => Err("bad manifest".into()),
        }
    }
}

enum Shade {
    Legacy(TypedFunc<(i32, i32), i32>),
    Modern(TypedFunc<(i32, i32, i32), i32>),
}

fn supports(host: u32, abi: u32) -> bool {
    matches!((host, abi), (1,1) | (2,1) | (2,2))
}

fn read_bounded(path: &str, limit: usize) -> Result<Vec<u8>, String> {
    use std::io::Read;
    let file = fs::File::open(Path::new(path)).map_err(|e| e.to_string())?;
    let mut bytes = Vec::new();
    file.take((limit + 1) as u64).read_to_end(&mut bytes).map_err(|e| e.to_string())?;
    if bytes.len() > limit { return Err("input exceeds size limit".into()); }
    Ok(bytes)
}

fn render(host: u32, manifest: Manifest, module: &[u8], strength: i32) -> Result<String, String> {
    if manifest.capability != "shade" { return Err("capability is unavailable".into()); }
    if !supports(host, manifest.abi) { return Err("unsupported ABI".into()); }
    if !(0..=100).contains(&strength) { return Err("strength is out of range".into()); }

    let mut config = Config::default();
    config.consume_fuel(true);
    let engine = Engine::new(&config);
    let module = Module::new(&engine, module).map_err(|_| "invalid WebAssembly module")?;
    if module.imports().next().is_some() { return Err("imports are unavailable".into()); }
    let limits = StoreLimitsBuilder::new().memory_size(PAGE).memories(1)
        .table_elements(0).tables(0).instances(1).trap_on_grow_failure(true).build();
    let mut store = Store::new(&engine, limits);
    store.limiter(|state| state);
    store.set_fuel(2000).map_err(|_| "cannot configure fuel")?;
    let linker = Linker::<StoreLimits>::new(&engine);
    let instance = linker.instantiate(&mut store, &module)
        .map_err(|_| "module did not fit runtime limits")?
        .start(&mut store).map_err(|_| "module start failed")?;
    let entry = if manifest.abi == 1 {
        Shade::Legacy(instance.get_typed_func::<(i32, i32), i32>(&store, "shade")
            .map_err(|_| "entry point type does not match ABI")?)
    } else {
        Shade::Modern(instance.get_typed_func::<(i32, i32, i32), i32>(&store, "shade_v2")
            .map_err(|_| "entry point type does not match ABI")?)
    };
    let mut values = Vec::new();
    for (x,y) in PIXELS {
        let v = match &entry {
            Shade::Legacy(f) => f.call(&mut store, (x,y)),
            Shade::Modern(f) => f.call(&mut store, (x,y,strength)),
        }.map_err(|e| match e.as_trap_code() {
            Some(TrapCode::OutOfFuel) => "execution fuel exhausted",
            _ => "shader did not complete",
        })?;
        values.push(u8::try_from(v).map_err(|_| "pixel outside intensity range")?);
    }
    Ok(format!("P2\n3 2\n255\n{} {} {}\n{} {} {}\n",
        values[0], values[1], values[2], values[3], values[4], values[5]))
}

fn run() -> Result<(), String> {
    let args: Vec<_> = env::args().collect();
    match args.as_slice() {
        [_, action, input, output] if action == "pack" => {
            let text = read_bounded(input, 65536)?;
            let bytes = wat::parse_bytes(&text).map_err(|e| e.to_string())?;
            fs::write(output, bytes.as_ref()).map_err(|e| e.to_string())
        }
        [_, action, host, manifest, module, strength] if action == "render" => {
            let spec = String::from_utf8(read_bounded(manifest, 256)?).map_err(|_| "bad manifest")?;
            let host = host.parse().map_err(|_| "bad host")?;
            let strength = strength.parse().map_err(|_| "bad strength")?;
            print!("{}", render(host, Manifest::parse(&spec)?, &read_bounded(module, 65536)?, strength)?);
            Ok(())
        }
        _ => Err("use pack <wat> <wasm> or render <host> <manifest> <wasm> <strength>".into()),
    }
}
fn main() {
    if let Err(error) = run() {
        eprintln!("{error}");
        process::exit(65);
    }
}
