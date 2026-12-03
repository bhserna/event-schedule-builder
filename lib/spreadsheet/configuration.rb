# frozen_string_literal: true

require_relative "activity_schema"

module Spreadsheet
  Configuration = Data.define(:title, :locale, :day_sheets)

  class ConfigurationBuilder
    def initialize
      @title = nil
      @locale = "es"
      @day_sheets = {}
    end

    def title(value)
      @title = value
    end

    def locale(value)
      @locale = value
    end

    def schema(type, sort_priority: 0, show_type: false, tone: nil, &block)
      builder = SchemaBuilder.new
      builder.instance_eval(&block)
      builder.to_schema(type: type, sort_priority: sort_priority, show_type: show_type, tone: tone)
    end

    def day(name, &block)
      sheets = @day_sheets[name] ||= {}
      DayBuilder.new(sheets).instance_eval(&block)
    end

    def to_config
      day_sheets = @day_sheets.transform_values { |sheets| sheets.dup.freeze }.freeze
      Configuration.new(title: @title, locale: @locale, day_sheets: day_sheets)
    end

    class DayBuilder
      def initialize(sheets)
        @sheets = sheets
      end

      def sheet(name, schema:)
        @sheets[name] = schema
      end
    end
    private_constant :DayBuilder

    class SchemaBuilder
      def initialize
        @required_columns = []
        @detail_columns = {}
      end

      def title(column)
        @title_column = require_column(column, true)
      end

      def time(column, required: false)
        @schedule_column = require_column(column, required)
      end

      def number(column, required: false)
        @number_column = require_column(column, required)
      end

      def field(column, as: column, required: false)
        @detail_columns[require_column(column, required)] = as
      end

      def to_schema(type:, sort_priority:, show_type:, tone:)
        raise ArgumentError, "Falta declarar la columna del título para #{type}" unless @title_column

        ActivitySchema.new(
          type: type, sort_priority: sort_priority, required_columns: @required_columns.uniq.freeze,
          title_column: @title_column, schedule_column: @schedule_column, number_column: @number_column,
          detail_columns: @detail_columns.dup.freeze, show_type: show_type, tone: tone
        )
      end

      private

      def require_column(column, required)
        @required_columns << column if required
        column
      end
    end
    private_constant :SchemaBuilder
  end
  private_constant :ConfigurationBuilder
end
