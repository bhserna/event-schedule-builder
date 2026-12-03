# frozen_string_literal: true

require "time"
require_relative "activity_list"

module Site
  class IndexPage < Phlex::HTML
    def initialize(program:, config:, texts:)
      @program = program
      @texts = texts
      @page_title = config.title || text_for("default_title")
      @locale = config.locale
    end

    def view_template
      doctype
      html(lang: @locale) do
        head { page_head }
        body do
          main(class: "page page--wide") do
            page_header
            div(class: "toolbar") do
              day_tabs
              activity_filter
            end
            @program.days.each.with_index(1) { |day, index| day_section(day, index) }
          end
        end
      end
    end

    private

    def page_head
      meta(charset: "utf-8")
      meta(name: "viewport", content: "width=device-width, initial-scale=1")
      title { plain(@page_title) }
      link(rel: "stylesheet", href: "styles.css")
      %w[day-picker.js activity-filter.js saved-at.js offline.js].each { |path| script(src: path, defer: true) }
    end

    def page_header
      header(class: "page__header page__header--flush") do
        h1 { plain(@page_title) }
        saved_at_notice
        p(class: "offline-status", data: { offline_status: true }, role: "status", hidden: true) do
          plain(text_for("offline_available"))
        end
      end
    end

    def saved_at_notice
      saved_at = @program.saved_at.getutc
      p(class: "program-source") do
        plain("#{text_for('saved_at_intro')} ")
        time(datetime: saved_at.iso8601, data: { saved_at: true }) { plain(date_label(saved_at)) }
        plain(".")
      end
    end

    def date_label(time)
      text_for("saved_at_format") % {
        day: time.day, month: text_for("months").fetch(time.month - 1), year: time.year, time: time.strftime("%H:%M")
      }
    end

    def day_tabs
      nav(class: "tabs", data: { day_picker: true }, aria: { label: text_for("program_days") }) do
        @program.days.each.with_index(1) do |day, index|
          a(class: "tabs__item", href: "##{day_id(index)}") { plain(day.name) }
        end
      end
    end

    def activity_filter
      div(class: "activity-filter", data: { activity_filter: true }, hidden: true) do
        select(aria: { label: text_for("activity_filter") }) do
          option(value: "") { plain(text_for("all_activities")) }
          @program.activity_types.each do |type|
            option(value: type) { plain(type) }
          end
        end
      end
    end

    def day_section(day, index)
      section(class: "program-day", id: day_id(index), aria: { label: day.name }, data: { activity_list: true }) do
        render ActivityList.new(day.ordered_activities)
        p(class: "activity-empty", data: { no_activities: true }, hidden: true) do
          plain(text_for("no_matching_activities"))
        end
      end
    end

    def day_id(index)
      "dia-#{index}"
    end

    def text_for(key)
      @texts.fetch(key)
    end
  end
end
