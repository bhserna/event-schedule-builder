# frozen_string_literal: true

module Spreadsheet
  Day = Data.define(:name, :activities) do
    def ordered_activities
      activities.sort_by.with_index do |activity, position|
        [activity.sort_key, position]
      end
    end
  end
end
