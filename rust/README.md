# dialect-probe

A supplier calls every export a CSV even when some use tabs or semicolons. Probe the header and multiple complete records before selecting a parser. Let a person choose when several delimiters fit.

```rust
let layout = dialect_probe::detect("id;name\n001;\"tea, green\"").unwrap();
assert_eq!(layout.columns, 2);
assert_eq!(layout.delimiter, b';');
```

The probe tests comma, semicolon, tab and pipe. It accepts a candidate only if two or more records have the same width of at least two fields. It supports a UTF-8 BOM and uses the csv crate's quoting behavior. Ambiguous contains all matching layouts. Inconsistent covers single-column, short and uneven samples.

Pass complete records. A fixed byte cut can land inside a quote. The sample is scanned up to four times. Validate the whole file after choosing the delimiter. This is a format hint, not a strict syntax validator.

For example, a [backgammon](https://boardgammon.com/) practice log with a decimal comma might use semicolons between columns. A [chess](https://boardgammon.com/chess/) results file might quote a name like “Martin, Alex”. Include the header and several examples to distinguish these cases. Run `cargo test` to see both delimiter and ambiguity checks.
