# frozen_string_literal: true

require "minitest/autorun"
require_relative "../lib/spreadsheet/row"

class RowTest < Minitest::Test
  def test_keeps_raw_cell_values
    row = Spreadsheet::Row.new(cells: { "Horario" => 27_000 })

    assert_equal 27_000, row.value("Horario")
    assert_nil row.value("Actividad")
  end

  def test_trims_text_without_losing_line_breaks_and_omits_blank_text
    row = Spreadsheet::Row.new(cells: { "Audio" => "  Primera línea\nSegunda línea \n", "Notas" => " \t\n " })

    assert_equal "Primera línea\nSegunda línea", row.text("Audio")
    assert_nil row.text("Notas")
    assert_nil row.text("Contacto")
  end

  def test_returns_only_requested_nonblank_texts_keyed_by_column
    row = Spreadsheet::Row.new(cells: { "Audio" => " Pista ", "Notas" => " ", "Otro" => "No solicitado" })

    assert_equal({ "Audio" => "Pista" }, row.texts(["Audio", "Notas", "Contacto"]))
  end

  def test_formats_whole_numbers_without_changing_text_identifiers
    row = Spreadsheet::Row.new(cells: { "# Acto" => 3.0, "Previo al Acto #" => "A1", "Referencia" => "  " })

    assert_equal "3", row.number("# Acto")
    assert_equal "A1", row.number("Previo al Acto #")
    assert_nil row.number("Referencia")
    assert_nil row.number("Otro")
  end
end
