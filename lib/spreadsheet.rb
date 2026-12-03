# frozen_string_literal: true

require_relative "spreadsheet/configuration"
require_relative "spreadsheet/reader"
require_relative "spreadsheet/program"

module Spreadsheet
  def self.configure
    builder = ConfigurationBuilder.new
    yield builder
    builder.to_config
  end

  def self.read_program(path, config:)
    saved_at = File.mtime(path)
    Program.new(Reader.read(path), day_sheets: config.day_sheets, saved_at: saved_at)
  end
end
