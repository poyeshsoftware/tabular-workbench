use dialect_probe::{Probe, ProbeError, Rejection};
use std::{
    io::{Cursor, Write},
    process::{Command, Stdio},
};

#[test]
fn disambiguates_only_with_evidence() {
    let data = include_str!("../fixtures/tied.txt");
    let p = Probe::default();
    assert!(matches!(p.inspect(data).resolve(),Err(ProbeError::Ambiguous(v)) if v.len()==2));
    assert_eq!(
        p.clone()
            .expected_columns(3)
            .inspect(data)
            .resolve()
            .unwrap()
            .delimiter,
        b';'
    );
    assert_eq!(
        p.expected_columns(2)
            .inspect(data)
            .resolve()
            .unwrap()
            .delimiter,
        b','
    );
}
#[test]
fn quoted_newlines_count_as_one_record() {
    let input = include_str!("../fixtures/uneven.csv");
    let p = Probe::default().delimiters(b",,").unwrap();
    let result = p.clone().limit(2).inspect(input);
    assert_eq!(result.checks.len(), 1);
    assert!(result.checks[0].limit_reached);
    assert_eq!(result.resolve().unwrap().records, 2);
    assert_eq!(
        p.inspect(input).checks[0].rejection,
        Some(Rejection::Width {
            record: 3,
            expected: 3,
            found: 2
        })
    );
}
#[test]
fn offsets_preserved_on_success_and_failure() {
    let mut data = Cursor::new(b"skipx:y\nz:w");
    data.set_position(4);
    let p = Probe::default().delimiters(b":").unwrap();
    assert_eq!(
        p.inspect_reader(&mut data)
            .unwrap()
            .resolve()
            .unwrap()
            .columns,
        2
    );
    assert_eq!(data.position(), 4);
    let mut invalid = Cursor::new(b"\xff:y\na:b");
    assert!(p.inspect_reader(&mut invalid).is_err());
    assert_eq!(invalid.position(), 0);
}
#[test]
fn rejects_invalid_candidates() {
    for d in ["", "a", "\n", "\"", "é", " "] {
        assert!(Probe::default().delimiters(d.as_bytes()).is_err());
    }
}
fn cli() -> Command {
    Command::new(env!("CARGO_BIN_EXE_dialect-probe"))
}
#[test]
fn cli_status_codes() {
    for (file, code) in [
        ("inventory.csv", 0),
        ("uneven.csv", 1),
        ("tied.txt", 3),
        ("missing", 2),
    ] {
        let out = cli().arg(format!("fixtures/{file}")).output().unwrap();
        assert_eq!(out.status.code(), Some(code));
    }
    assert_eq!(
        cli()
            .args(["--limit", "1", "-"])
            .output()
            .unwrap()
            .status
            .code(),
        Some(2)
    );
}
#[test]
fn json_does_not_echo_records() {
    let out = cli()
        .args(["--json", "fixtures/uneven.csv"])
        .output()
        .unwrap();
    let value: serde_json::Value = serde_json::from_slice(&out.stdout).unwrap();
    assert_eq!(value["checks"][0]["rejection"]["record"], 3);
    assert!(!value.to_string().contains("Coffee"));
}
#[test]
fn stdin_custom_separator() {
    let mut child = cli()
        .args(["--json", "--delimiter", "^", "-"])
        .stdin(Stdio::piped())
        .stdout(Stdio::piped())
        .spawn()
        .unwrap();
    child.stdin.take().unwrap().write_all(b"x^y\na^b").unwrap();
    let output = child.wait_with_output().unwrap();
    assert!(output.status.success());
    let v: serde_json::Value = serde_json::from_slice(&output.stdout).unwrap();
    assert_eq!(v["delimiter"], "^");
}

#[test]
fn schema_can_still_tie() {
    let report = Probe::default().expected_columns(2).inspect("a,b;c\nx,y;z");
    assert!(matches!(report.resolve(), Err(ProbeError::Ambiguous(_))));
}
#[test]
fn bad_utf8_is_input_error() {
    let mut child = cli()
        .arg("-")
        .stdin(Stdio::piped())
        .stdout(Stdio::piped())
        .stderr(Stdio::piped())
        .spawn()
        .unwrap();
    child
        .stdin
        .take()
        .unwrap()
        .write_all(b"a,b\n\xff,y")
        .unwrap();
    let output = child.wait_with_output().unwrap();
    assert_eq!(output.status.code(), Some(2));
    assert!(output.stdout.is_empty());
}
#[test]
fn blank_lines_and_escaped_quotes() {
    let sample = "name;place\r\n\r\n\"A \"\"quoted\"\" name\";Boston\r\n";
    let layout = dialect_probe::detect(sample).unwrap();
    assert_eq!((layout.delimiter, layout.records), (b';', 2));
}
