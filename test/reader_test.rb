# frozen_string_literal: true

require "minitest/autorun"
require_relative "../lib/spreadsheet/reader"

class ReaderTest < Minitest::Test
  def test_reads_sheet_names_headers_and_raw_rows_in_workbook_order
    sheets = Spreadsheet::Reader.read(File.join(__dir__, "fixtures", "program.xlsx"))

    assert_equal ["Actos Domingo 15", "Preparaciones Dom 15", "Actividades previas Domingo 15"], sheets.map(&:name)
    assert_equal ["Horario", "# Acto", "Actividad", "Audio"], sheets.first.headers
    row = sheets.first.rows.fetch(0)
    assert_equal ["10:00", 1, "Acto de prueba", "Pista de prueba"],
      sheets.first.headers.map { |column| row.value(column) }
  end
end
