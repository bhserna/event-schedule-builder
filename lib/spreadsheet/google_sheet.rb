# frozen_string_literal: true

require "open-uri"
require "openssl"
require "socket"
require "tempfile"
require "timeout"

module Spreadsheet
  module GoogleSheet
    class Error < StandardError; end

    MAX_BYTES = 20 * 1024 * 1024
    SHEET_PATH = %r{\A/spreadsheets/(?:u/\d+/)?d/([A-Za-z0-9_-]+)(?:/(?:edit|view|export))?/?\z}

    def self.with_xlsx(url)
      source = export_url(url)
      Tempfile.create(["programa-", ".xlsx"]) do |file|
        file.binmode
        download(source, file)
        file.rewind
        unless file.read(4) == "PK\x03\x04".b
          raise Error, "Google no devolvió un XLSX. Verifica que el enlace permita descargar la hoja sin iniciar sesión."
        end

        yield file.path
      end
    end

    def self.export_url(url)
      uri = URI.parse(url)
      id = uri.path&.match(SHEET_PATH)&.[](1)
      unless uri.scheme == "https" && uri.host == "docs.google.com" && id
        raise Error, "Usa un enlace HTTPS de Google Sheets con la forma /spreadsheets/d/ID/edit."
      end

      "https://docs.google.com/spreadsheets/d/#{id}/export?format=xlsx"
    rescue URI::InvalidURIError
      raise Error, "El enlace de Google Sheets no es válido."
    end

    def self.download(url, file)
      URI.open(url, open_timeout: 10, read_timeout: 30,
        content_length_proc: method(:check_size), progress_proc: method(:check_size)) do |response|
        check_size(IO.copy_stream(response, file, MAX_BYTES + 1))
      end
    rescue OpenURI::HTTPError => error
      raise Error, "Google respondió con HTTP #{error.io.status.first}. Verifica el enlace y los permisos de descarga."
    rescue Timeout::Error, SocketError, IOError, SystemCallError, OpenSSL::SSL::SSLError => error
      raise Error, "No se pudo descargar la hoja de Google: #{error.message}"
    end

    def self.check_size(bytes)
      raise Error, "El XLSX supera el límite de 20 MB." if bytes && bytes > MAX_BYTES
    end

    private_class_method :export_url, :download, :check_size
  end
end
