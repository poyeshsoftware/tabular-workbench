# csv-header-plan

Different suppliers may label a product number SKU, Article ID or Référence. Describe the allowed names once and compile a reusable mapping for each incoming file. Works with parsed row arrays in modern browsers and Node.js, without dependencies.

```sh
npx jsr add @poyeshsoftware/csv-header-plan
```

```js
import { planHeaders } from "@poyeshsoftware/csv-header-plan";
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
