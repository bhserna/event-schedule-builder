# frozen_string_literal: true

require_relative "day"

module Spreadsheet
  class Program
    class Error < StandardError; end

    attr_reader :days, :saved_at

    def initialize(sheets, day_sheets:, saved_at:)
      @sheets_by_name = sheets.to_h { |sheet| [sheet.name, sheet] }
      @day_sheets = day_sheets
      @saved_at = saved_at
      @days = build_days!
    end

    def activity_types
      days.flat_map { |day| day.ordered_activities.map(&:type) }.uniq
    end

    private

    def build_days!
      days = @day_sheets.filter_map { |name, schemas| build_day(name, schemas) }
      raise Error, "No se encontraron actividades en el programa" if days.empty?

      days.freeze
    end

    def build_day(name, schemas)
      activities = activities_for_day(name, schemas)
      Day.new(name: name, activities: activities) unless activities.empty?
    end

    def activities_for_day(name, schemas)
      configured_sheets(schemas).flat_map do |sheet, schema|
        activities_for_sheet(sheet, schema, day: name)
      end
    end

    def activities_for_sheet(sheet, schema, day:)
      validate_columns!(sheet, schema)
      sheet.activities(schema: schema, day: day)
    end

    def configured_sheets(schemas)
      schemas.filter_map do |name, schema|
        sheet = @sheets_by_name[name]
        [sheet, schema] if sheet
      end
    end

    def validate_columns!(sheet, schema)
      missing = sheet.missing_columns(schema.required_columns)
      raise Error, "Faltan columnas en la pestaña #{sheet.name}: #{missing.join(', ')}" unless missing.empty?
    end
  end
end
