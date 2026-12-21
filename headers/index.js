// @ts-self-types="./index.d.ts"
function normalize(name) {
  if (typeof name !== "string") throw new TypeError("Expected a string column name");
  const key = name.normalize("NFKC").trim().toLowerCase().replace(/[\s_-]+/gu, " ");
  if (!key.trim()) throw new TypeError("Empty column name");
  return key;
}

/** Compile an explicit header mapping once, then reuse it for each parsed row. */
export function planHeaders(headers, fields, { strict = false } = {}) {
  if (!Array.isArray(headers) || !Array.isArray(fields) || !fields.length)
    throw new TypeError("Expected a header array and at least one field");
  const width = headers.length;
  const aliases = new Map();
  const names = new Set();
  const specs = fields.map(({name, aliases: extra = [], optional = false}) => {
    if (names.has(name)) throw new Error("Repeated field: " + name);
    names.add(name);
    if (!Array.isArray(extra)) throw new TypeError("Expected an alias list");
    for (const term of [name, ...extra]) {
      const token = normalize(term);
      if (aliases.has(token) && aliases.get(token) !== name)
        throw new Error("Ambiguous alias: " + term);
      aliases.set(token, name);
    }
    return {name, optional};
  });
  const positions = new Map();
  const unused = [];
  const seen = new Set();
  for (const [index, header] of headers.entries()) {
    const token = normalize(header);
    if (seen.has(token)) throw new Error("Duplicate header: " + header);
    seen.add(token);
    const field = aliases.get(token);
    if (field === undefined) unused.push(header);
    else if (positions.has(field)) throw new Error("Multiple columns for: " + field);
    else positions.set(field, index);
  }
  const missing = specs.filter(f => !f.optional && !positions.has(f.name));
  if (missing.length) throw new Error("Missing fields: " + missing.map(f => f.name).join(", "));
  if (strict && unused.length) throw new Error("Unused columns: " + unused.join(", "));
  const selected = specs.filter(f => positions.has(f.name)).map(f => [f.name, positions.get(f.name)]);
  return {
    unused,
    indices: Object.fromEntries(selected),
    mapRow(row) {
      if (!Array.isArray(row) || row.length !== width)
        throw new RangeError("Expected " + width + " cells");
      return Object.fromEntries(selected.map(([name, index]) => [name, row[index]]));
    }
  };
}
