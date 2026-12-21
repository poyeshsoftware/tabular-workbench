use dialect_probe::{Probe, ProbeError, Rejection, Report};
use serde_json::json;
use std::{
    fs::File,
    io::{self, Cursor, Read},
    process::ExitCode,
};

const USAGE: &str = "dialect-probe [--json] [--columns N] [--limit N] [--delimiter CHAR]... FILE
  FILE              UTF-8 file or - for stdin (up to 8 MiB)
  --columns N       Require exactly N fields per record (N >= 2)
  --limit N         Check the first N logical records per delimiter (N >= 2)
  --delimiter CHAR  Replace defaults. Repeat to try several. Use tab for TSV.
  --json            Emit a machine-readable report
Exit 0 unique, 1 inconsistent, 2 usage or input error, 3 ambiguous.";

fn render(report: &Report, as_json: bool) -> u8 {
    let (status, code, chosen) = match report.resolve() {
        Ok(layout) => ("unique", 0, Some(layout.delimiter as char)),
        Err(ProbeError::Ambiguous(_)) => ("ambiguous", 3, None),
        Err(ProbeError::Inconsistent) => ("inconsistent", 1, None),
    };
    if as_json {
        let checks:Vec<_>=report.checks.iter().map(|c|{
            let reason=match &c.rejection{
                None=>json!(null),
                Some(Rejection::TooShort)=>json!({"kind":"too_short"}),
                Some(Rejection::SingleColumn)=>json!({"kind":"single_column"}),
                Some(Rejection::Width{record,expected,found})=>json!({"kind":"width","record":record,"expected":expected,"found":found}),
            };
            json!({"delimiter":c.delimiter as char,"columns":c.columns,"records":c.records,"limit_reached":c.limit_reached,"rejection":reason})
        }).collect();
        println!(
            "{}",
            json!({"status":status,"delimiter":chosen,"checks":checks})
        );
    } else {
        println!("{status}");
        for c in &report.checks {
            let d = c.delimiter as char;
            if let Some(r) = &c.rejection {
                println!("  {d:?}  {r}");
            } else {
                let note = if c.limit_reached {
                    " (limit reached)"
                } else {
                    ""
                };
                println!(
                    "  {d:?}  {} columns, {} records{note}",
                    c.columns.unwrap_or_default(),
                    c.records
                );
            }
        }
    }
    code
}

fn run() -> Result<u8, Box<dyn std::error::Error>> {
    let mut probe = Probe::default();
    let mut delimiters = Vec::new();
    let mut path = None;
    let mut json = false;
    let mut args = std::env::args().skip(1);
    while let Some(arg) = args.next() {
        match arg.as_str() {
            "--help" | "-h" => {
                println!("{USAGE}");
                return Ok(0);
            }
            "--version" | "-V" => {
                println!("dialect-probe {}", env!("CARGO_PKG_VERSION"));
                return Ok(0);
            }
            "--json" => json = true,
            "--columns" | "--limit" => {
                let n: usize = args.next().ok_or("expected a count")?.parse()?;
                if n < 2 {
                    return Err("count must be at least 2".into());
                }
                probe = if arg == "--limit" {
                    probe.limit(n)
                } else {
                    probe.expected_columns(n)
                };
            }
            "--delimiter" => {
                let val = args.next().ok_or("expected a delimiter")?;
                match val.as_bytes() {
                    b"tab" => delimiters.push(b'\t'),
                    [d] => delimiters.push(*d),
                    _ => return Err("expected a single ASCII delimiter or tab".into()),
                }
            }
            _ if arg.starts_with('-') && arg != "-" => {
                return Err(format!("unknown flag: {arg}").into())
            }
            _ if path.is_none() => path = Some(arg),
            _ => return Err("supply exactly one file".into()),
        }
    }
    if !delimiters.is_empty() {
        probe = probe.delimiters(&delimiters)?;
    }
    let file = path.ok_or(USAGE)?;
    let report = if file == "-" {
        const MAX: u64 = 8 * 1024 * 1024;
        let mut bytes = Vec::new();
        io::stdin().lock().take(MAX + 1).read_to_end(&mut bytes)?;
        if bytes.len() as u64 > MAX {
            return Err("stdin exceeds 8 MiB, provide a file path".into());
        }
        probe.inspect_reader(&mut Cursor::new(bytes))?
    } else {
        probe.inspect_reader(&mut File::open(file)?)?
    };
    Ok(render(&report, json))
}
fn main() -> ExitCode {
    match run() {
        Ok(code) => ExitCode::from(code),
        Err(e) => {
            eprintln!("dialect-probe: {e}");
            ExitCode::from(2)
        }
    }
}
