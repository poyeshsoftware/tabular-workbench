//! Probe UTF-8 delimited text without guessing when two layouts fit.

/// A consistent layout across all nonempty records in the supplied sample.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Layout {
    /// Comma, semicolon, tab or pipe.
    pub delimiter: u8,
    /// Number of fields per record.
    pub columns: usize,
    /// Number of records including any header.
    pub records: usize,
}

/// A sample needs at least two records and two columns.
#[derive(Debug, PartialEq, Eq)]
pub enum ProbeError {
    /// No candidate fits the supplied records.
    Inconsistent,
    /// Several candidates fit. Let the caller choose one.
    Ambiguous(Vec<Layout>),
}

/// Probe a complete string or a sample ending at a record boundary.
/// Quoted separators and embedded line breaks are handled by the csv crate.
///
/// ```
/// let layout = dialect_probe::detect("id;label\n01;\"tea, green\"").unwrap();
/// assert_eq!(layout.delimiter, b';');
/// ```
pub fn detect(text: &str) -> Result<Layout, ProbeError> {
    let mut options = Vec::new();
    for delimiter in [b',', b';', b'\t', b'|'] {
        let mut rdr = csv::ReaderBuilder::new()
            .has_headers(false)
            .delimiter(delimiter)
            .from_reader(text.trim_start_matches('\u{feff}').as_bytes());
        let mut row = csv::ByteRecord::new();
        let mut count = 0;
        loop {
            match rdr.read_byte_record(&mut row) {
                Ok(true) if row.len() > 1 => count += 1,
                Ok(false) if count >= 2 => {
                    options.push(Layout {
                        delimiter,
                        columns: rdr.byte_headers().expect("first record was read").len(),
                        records: count,
                    });
                    break;
                }
                _ => break,
            }
        }
    }
    match options.as_slice() {
        [] => Err(ProbeError::Inconsistent),
        [only] => Ok(*only),
        _ => Err(ProbeError::Ambiguous(options)),
    }
}

#[test]
fn sample_cases() {
    assert_eq!(
        detect("\u{feff}a,b\r\n1,\"a\nb\"").unwrap(),
        Layout {
            delimiter: b',',
            columns: 2,
            records: 2
        }
    );
    assert_eq!(detect("a|b|c\nx|y|z").unwrap().columns, 3);
    assert_eq!(detect("a\tb\nx\ty").unwrap().delimiter, b'\t');
    assert!(matches!(
        detect("a,b;c\nx,y;z"),
        Err(ProbeError::Ambiguous(_))
    ));
    for bad in ["", "a,b", "a\nb", "a,b\nx,y,z"] {
        assert_eq!(detect(bad), Err(ProbeError::Inconsistent));
    }
}
