# frozen_string_literal: true

require_relative "activity"

module Spreadsheet
  Sheet = Data.define(:name, :headers, :rows) do
    def missing_columns(columns)
      columns - headers
    end

    def activities(schema:, day:)
      after_noon = false
      rows.filter_map do |row|
        activity = Activity.for_row(row, schema: schema, day: day, after_noon: after_noon)
        next unless activity

        minutes = activity.start_minutes
        after_noon = true if minutes && minutes >= 12 * 60
        activity
      end
    end
  end
end
