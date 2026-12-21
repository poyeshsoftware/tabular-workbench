use dialect_probe::{detect, Layout, ProbeError};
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
