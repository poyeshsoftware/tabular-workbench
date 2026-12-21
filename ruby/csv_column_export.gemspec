Gem::Specification.new do |s|
  s.name = 'csv_column_export'
  s.version = '0.1.0'
  s.authors = ['poyeshsoftware']
  s.summary = 'Stream an explicit selection of renamed CSV columns to a separate output'
  s.files = %w[lib/csv_column_export.rb LICENSE README.md]
  s.homepage = 'https://github.com/poyeshsoftware/tabular-workbench/tree/main/ruby'
  s.license = 'MIT'
  s.required_ruby_version = '>= 3.1'
  s.add_dependency 'csv', '>= 3.2', '< 4'
end
