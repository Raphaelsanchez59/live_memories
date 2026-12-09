require "rails_helper"

# Un concert est terminé 4h après son début (#201)
RSpec.describe Event, "#finished?" do
  include ActiveSupport::Testing::TimeHelpers

  let(:today) { Date.new(2026, 12, 9) }

  around { |example| travel_to(Time.zone.parse("2026-12-09 15:00")) { example.run } }

  it "is finished more than 4h after the start, the same day" do
    expect(Event.new(date: today, start_time: "10:30")).to be_finished
  end

  it "is not finished less than 4h after the start" do
    expect(Event.new(date: today, start_time: "11:30")).not_to be_finished
  end

  it "is not finished before the start" do
    expect(Event.new(date: today, start_time: "20:00")).not_to be_finished
  end

  it "lasts the whole day without a start time" do
    expect(Event.new(date: today, start_time: nil)).not_to be_finished
  end

  it "is finished on a past day and not on a future day" do
    expect(Event.new(date: today - 1, start_time: "20:00")).to be_finished
    expect(Event.new(date: today + 1, start_time: "20:00")).not_to be_finished
  end

  it "is not finished without a date" do
    expect(Event.new(date: nil)).not_to be_finished
  end
end
