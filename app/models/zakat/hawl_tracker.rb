# Walks a daily series of net zakatable wealth against that day's nisab and
# finds each hawl (zakat year).
#
# With :throughout continuity (the majority view) a hawl starts on the first
# day wealth reaches nisab and resets on any day it falls below. With
# :start_and_end (Hanafi) a dip during the year doesn't matter unless wealth is
# lost entirely, but a year that ends below nisab owes nothing and ends. When a
# hawl completes, zakat is due on the wealth held that day and the next hawl
# starts immediately.
class Zakat::HawlTracker
  Event = Data.define(:type, :date, :hawl_started_on, :wealth, :nisab)

  attr_reader :events, :current_start

  def initialize(wealth_by_date:, nisab_by_date:, hawl_days:, continuity: :throughout)
    @wealth_by_date = wealth_by_date
    @nisab_by_date = nisab_by_date
    @hawl_days = hawl_days
    @continuity = continuity
    @events = []
    @current_start = nil
    track
  end

  def due_events = events.select { |e| e.type == :due }
  def reset_events = events.select { |e| e.type == :reset }

  def current_due_on
    current_start && current_start + hawl_days
  end

  private
    attr_reader :wealth_by_date, :nisab_by_date, :hawl_days, :continuity

    def track
      wealth_by_date.keys.sort.each do |date|
        wealth = wealth_by_date[date]
        nisab = nisab_by_date[date]
        next if nisab.nil?

        if wealth >= nisab
          @current_start ||= date
          if year_complete?(date)
            events << Event.new(type: :due, date: date, hawl_started_on: @current_start, wealth: wealth, nisab: nisab)
            @current_start = date
          end
        elsif @current_start && (breaks_hawl?(wealth) || year_complete?(date))
          events << Event.new(type: :reset, date: date, hawl_started_on: @current_start, wealth: wealth, nisab: nisab)
          @current_start = nil
        end
      end
    end

    def breaks_hawl?(wealth)
      continuity == :throughout || wealth <= 0
    end

    def year_complete?(date)
      date - @current_start >= hawl_days
    end
end
