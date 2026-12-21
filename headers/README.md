# csv-header-plan

Different suppliers may label a product number SKU, Article ID or Référence. Describe the allowed names once and compile a reusable mapping for each incoming file. Works with parsed row arrays in modern browsers and Node.js, without dependencies.

```sh
npm install csv-header-plan
# Alternatively, from JSR
npx jsr add @poyeshsoftware/csv-header-plan
```

For JSR installations, use `@poyeshsoftware/csv-header-plan` as the import name.

```js
import { planHeaders } from "csv-header-plan";
const plan = planHeaders(["Stock", "Article-ID", "Notes"], [
  { name: "sku", aliases: ["Article ID", "Référence"] },
  { name: "qty", aliases: ["Stock"], optional: true }
]);
console.log(plan.unused); // ["Notes"]
console.log(plan.mapRow(["0", "001", "review"])); // { sku: "001", qty: "0" }
```

Compare names with Unicode NFKC, trimming and lowercase. Runs of spaces, hyphens and underscores are equivalent. Accents are preserved. Values are passed through unchanged. Use a CSV parser for quoting and multiline fields before calling this library.

Required fields must be present. Missing optional fields are omitted. Blank or duplicate headers, competing aliases and two columns matching one target throw an error. Pass `{strict:true}` as the third argument to reject extra columns. Inspect `plan.indices` for zero-based positions. Every row must have the original header width, including unused cells.

Run `npm test` in a source checkout. MIT licensed.

## Two import recipes

After a [backgammon](https://boardgammon.com/) practice session you might label a time column in English, French or German. Keep the unit in the name so hours cannot silently pass as minutes.

```js
const practice = planHeaders(["Thema", "Minuten"], [
  {name:"topic", aliases:["Thema","Sujet"]},
  {name:"minutes", aliases:["Minuten"]}
]);
practice.mapRow(["Bearing off", "20"]); // {topic: "Bearing off", minutes: "20"}
```

For a [chess](https://boardgammon.com/chess/) club's archive, use strict mode before publishing standings. An extra field such as an email address should stop the export for review.

```js
const games = planHeaders(["White", "Black", "Result"], [
  {name:"white"}, {name:"black"}, {name:"result"}
], {strict:true});
games.mapRow(["Rae","Lou","1-0"]);
```

## Preview a mapping before you import

A useful import screen can tell the user what will be read and which columns will be left behind. The plan exposes both pieces of information. For the supplier file above the preview should say “Article-ID → sku” and “Stock → qty”. Notes remains unselected.

```js
const incoming = ["Stock", "Article-ID", "Notes"];
const preview = Object.entries(plan.indices).map(([field, position]) => ({
  source: incoming[position],
  destination: field
}));
console.table(preview);
console.log("Skipped:", plan.unused);
```

Create a fresh plan for each file. Reusing a plan across files of the same width but different column order can put values under the wrong names. Once the plan is approved, pass each parsed row to the same mapRow function.

| Input problem | Recommended response |
|---|---|
| Both SKU and Article ID appear | Ask which column is authoritative. Both match the same field. |
| Two exported columns differ only in case | Rename one before importing. Normalization makes them identical. |
| A field is optional but present with an empty cell | Expect an empty string. An absent column would omit the key entirely. |
| A row is missing its last cell | Check the original file, even if that column was unused. |
| The same quantity appears as 0 and 000 | Convert it only after deciding what the field represents. Identifiers may need their zeros. |

To test the module locally, run `npm test` in the headers directory. The suite includes a byte-order mark, French accents, duplicate columns, alias collisions and a field named `__proto__`.
