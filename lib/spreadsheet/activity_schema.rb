# frozen_string_literal: true

module Spreadsheet
  ActivitySchema = Data.define(:type, :sort_priority, :required_columns, :title_column, :schedule_column,
    :number_column, :detail_columns, :show_type, :tone) do
    def initialize(sort_priority: 0, show_type: false, tone: nil, **attributes)
      super(sort_priority: sort_priority, show_type: show_type, tone: tone, **attributes)
    end
  end
end
