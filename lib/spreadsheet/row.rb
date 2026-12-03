# frozen_string_literal: true

module Spreadsheet
  Row = Data.define(:cells) do
    def value(column)
      cells[column]
    end

    def text(column)
      present_text(value(column).to_s.strip)
    end

    def texts(columns)
      columns.to_h { |column| [column, text(column)] }.compact
    end

    def number(column)
      cell = value(column)
      return cell.to_i.to_s if cell.is_a?(Numeric) && cell == cell.to_i

      present_text(cell.to_s)
    end

    private

    def present_text(text)
      text unless text.match?(/\A[[:space:]]*\z/)
    end
  end
end
