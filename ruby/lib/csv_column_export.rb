# frozen_string_literal: true
require 'csv'

# Project an explicit list of source columns, preserving caller-owned streams.
module CsvColumnExport
  # columns maps input headers to output headers in the desired order.
  def self.write(input, output, columns:, separator: ',', spreadsheet: false)
    raise ArgumentError, 'use different streams' if input.equal?(output)
    raise ArgumentError, 'provide a nonempty mapping' unless columns.is_a?(Hash) && !columns.empty?
    names = columns.values
    if (columns.keys + names).any? { |s| !s.is_a?(String) || s.strip.empty? } || names.uniq != names
      raise ArgumentError, 'expected distinct nonempty names'
    end
    raise ArgumentError, 'unsupported separator' unless [',', ';', "\t", '|'].include?(separator)
    reader = CSV.new(input, col_sep: separator, skip_blanks: true)
    headers = reader.shift
    raise ArgumentError, 'missing headers' unless headers && headers.none? { |s| s.nil? || s.strip.empty? }
    raise ArgumentError, 'duplicate headers' unless headers.uniq == headers
    indices = columns.keys.map { |k| headers.index(k) || raise(ArgumentError, "missing column: #{k}") }
    writer = CSV.new(output, row_sep: "\r\n")
    emit = lambda do |cells|
      writer << cells.map do |v|
        spreadsheet && v && v.match?(/\A(?:[\t\r\n]|[[:space:]]*[=+@-])/) ? "'#{v}" : v
      end
    end
    emit.call(names)
    count = 0
    reader.each do |row|
      raise ArgumentError, "record #{count+2}: wrong width" unless row.size == headers.size
      emit.call(row.values_at(*indices))
      count += 1
    end
    count
  end
end
