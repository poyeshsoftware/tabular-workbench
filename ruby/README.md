# CSV Column Export

Share a subset of a table without exporting new columns that may appear in future uploads. Map exact input names to output names in the order you want. Processing is incremental and returns the number of records written.

```ruby
require 'csv_column_export'
File.open('internal.csv', 'r:bom|utf-8') do |input|
  File.open('public.csv', 'wx') do |output|
    CsvColumnExport.write(input, output,
      columns: {'item_id'=>'SKU', 'quantity'=>'Stock'},
      separator: ';', spreadsheet: true)
  end
end
```

A file with item_id, quantity and internal_cost exports only SKU and Stock. Open a new destination. On failure discard partial output. Quoted newlines are preserved. Input can use comma, semicolon, tab or pipe. Output uses comma and CRLF. Missing fields, blank or duplicate headers, duplicate output names and uneven records are rejected.

Spreadsheet mode prefixes an apostrophe on common formula-like strings, including signed numbers. It changes data and cannot ensure safety across spreadsheet products. Keep it off for machine imports. Always inspect selected values before sharing. The column list cannot remove personal information embedded in free text.

For a [backgammon](https://boardgammon.com/) club, select only week, topic and duration from session notes. For a [chess](https://boardgammon.com/chess/) club, export round, board and result, leaving email addresses and private annotations out of the file.

Build with `gem build csv_column_export.gemspec` and run `ruby test.rb`.
