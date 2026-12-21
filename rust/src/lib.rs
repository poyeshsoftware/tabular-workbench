#![doc = include_str!("../README.md")]

use std::{
    fmt,
    io::{self, Cursor, Read, Seek, SeekFrom},
};

/// A consistent layout across the records checked.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Layout {
    /// Separator byte.
    pub delimiter: u8,
    /// Number of fields per record.
    pub columns: usize,
    /// Number of logical records checked, including any header.
    pub records: usize,
}

/// The sample must support a single candidate.
#[derive(Debug, PartialEq, Eq)]
pub enum ProbeError {
    /// No candidate fits. Inspect [Report::checks] for the reasons.
    Inconsistent,
    /// Several candidates fit. Each layout is included in candidate order.
    Ambiguous(Vec<Layout>),
}

impl fmt::Display for ProbeError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::Inconsistent => write!(f, "no consistent multi-column layout"),
            Self::Ambiguous(matches) => write!(f, "{} layouts fit the input", matches.len()),
        }
    }
}
impl std::error::Error for ProbeError {}

/// Why a delimiter was ruled out. No cell contents are retained.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Rejection {
    /// Fewer than two logical records.
    TooShort,
    /// The first record had fewer than two fields.
    SingleColumn,
    /// A record disagreed with the specified width or the first record.
    Width {
        /// One-based logical record number, including the header.
        record: usize,
        /// Required number of fields.
        expected: usize,
        /// Observed number of fields.
        found: usize,
    },
}
impl fmt::Display for Rejection {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        match self {
            Self::TooShort => write!(f, "need at least two records"),
            Self::SingleColumn => write!(f, "only one field in the first record"),
            Self::Width {
                record,
                expected,
                found,
            } => write!(
                f,
                "record {record}: expected {expected} columns, found {found}"
            ),
        }
    }
}

/// Outcome of trying one candidate.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Check {
    /// Candidate byte.
    pub delimiter: u8,
    /// Records examined up to the first failure, limit or end of input.
    pub records: usize,
    /// Width of the first record if present.
    pub columns: Option<usize>,
    /// Some when the candidate failed.
    pub rejection: Option<Rejection>,
    /// True if checking stopped at the configured limit without testing EOF.
    pub limit_reached: bool,
}

/// Diagnostics in the same order as the configured candidates.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Report {
    /// One check per distinct separator.
    pub checks: Vec<Check>,
}

impl Report {
    /// Return the only valid layout. A wider match never wins a tie by itself.
    pub fn resolve(&self) -> Result<Layout, ProbeError> {
        let matches: Vec<_> = self
            .checks
            .iter()
            .filter(|c| c.rejection.is_none())
            .filter_map(|c| {
                Some(Layout {
                    delimiter: c.delimiter,
                    columns: c.columns?,
                    records: c.records,
                })
            })
            .collect();
        match matches.as_slice() {
            [] => Err(ProbeError::Inconsistent),
            [only] => Ok(*only),
            _ => Err(ProbeError::Ambiguous(matches)),
        }
    }
}

/// Configure a probe. Defaults to comma, semicolon, tab and pipe, without a record limit.
#[derive(Debug, Clone)]
pub struct Probe {
    candidates: Vec<u8>,
    expected: Option<usize>,
    limit: Option<usize>,
}
impl Default for Probe {
    fn default() -> Self {
        Self {
            candidates: b",;\t|".to_vec(),
            expected: None,
            limit: None,
        }
    }
}

impl Probe {
    /// Replace defaults with one or more ASCII punctuation bytes or tabs.
    /// Quotes are reserved for CSV quoting. Duplicates are removed.
    pub fn delimiters(mut self, bytes: &[u8]) -> Result<Self, &'static str> {
        if bytes.is_empty() {
            return Err("choose at least one delimiter");
        }
        self.candidates.clear();
        for &b in bytes {
            if b != b'\t' && (!b.is_ascii_punctuation() || b == b'"') {
                return Err("use ASCII punctuation other than double quotes, or tab");
            }
            if !self.candidates.contains(&b) {
                self.candidates.push(b);
            }
        }
        Ok(self)
    }

    /// Require this exact width. Widths below two cannot match.
    pub fn expected_columns(mut self, n: usize) -> Self {
        self.expected = Some(n);
        self
    }

    /// Examine at most this many logical records per candidate.
    /// Limits below two yield no matches. A limit does not validate the rest.
    pub fn limit(mut self, n: usize) -> Self {
        self.limit = Some(n);
        self
    }

    /// Inspect complete UTF-8 text, including a possible initial BOM.
    pub fn inspect(&self, text: &str) -> Report {
        self.inspect_reader(&mut Cursor::new(text.as_bytes()))
            .expect("in-memory CSV read")
    }

    /// Try each candidate from the current offset, restoring it before returning.
    /// I/O and invalid UTF-8 errors are returned separately from layout rejections.
    /// Memory scales with the largest parsed record, not the length of the file.
    ///
    /// ```
    /// use dialect_probe::Probe;
    /// let mut file = std::io::Cursor::new(b"sku|price\n001|5\n");
    /// let layout = Probe::default().inspect_reader(&mut file)?.resolve()?;
    /// assert_eq!(file.position(), 0);
    /// assert_eq!(layout.columns, 2);
    /// # Ok::<(), Box<dyn std::error::Error>>(())
    /// ```
    pub fn inspect_reader<R: Read + Seek>(&self, input: &mut R) -> io::Result<Report> {
        let start = input.stream_position()?;
        let result = (|| {
            let mut checks = Vec::new();
            for &d in &self.candidates {
                input.seek(SeekFrom::Start(start))?;
                checks.push(self.check(&mut *input, d)?);
            }
            Ok(Report { checks })
        })();
        input.seek(SeekFrom::Start(start))?;
        result
    }

    fn check(&self, input: impl Read, d: u8) -> io::Result<Check> {
        let mut reader = csv::ReaderBuilder::new()
            .has_headers(false)
            .flexible(true)
            .delimiter(d)
            .from_reader(input);
        let mut row = csv::StringRecord::new();
        let mut check = Check {
            delimiter: d,
            records: 0,
            columns: None,
            rejection: None,
            limit_reached: false,
        };
        loop {
            if self.limit == Some(check.records) {
                check.limit_reached = true;
                break;
            }
            match reader.read_record(&mut row) {
                Ok(false) => break,
                Ok(true) => (),
                Err(e) if e.is_io_error() => return Err(e.into()),
                Err(e) => return Err(io::Error::new(io::ErrorKind::InvalidData, e)),
            }
            check.records += 1;
            let first = *check.columns.get_or_insert(row.len());
            let expected = self.expected.unwrap_or(first);
            if row.len() != expected {
                check.rejection = Some(Rejection::Width {
                    record: check.records,
                    expected,
                    found: row.len(),
                });
                break;
            }
            if first < 2 {
                check.rejection = Some(Rejection::SingleColumn);
                break;
            }
        }
        if check.records < 2 && check.rejection.is_none() {
            check.rejection = Some(Rejection::TooShort);
        }
        Ok(check)
    }
}

/// Detect a delimiter in UTF-8 text, rejecting ties.
///
/// ```
/// let layout = dialect_probe::detect("id;name\n001;\"tea, green\"").unwrap();
/// assert_eq!(layout.columns, 2);
/// assert_eq!(layout.delimiter, b';');
/// ```
pub fn detect(text: &str) -> Result<Layout, ProbeError> {
    Probe::default()
        .inspect(text.trim_start_matches('\u{feff}'))
        .resolve()
}
