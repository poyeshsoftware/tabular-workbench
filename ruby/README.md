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

## Try an export in memory

```ruby
require 'stringio'
require 'csv_column_export'

source = StringIO.new("name;id;internal_cost\nTea;001;20\nMint;002;35\n")
destination = StringIO.new
count = CsvColumnExport.write(source, destination,
  separator: ';', columns: {'id' => 'SKU', 'name' => 'Product'})
puts destination.string
puts "#{count} records written"
```

The output begins with SKU,Product. It preserves the leading zeros and places the ID first even though name was the first input column. Cost is omitted. A future vendor column is also omitted until you explicitly add it to the mapping.

## Failure handling

Use different streams and open the source as UTF-8 with BOM handling when it comes from a spreadsheet. Header comparisons are exact. Duplicate source names, duplicate output names and absent requested fields raise ArgumentError. A malformed quote can raise CSV::MalformedCSVError. A bad row can appear after valid rows have already been written. Write to a temporary file and rename it only after the call succeeds if other jobs watch the destination.

Install the built file with `gem install --local csv_column_export-0.1.0.gem` if the csv dependency is already installed. Run `ruby -Ilib example.rb` to try the example in a source checkout.
