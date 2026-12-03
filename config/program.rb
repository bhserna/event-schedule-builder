# frozen_string_literal: true

require_relative "../lib/spreadsheet"

module Site
  # Keep the worksheet declarations together so the configuration can be read in one place.
  CONFIG = Spreadsheet.configure do |program| # rubocop:disable Metrics/BlockLength
    program.title "Programa de la Ultreya"

    act = program.schema("Actos", sort_priority: 2) do
      time "Horario", required: true
      number "# Acto", required: true
      title "Actividad"

      field "Audio"
      field "Video / Pantalla"
      field "Anillo"
      field "Iluminación"
      field "Efectos Especiales", as: "Efectos especiales"
      field "Archivos Pendientes", as: "Archivos pendientes"
      field "Archivos Listos", as: "Archivos listos"
    end

    preparation = program.schema("Preparaciones", sort_priority: 1, show_type: true, tone: "blue") do
      title "Nombre del Acto"
      time "Horario de Preparación"
      number "Previo al Acto #", required: true

      field "Actividad para Actos Previos", as: "Actos previos"
      field "Actividad para Tramoya", as: "Tramoya"
      field "Actividad para Ambientación Coro Arcoiris", as: "Ambientación / Coro Arcoiris"
      field "Pendientes"
    end

    prior_activity = program.schema("Actividades previas", show_type: true, tone: "amber") do
      time "Horario", required: true
      title "Actividad"

      field "Responsables"
      field "Contacto"
      field "Notas"
    end

    program.day "Sábado 14" do
      sheet "Actividades previas Sábado 14", schema: prior_activity
    end

    program.day "Domingo 15" do
      sheet "Actos Domingo 15", schema: act
      sheet "Preparaciones Dom 15", schema: preparation
      sheet "Actividades previas Domingo 15", schema: prior_activity
    end

    program.day "Lunes 16" do
      sheet "Actos Lunes 16", schema: act
      sheet "Preparaciones Lunes 16", schema: preparation
    end
  end
end
