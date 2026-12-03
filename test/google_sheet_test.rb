# frozen_string_literal: true

require "minitest/autorun"
require "minitest/mock"
require "stringio"
require_relative "../config/program"
require_relative "../lib/spreadsheet/google_sheet"

class GoogleSheetTest < Minitest::Test
  URL = "https://docs.google.com/spreadsheets/u/0/d/test_ID/edit?gid=2#gid=2"
  EXPORT_URL = "https://docs.google.com/spreadsheets/d/test_ID/export?format=xlsx"
  FIXTURE = File.join(__dir__, "fixtures", "program.xlsx")

  def test_downloads_the_whole_workbook_and_removes_the_temporary_file
    open_export = lambda do |url, **_options, &consume|
      assert_equal EXPORT_URL, url
      File.open(FIXTURE, "rb", &consume)
    end

    path = nil
    program = URI.stub(:open, open_export) do
      Spreadsheet::GoogleSheet.with_xlsx(URL) do |file|
        path = file
        Spreadsheet.read_program(file, config: Site::CONFIG)
      end
    end

    types = program.days.first.ordered_activities.map(&:type)
    assert_equal ["Actividades previas", "Preparaciones", "Actos"], types
    refute File.exist?(path)
  end

  def test_rejects_a_non_google_url
    error = assert_raises(Spreadsheet::GoogleSheet::Error) do
      Spreadsheet::GoogleSheet.with_xlsx("https://example.com/spreadsheets/d/test_ID/edit") { flunk }
    end
    assert_match(/enlace HTTPS de Google Sheets/, error.message)
  end

  def test_rejects_html_instead_of_a_workbook
    open_export = lambda do |url, **_options, &consume|
      assert_equal EXPORT_URL, url
      consume.call(StringIO.new("<html>Inicia sesión</html>"))
    end

    URI.stub(:open, open_export) do
      error = assert_raises(Spreadsheet::GoogleSheet::Error) do
        Spreadsheet::GoogleSheet.with_xlsx(EXPORT_URL) { flunk }
      end
      assert_match(/Google no devolvió un XLSX/, error.message)
    end
  end

  def test_stops_an_oversized_download
    open_export = lambda do |_url, progress_proc:, **_options|
      progress_proc.call(Spreadsheet::GoogleSheet::MAX_BYTES + 1)
    end

    URI.stub(:open, open_export) do
      error = assert_raises(Spreadsheet::GoogleSheet::Error) do
        Spreadsheet::GoogleSheet.with_xlsx(URL) { flunk }
      end
      assert_match(/límite de 20 MB/, error.message)
    end
  end
end
