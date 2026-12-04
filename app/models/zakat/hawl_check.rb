# Reads the daily total of zakatable balances before the Zakat day and finds
# the unbroken run of days at or above that day's nisab which ends on the
# Zakat day. Uses Sure's own balance series, so any edit, import or
# backdated entry that changes the balance history changes this answer too.
#
# `nisab_on` and `weighed_value_on` give, for a date, the nisab and the value
# of the metals valued by weight, so each day uses that day's gold price.
#
# Assumptions: metals valued by weight are held the whole year, and interest
# is not taken out of past days.
class Zakat::HawlCheck
  def initialize(account_ids:, nisab_on:, weighed_value_on:, zakat_date:, currency:)
    @account_ids = account_ids
    @nisab_on = nisab_on
    @weighed_value_on = weighed_value_on
    @zakat_date = zakat_date
    @currency = currency
  end

  def hawl
    reached_on = reached_nisab_on
    days_held = reached_on && (zakat_date - reached_on).to_i

    Zakat::Hawl.new(
      reached_nisab_on: reached_on,
      days_held: days_held,
      complete: days_held.present? && days_held >= Zakat::HAWL_DAYS,
      history_starts_on: history_starts_on,
      rule_id: Zakat::Rules::HAWL_CHECK
    )
  end

  private
    attr_reader :account_ids, :nisab_on, :weighed_value_on, :zakat_date, :currency

    def reached_nisab_on
      days = daily_totals.map { |date, amount| [ date, amount >= nisab_on.call(date) ] }
      return if days.empty? || !days.last.last

      last_below = days.rindex { |_date, above| !above }
      last_below ? days[last_below + 1].first : days.first.first
    end

    def daily_totals
      if account_ids.empty?
        return (window_start..zakat_date).map { |date| [ date, weighed_value_on.call(date) ] }
      end

      series = Balance::ChartSeriesBuilder.new(
        account_ids: account_ids,
        currency: currency,
        period: Period.custom(start_date: window_start, end_date: zakat_date),
        interval: "1 day"
      ).balance_series

      series.values
        .map { |value| [ value.date, value.value.amount + weighed_value_on.call(value.date) ] }
        .sort_by(&:first)
    end

    def window_start
      zakat_date - Zakat::HAWL_LOOKBACK_DAYS
    end

    def history_starts_on
      return if account_ids.empty?

      @history_starts_on ||= Balance.where(account_id: account_ids).minimum(:date)
    end
end
