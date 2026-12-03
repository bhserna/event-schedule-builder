# frozen_string_literal: true

require "roo"
require_relative "row"
require_relative "sheet"

module Spreadsheet
  class Reader
    class Error < StandardError; end

    def self.read(path)
      workbook = Roo::Excelx.new(path)
      workbook.sheets.map do |name|
        worksheet = workbook.sheet(name)
        last_row = worksheet.last_row
        next Sheet.new(name: name, headers: [], rows: []) unless last_row

        headers = worksheet.row(1).map { |value| value.to_s.strip }
        rows = (2..last_row).filter_map do |row_number|
          row = worksheet.row(row_number)
          next if row.all? { |value| value.nil? || value == false || value.to_s.match?(/\A[[:space:]]*\z/) }

          cells = headers.each_with_index.each_with_object({}) do |(header, index), values|
            values[header] = row[index] unless header.empty?
          end
          Row.new(cells: cells)
        end

        Sheet.new(name: name, headers: headers.reject(&:empty?), rows: rows)
      end
    rescue Zip::Error, Roo::FileNotFound, Nokogiri::XML::SyntaxError, ArgumentError, NoMethodError, IOError => error
      raise Error, "El archivo no se pudo leer como XLSX: #{error.message}"
    ensure
      workbook&.close
    end
  end
end
