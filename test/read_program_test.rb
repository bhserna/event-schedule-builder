# frozen_string_literal: true

require "minitest/autorun"
require "fileutils"
require "tmpdir"
require_relative "../config/program"

class ReadProgramTest < Minitest::Test
  FIXTURE = File.join(__dir__, "fixtures", "program.xlsx")

  def test_returns_a_program_object_from_an_xlsx
    Dir.mktmpdir do |dir|
      workbook = File.join(dir, "programa.xlsx")
      FileUtils.cp(FIXTURE, workbook)
      saved_at = Time.utc(2026, 11, 15, 2, 16, 50)
      File.utime(saved_at, saved_at, workbook)

      program = Spreadsheet.read_program(workbook, config: Site::CONFIG)

      assert_instance_of Spreadsheet::Program, program
      assert_equal saved_at, program.saved_at
      assert_equal ["Domingo 15"], program.days.map(&:name)
      activities = program.days.first.ordered_activities
      assert_equal ["Actividades previas", "Preparaciones", "Actos"], activities.map(&:type)
      assert_equal ["Revisión de prueba", "Preparar el escenario", "Acto de prueba"], activities.map(&:title)
      assert_equal ["", "09:15", "10:00"], activities.map { |activity| activity.schedule.to_s }
      assert_equal [nil, "1", "1"], activities.map(&:number)
      assert_equal [
        { "Contacto" => "Equipo de ejemplo", "Notas" => "Línea uno\nLínea dos <b> & \#{texto}" },
        { "Tramoya" => "Mover atril" }, { "Audio" => "Pista de prueba" }
      ], activities.map(&:details)
      assert_equal ["programa.xlsx"], Dir.children(dir)
    end
  end

  def test_reads_an_xlsx_with_schemas_declared_in_the_dsl
    days = Spreadsheet.read_program(FIXTURE, config: workshop_config).days

    assert_equal ["Jornada de talleres"], days.map(&:name)
    activities = days.first.ordered_activities
    assert_equal %w[taller taller], activities.map(&:type)
    assert_equal ["Revisión de prueba", "Acto de prueba"], activities.map(&:title)
    assert_equal [{ "A cargo de" => "Equipo de ejemplo" }, { "Audio" => "Pista de prueba" }], activities.map(&:details)
  end

  def test_defaults_to_spanish_when_no_locale_is_configured
    assert_equal "es", workshop_config.locale
  end

  def test_reports_missing_required_headers_declared_in_the_dsl
    error = assert_raises(Spreadsheet::Program::Error) { Spreadsheet.read_program(FIXTURE, config: required_config) }
    assert_equal "Faltan columnas en la pestaña Actos Domingo 15: Tema, Hora, Número, Materiales", error.message
  end

  def test_rejects_an_invalid_xlsx
    Dir.mktmpdir do |dir|
      workbook = File.join(dir, "programa.xlsx")
      File.write(workbook, "No es un XLSX")

      error = assert_raises(Spreadsheet::Reader::Error) do
        Spreadsheet.read_program(workbook, config: Site::CONFIG)
      end
      assert_match(/no se pudo leer como XLSX/i, error.message)
    end
  end

  private

  def workshop_config
    Spreadsheet.configure do |program|
      workshop = program.schema("taller") do
        title "Actividad"
        time "Horario", required: true
        number "# Acto"
        field "Audio"
        field "Contacto", as: "A cargo de"
      end

      program.day "Jornada de talleres" do
        sheet "Actos Domingo 15", schema: workshop
        sheet "Actividades previas Domingo 15", schema: workshop
      end
    end
  end

  def required_config
    Spreadsheet.configure do |program|
      workshop = program.schema("taller") do
        title "Tema"
        time "Hora", required: true
        number "Número", required: true
        field "Materiales", as: "Qué llevar", required: true
        field "Notas"
      end
      program.day "Jornada de talleres" do
        sheet "Actos Domingo 15", schema: workshop
      end
    end
  end
end
