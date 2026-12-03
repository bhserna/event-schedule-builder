require "minitest/autorun"
require_relative "../lib/spreadsheet/schedule_time"

class ScheduleTimeTest < Minitest::Test
  def test_preserve_trimmed_text_and_order_ranges_by_their_start_time
    schedule = Spreadsheet::ScheduleTime.new(" 10:05–10:20 ")

    assert_equal "10:05–10:20", schedule.to_s
    assert_equal 605, schedule.start_minutes
  end

  def test_interpret_24_hour_times_and_both_common_range_separators
    { "00:00" => 0, "08:30" => 510, "13:00-14:00" => 780, "23:59" => 1439 }.each do |value, expected|
      assert_equal expected, Spreadsheet::ScheduleTime.new(value).start_minutes
    end
  end

  def test_display_am_and_pm_including_midnight_and_noon_in_24_hour_format
    { "09:45 am" => 585, "01:30 pm" => 810, "12:00 am" => 0, "12:00 PM" => 720 }.each do |value, expected|
      schedule = Spreadsheet::ScheduleTime.new(value)

      assert_equal format("%02d:%02d", expected / 60, expected % 60), schedule.to_s
      assert_equal expected, schedule.start_minutes
    end
  end

  def test_convert_excel_time_values_in_seconds_since_midnight
    {
      0 => [ "00:00", 0 ],
      27_000 => [ "07:30", 450 ],
      43_200 => [ "12:00", 720 ],
      86_340 => [ "23:59", 1439 ]
    }.each do |value, (text, minutes)|
      schedule = Spreadsheet::ScheduleTime.new(value)

      assert_equal text, schedule.to_s
      assert_equal minutes, schedule.start_minutes
    end
  end

  def test_interpret_ambiguous_hours_as_afternoon_when_the_sheet_has_passed_noon
    {
      "1:09–1:19" => [ "13:09–13:19", 789 ],
      "2:00–3:50" => [ "14:00–15:50", 840 ],
      7200 => [ "14:00", 840 ]
    }.each do |value, (text, minutes)|
      schedule = Spreadsheet::ScheduleTime.new(value, after_noon: true)

      assert_equal minutes, schedule.start_minutes
      assert_equal text, schedule.to_s
    end
  end

  def test_the_afternoon_context_respects_explicit_am_pm_and_24_hour_values
    { "09:45 am" => 585, "12:00 am" => 0, "01:30 pm" => 810, "12:00" => 720, "14:00" => 840 }.each do |value, expected|
      assert_equal expected, Spreadsheet::ScheduleTime.new(value, after_noon: true).start_minutes
    end
    assert_nil Spreadsheet::ScheduleTime.new("Por confirmar", after_noon: true).start_minutes
  end

  def test_keep_free_text_and_leave_empty_values_without_a_sortable_time
    [ nil, "", "  ", "Por confirmar", "Antes de abrir puertas" ].each do |value|
      schedule = Spreadsheet::ScheduleTime.new(value)

      assert_equal value.to_s.strip, schedule.to_s
      assert_nil schedule.start_minutes
    end
  end

  def test_format_ranges_and_preserve_annotations
    {
      "3:00–08:00 am" => "03:00–08:00",
      "1:30 - 2:45 PM" => "13:30-14:45",
      "11:00 am–1:00 pm" => "11:00–13:00",
      "9:05 (aproximado)" => "09:05 (aproximado)",
      "9:05 pm llegada" => "21:05 llegada",
      "09:00–10:75" => "09:00–10:75"
    }.each do |value, expected|
      assert_equal expected, Spreadsheet::ScheduleTime.new(value).to_s
    end
  end

  def test_explicit_morning_ranges_override_the_afternoon_context
    schedule = Spreadsheet::ScheduleTime.new("3:00–08:00 am", after_noon: true)

    assert_equal "03:00–08:00", schedule.to_s
  end

  def test_invalid_range_endpoints_preserve_the_entire_text_without_preventing_start_time_ordering
    schedule = Spreadsheet::ScheduleTime.new("9:00–25:00 (por confirmar)")

    assert_equal "9:00–25:00 (por confirmar)", schedule.to_s
    assert_equal 540, schedule.start_minutes
  end

  def test_invalid_times_are_preserved_but_not_used_for_ordering
    [ "24:00", "08:60", "10:555", "00:30 am", "13:00 pm", -1, 86_400 ].each do |value|
      schedule = Spreadsheet::ScheduleTime.new(value)

      assert_equal value.to_s, schedule.to_s
      assert_nil schedule.start_minutes
    end
  end
end
