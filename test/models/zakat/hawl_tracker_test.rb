require "test_helper"

class Zakat::HawlTrackerTest < ActiveSupport::TestCase
  setup do
    @start = Date.new(2024, 1, 1)
  end

  test "zakat is due after a full lunar year above nisab" do
    tracker = track(Array.new(400, 10_000), nisab: 5_000)

    due = tracker.due_events.first
    assert_equal @start + 354, due.date
    assert_equal @start, due.hawl_started_on
    assert_equal @start + 354, tracker.current_start
  end

  test "one day below nisab resets the hawl under the majority view" do
    wealth = Array.new(400, 10_000)
    wealth[200] = 4_000
    tracker = track(wealth, nisab: 5_000)

    assert_empty tracker.due_events
    reset = tracker.reset_events.first
    assert_equal @start + 200, reset.date
    assert_equal @start + 201, tracker.current_start
    assert_equal @start + 201 + 354, tracker.current_due_on
  end

  test "a rise in the gold price can push wealth below nisab and reset the hawl" do
    nisab = Array.new(400, 5_000)
    nisab[100] = 12_000
    tracker = track(Array.new(400, 10_000), nisab: nisab)

    assert_equal @start + 100, tracker.reset_events.first.date
    assert_empty tracker.due_events
  end

  test "start and end continuity only breaks when wealth is lost entirely" do
    wealth = Array.new(400, 10_000)
    wealth[200] = 4_000
    tracker = track(wealth, nisab: 5_000, continuity: :start_and_end)

    assert_equal @start + 354, tracker.due_events.first.date
  end

  test "start and end continuity owes nothing for a year that ends below nisab" do
    wealth = Array.new(720, 10_000)
    wealth[354] = 4_000
    tracker = track(wealth, nisab: 5_000, continuity: :start_and_end)

    assert_equal @start + 354, tracker.reset_events.sole.date
    assert_equal @start + 355 + 354, tracker.due_events.sole.date
  end

  test "start and end continuity restarts the year when wealth falls to zero" do
    wealth = Array.new(400, 10_000)
    wealth[200] = 0
    tracker = track(wealth, nisab: 5_000, continuity: :start_and_end)

    assert_empty tracker.due_events
    assert_equal @start + 200, tracker.reset_events.sole.date
    assert_equal @start + 201, tracker.current_start
  end

  test "never reaching nisab starts no hawl" do
    tracker = track(Array.new(400, 1_000), nisab: 5_000)

    assert_nil tracker.current_start
    assert_empty tracker.events
  end

  test "a solar year uses 365 days" do
    tracker = track(Array.new(400, 10_000), nisab: 5_000, hawl_days: 365)

    assert_equal @start + 365, tracker.due_events.first.date
  end

  private
    def track(wealth, nisab:, hawl_days: 354, continuity: :throughout)
      wealth_by_date = wealth.each_with_index.to_h { |w, i| [ @start + i, BigDecimal(w.to_s) ] }
      nisab_by_date = wealth_by_date.keys.each_with_index.to_h do |date, i|
        [ date, BigDecimal((nisab.is_a?(Array) ? nisab[i] : nisab).to_s) ]
      end
      Zakat::HawlTracker.new(wealth_by_date:, nisab_by_date:, hawl_days:, continuity:)
    end
end
