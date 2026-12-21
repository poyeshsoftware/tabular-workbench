require 'stringio'
require_relative 'lib/csv_column_export'
def export(text, columns = {'b'=>'label','a'=>'code'})
  dst = StringIO.new
  n = CsvColumnExport.write(StringIO.new(text),dst,columns:columns,separator:';',spreadsheet:true)
  [n, CSV.parse(dst.string)]
end
n, rows = export("a;b;email\n001;\"New\nYork\";private\n002; =2+2;private\n")
raise unless n == 2 && rows == [['label','code'],["New\nYork",'001'],["' =2+2",'002']]
["a;b\nx", 'a;a', 'a', 'a;b;', ''].each do |text|
  begin
    export(text)
    raise 'expected failure'
  rescue ArgumentError
  end
end
puts 'Ruby export checks passed'
