# frozen_string_literal: true

require_relative "schedule_time"

module Spreadsheet
  class Activity < Data.define(:day, :type, :sort_priority, :title, :schedule, :number, :details, :show_type, :tone)
    def self.for_row(row, schema:, day:, after_noon:)
      title = row.text(schema.title_column)
      return unless title

      new(
        day: day, type: schema.type, sort_priority: schema.sort_priority, title: title,
        schedule: ScheduleTime.new(row.value(schema.schedule_column), after_noon: after_noon),
        number: schema.number_column && row.number(schema.number_column),
        details: row.texts(schema.detail_columns.keys).transform_keys(schema.detail_columns),
        show_type: schema.show_type, tone: schema.tone
      )
    end

    def start_minutes
      schedule.start_minutes
    end

    def sort_key
      [start_minutes || -1, sort_priority]
    end
  end
end
