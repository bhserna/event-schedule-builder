# frozen_string_literal: true

require "phlex"

module Site
  class ActivityList < Phlex::HTML
    def initialize(activities)
      @activities = activities
    end

    def view_template
      ul(class: "activity-list", role: "list") do
        @activities.each { |activity| activity_item(activity) }
      end
    end

    private

    def activity_item(activity)
      li(class: "activity", data: { activity_type: activity.type, tone: activity.tone }) do
        if activity.details.empty?
          div(class: "activity__heading") { activity_heading(activity) }
        else
          details(class: "activity-details") do
            summary(class: "activity__heading") { activity_heading(activity) }
            activity_details(activity.details)
          end
        end
      end
    end

    def activity_heading(activity)
      metadata = activity_metadata(activity)
      span(class: "activity__meta") { plain(metadata) } unless metadata.empty?
      span(class: "activity__title") { plain(activity.title) }
    end

    def activity_metadata(activity)
      schedule = activity.schedule.to_s
      number = activity.number&.sub(/\A#?/, "#")
      type = activity.type if activity.show_type
      [schedule, number, type].compact.reject { |value| value.match?(/\A[[:space:]]*\z/) }.join(" · ")
    end

    def activity_details(fields)
      dl do
        fields.each do |name, value|
          div do
            dt { plain(name) }
            dd { plain(value) }
          end
        end
      end
    end
  end
end
