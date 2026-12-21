"""Reconcile two CSV snapshots without coercing identifiers or numbers."""

import argparse
import csv
import html
import json
import sys
from pathlib import Path


def _names(values):
    return (values,) if isinstance(values, str) else tuple(values)


def _read(path, keys, ignored, delimiter):
    with Path(path).open(encoding="utf-8-sig", newline="") as stream:
        reader = csv.reader(stream, delimiter=delimiter, strict=True)
        header = next(reader, [])
        if not header or any(not h.strip() for h in header):
            raise ValueError(f"{path}: missing or blank header")
        if len(set(header)) != len(header):
            raise ValueError(f"{path}: duplicate header")
        for key in keys:
            if key not in header:
                raise ValueError(f"{path}: missing key column {key!r}")
        rows, seen = {}, {}
        for row in reader:
            if not row:
                continue
            where = f"{path}: line {reader.line_num}"
            if len(row) != len(header):
                raise ValueError(f"{where}: expected {len(header)} cells, got {len(row)}")
            record = dict(zip(header, row))
            identity = tuple(record[k] for k in keys)
            if any(not value.strip() for value in identity):
                raise ValueError(f"{where}: blank key")
            if identity in seen:
                raise ValueError(f"{where}: duplicate key, first seen on line {seen[identity]}")
            seen[identity] = reader.line_num
            rows[identity] = {k: v for k, v in record.items() if k not in ignored}
        return set(header), rows


def compare(before, after, *, keys, ignore=(), delimiter=","):
    """Compare paths by one key name or an ordered sequence of names."""
    keys, ignored = _names(keys), set(_names(ignore))
    if not keys or len(keys) != len(set(keys)) or ignored.intersection(keys):
        raise ValueError("supply distinct keys and do not ignore them")
    if delimiter not in (",", ";", "\t", "|"):
        raise ValueError("unsupported delimiter")
    left, old = _read(before, keys, ignored, delimiter)
    right, new = _read(after, keys, ignored, delimiter)
    unknown = ignored - (left | right)
    if unknown:
        raise ValueError(f"unknown ignored columns: {sorted(unknown)}")
    fields = sorted((left & right) - ignored - set(keys))
    added = [new[k] for k in sorted(new.keys() - old.keys())]
    removed = [old[k] for k in sorted(old.keys() - new.keys())]
    changed = []
    common = old.keys() & new.keys()
    for k in sorted(common):
        edits = {
            f: {"before": old[k][f], "after": new[k][f]}
            for f in fields if old[k][f] != new[k][f]
        }
        if edits:
            changed.append({"key": dict(zip(keys, k)), "fields": edits})
    return {
        "summary": {"added": len(added), "removed": len(removed),
                    "changed": len(changed), "unchanged": len(common) - len(changed)},
        "columns": {"added": sorted(right - left - ignored),
                    "removed": sorted(left - right - ignored)},
        "added": added, "removed": removed, "changed": changed,
    }


def render_html(report):
    """Produce an offline report. All user-controlled strings are escaped."""
    esc = html.escape
    def label(row):
        return " · ".join(f"{k}={v}" for k, v in row.items())
    parts = ["""<!doctype html><html lang="en"><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>CSV changes</title><style>
body{font:17px/1.55 system-ui;color:#162e42;max-width:60rem;margin:4% auto;padding:1rem}
h1{letter-spacing:-.04em}h2{margin-top:2em}strong{color:#006252}
table{border-collapse:collapse;width:100%}td,th{padding:.55rem;text-align:left;
border-bottom:1px solid #d6dfe1;white-space:pre-wrap;overflow-wrap:anywhere}
th{background:#eaf6f3}td:empty:before{content:"(empty)";color:#627483}
li{white-space:pre-wrap;overflow-wrap:anywhere}</style><main><h1>CSV changes</h1>"""]
    parts.append(" &nbsp; ".join(f"<strong>{v}</strong> {k}" for k,v in report["summary"].items()))
    for kind, names in report["columns"].items():
        if names:
            parts.append(f"<p>Columns {kind}: {esc(', '.join(names))}</p>")
    if report["changed"]:
        parts.append("<h2>Changed cells</h2><table><tr><th>Key</th><th>Field</th><th>Before</th><th>After</th></tr>")
        for row in report["changed"]:
            for field, diff in row["fields"].items():
                cells = [label(row["key"]), field, diff["before"], diff["after"]]
                parts.append("<tr>" + "".join(f"<td>{esc(c)}</td>" for c in cells) + "</tr>")
        parts.append("</table>")
    for kind in ("added", "removed"):
        if report[kind]:
            parts.append(f"<h2>{kind.title()} rows</h2><ul>")
            parts.extend(f"<li>{esc(label(r))}</li>" for r in report[kind])
            parts.append("</ul>")
    return "\n".join(parts) + "</main></html>"


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("before")
    parser.add_argument("after")
    parser.add_argument("--key", action="append", required=True)
    parser.add_argument("--ignore", action="append", default=[])
    parser.add_argument("--delimiter", choices=[",", ";", "tab", "|"], default=",")
    parser.add_argument("--format", choices=["summary", "html", "json"], default="summary")
    parser.add_argument("--check", action="store_true", help="return 1 for differences")
    args = parser.parse_args(argv)
    try:
        report = compare(args.before, args.after, keys=args.key, ignore=args.ignore,
                         delimiter="\t" if args.delimiter == "tab" else args.delimiter)
    except (OSError, ValueError, csv.Error) as error:
        parser.error(str(error))
    if args.format == "html":
        print(render_html(report))
    elif args.format == "json":
        print(json.dumps(report, ensure_ascii=False, indent=2))
    else:
        print("  ".join(f"{k}: {v}" for k,v in report["summary"].items()))
        for kind, names in report["columns"].items():
            if names:
                print(f"columns {kind}: {names!r}")
    differences = any(report[k] for k in ("added", "removed", "changed"))
    return int(args.check and (differences or any(report["columns"].values())))


if __name__ == "__main__":
    sys.exit(main())
