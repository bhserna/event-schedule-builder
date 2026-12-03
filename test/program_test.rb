# frozen_string_literal: true

require "minitest/autorun"
require_relative "../config/program"

class ProgramTest < Minitest::Test
  def test_reads_named_days_and_sorts_equal_times_by_type_and_source_order
    sheets = {
      "Actos Domingo 15" => [
        { "Horario" => "7:00", "# Acto" => 1, "Actividad" => "Apertura" }
      ],
      "Preparaciones Dom 15" => [
        { "Horario de Preparación" => "7:00", "Horario de Participación" => "08:00",
          "Previo al Acto #" => 1, "Nombre del Acto" => "Montaje" }
      ],
      "Actividades previas Viernes 20" => [ { "Horario" => nil, "Actividad" => "Pestaña no configurada" } ],
      "Actividades previas Sábado 14" => [ { "Horario" => nil, "Actividad" => "Recepción" } ],
      "Actividades previas Domingo 15" => [
        { "Horario" => "7:00", "Actividad" => "Animación" },
        { "Horario" => "7:00", "Actividad" => "Transmisión" },
        { "Horario" => "6:00", "Actividad" => " " },
        { "Horario" => nil, "Actividad" => "Confirmar accesos" }
      ]
    }

    saturday, sunday = parse(sheets)
    assert_equal ["Sábado 14", "Domingo 15"], [saturday.name, sunday.name]
    assert_equal ["Recepción"], saturday.ordered_activities.map(&:title)
    assert_equal ["Confirmar accesos", "Animación", "Transmisión", "Montaje", "Apertura"],
      sunday.ordered_activities.map(&:title)
  end

  def test_uses_the_priority_from_the_assigned_schema_to_break_time_ties
    sheets = {
      "Actividades previas Domingo 15" => [ { "Horario" => "07:00", "Actividad" => "Recepción" } ],
      "Actos Domingo 15" => [ { "Horario" => "07:00", "# Acto" => 1, "Actividad" => "Apertura" } ]
    }
    schemas = Site::CONFIG.day_sheets.fetch("Domingo 15")
    act = schemas.fetch("Actos Domingo 15")
    day_sheets = { "Domingo 15" => schemas.merge("Actos Domingo 15" => act.with(sort_priority: -1)) }

    assert_equal ["Apertura", "Recepción"], parse(sheets, day_sheets: day_sheets).first.ordered_activities.map(&:title)
  end

  def test_keeps_input_order_at_equal_times_without_an_explicit_priority
    schema = Spreadsheet::ActivitySchema.new(
      type: "act", required_columns: ["Horario", "Título"],
      title_column: "Título", schedule_column: "Horario", number_column: nil, detail_columns: {}
    )
    sheets = {
      "Agenda" => [ { "Horario" => "07:00", "Título" => "Recepción" } ],
      "Actos Agenda" => [ { "Horario" => "07:00", "Título" => "Apertura" } ]
    }
    day_sheets = { "Agenda" => { "Agenda" => schema, "Actos Agenda" => schema } }

    assert_equal ["Recepción", "Apertura"], parse(sheets, day_sheets: day_sheets).first.ordered_activities.map(&:title)
  end

  def test_resolves_afternoon_in_source_order_and_resets_context_for_each_sheet
    sheets = {
      "Actos Domingo 15" => [
        { "Horario" => "12:00", "# Acto" => 1, "Actividad" => "Mediodía" },
        { "Horario" => "1:00", "# Acto" => 2, "Actividad" => "Continuación" }
      ],
      "Preparaciones Dom 15" => [
        { "Horario de Preparación" => "8:00", "Previo al Acto #" => 1, "Nombre del Acto" => "Montaje" }
      ],
      "Actos Lunes 16" => [
        { "Horario" => "8:00", "# Acto" => "A1", "Actividad" => "Inicio" }
      ]
    }

    sunday, monday = parse(sheets)
    assert_equal ["08:00", "12:00", "13:00"], sunday.ordered_activities.map { |activity| activity.schedule.to_s }
    assert_equal "08:00", monday.ordered_activities.first.schedule.to_s
  end

  def test_leaves_optional_fields_blank_without_using_participation_time
    sheets = {
      "Actos Domingo 15" => [ { "Horario" => "Por confirmar", "# Acto" => "A1", "Actividad" => "Acto" } ],
      "Preparaciones Dom 15" => [
        { "Horario de Participación" => "7:00", "Previo al Acto #" => " ",
          "Nombre del Acto" => "Preparación", "Pendientes" => " \n " }
      ]
    }

    preparation, act = parse(sheets).first.ordered_activities
    assert_empty preparation.schedule.to_s
    assert_nil preparation.number
    assert_empty preparation.details
    assert_equal "Por confirmar", act.schedule.to_s
    assert_equal "A1", act.number
  end

  def test_requires_at_least_one_activity_from_a_mapped_sheet
    error = assert_raises(Spreadsheet::Program::Error) do
      sheets = { "Actos Viernes 20" => [ { "Horario" => nil, "# Acto" => 1, "Actividad" => "Inicio" } ] }
      parse(sheets)
    end
    assert_match(/No se encontraron actividades en el programa/, error.message)
  end

  def test_reports_missing_columns_for_the_schema_assigned_by_name
    sheets = {
      "Actos Domingo 15" => [ { "Horario" => nil, "# Acto" => 1, "Actividad" => "Inicio" } ],
      "Preparaciones Dom 15" => [ { "Horario" => nil, "# Acto" => 1, "Actividad" => "Columnas equivocadas" } ]
    }

    error = assert_raises(Spreadsheet::Program::Error) { parse(sheets) }
    assert_match(/Faltan columnas en la pestaña Preparaciones Dom 15: Nombre del Acto, Previo al Acto #/, error.message)
  end

  def test_accepts_a_day_with_only_preparations
    sheets = {
      "Preparaciones Lunes 16" => [ { "Previo al Acto #" => 1, "Nombre del Acto" => "Montaje" } ]
    }

    day = parse(sheets).first
    assert_equal "Lunes 16", day.name
    assert_equal ["Preparaciones"], day.ordered_activities.map(&:type)
  end

  def test_accepts_a_program_containing_only_a_custom_activity_type
    schema = Spreadsheet::ActivitySchema.new(
      type: "taller", required_columns: ["Hora", "Tema"],
      title_column: "Tema", schedule_column: "Hora", number_column: nil, detail_columns: {}
    )
    sheets = { "Talleres" => [ { "Hora" => "09:00", "Tema" => "Cerámica" } ] }

    day = parse(sheets, day_sheets: { "Viernes 20" => { "Talleres" => schema } }).first
    assert_equal "Viernes 20", day.name
    assert_equal ["taller"], day.ordered_activities.map(&:type)
    assert_equal ["Cerámica"], day.ordered_activities.map(&:title)
  end

  def test_uses_the_configured_day_order_instead_of_the_workbook_order
    sheets = {
      "Actos Lunes 16" => [ { "Horario" => "08:00", "# Acto" => 1, "Actividad" => "Apertura del lunes" } ],
      "Actos Domingo 15" => [ { "Horario" => "08:00", "# Acto" => 1, "Actividad" => "Apertura del domingo" } ]
    }

    assert_equal ["Domingo 15", "Lunes 16"], parse(sheets).map(&:name)
  end

  def test_matches_the_actual_headers_and_ignores_sheets_without_rows
    sheets = [
      Spreadsheet::Sheet.new(name: "Actos Domingo 15", headers: ["Horario", "# Acto", "Actividad"],
        rows: [Spreadsheet::Row.new(cells: { "Actividad" => "Inicio" })]),
      Spreadsheet::Sheet.new(name: "Preparaciones Lunes 16", headers: ["Nombre del Acto", "Previo al Acto #"], rows: [])
    ]

    days = Spreadsheet::Program.new(sheets, day_sheets: Site::CONFIG.day_sheets, saved_at: Time.utc(2026, 11, 15)).days
    assert_equal ["Domingo 15"], days.map(&:name)
    assert_equal ["Inicio"], days.first.ordered_activities.map(&:title)
  end

  def test_uses_each_sheets_schema_even_when_two_sheets_have_the_same_activity_type
    sheets = {
      "Agenda" => [ { "Horario" => "10:00", "# Acto" => 2, "Título" => "Presentación" } ],
      "Actos Agenda" => [ { "Horario" => "09:00", "# Acto" => 1, "Actividad" => "Inicio" } ]
    }
    act = Site::CONFIG.day_sheets.fetch("Domingo 15").fetch("Actos Domingo 15")
    schemas = {
      "Agenda" => act.with(required_columns: ["Horario", "# Acto", "Título"], title_column: "Título"),
      "Actos Agenda" => act
    }
    day = parse(sheets, day_sheets: { "Jornada de talleres" => schemas }).fetch(0)

    assert_equal "Jornada de talleres", day.name
    assert_equal ["Inicio", "Presentación"], day.ordered_activities.map(&:title)
  end

  private

  def parse(sheets, day_sheets: Site::CONFIG.day_sheets)
    worksheets = sheets.map do |name, rows|
      Spreadsheet::Sheet.new(name: name, headers: rows.flat_map(&:keys).uniq,
        rows: rows.map { |cells| Spreadsheet::Row.new(cells: cells) })
    end
    Spreadsheet::Program.new(worksheets, day_sheets: day_sheets, saved_at: Time.utc(2026, 11, 15)).days
  end
end
