# Reads the daily total of zakatable balances before the Zakat day and finds
# the unbroken run of days at or above the nisab that ends on it. Uses Sure's
# own balance series, so any edit, import or backdated entry that changes the
# balance history changes this answer too.
#
# Assumptions: today's gold price is used for every past day, metals valued by
# weight are held the whole year, and interest is not taken out of past days.
class Zakat::HawlCheck
  def initialize(account_ids:, constant_amount:, nisab_amount:, zakat_date:, currency:)
    @account_ids = account_ids
    @constant_amount = constant_amount
    @nisab_amount = nisab_amount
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
    attr_reader :account_ids, :constant_amount, :nisab_amount, :zakat_date, :currency

    def reached_nisab_on
      totals = daily_totals
      return if totals.empty? || totals.last.last < nisab_amount

      first_below = totals.rindex { |_date, amount| amount < nisab_amount }
      first_below ? totals[first_below + 1].first : totals.first.first
    end

    def daily_totals
      return [ [ zakat_date, constant_amount ] ] if account_ids.empty?

      series = Balance::ChartSeriesBuilder.new(
        account_ids: account_ids,
        currency: currency,
        period: Period.custom(start_date: zakat_date - Zakat::HAWL_LOOKBACK_DAYS, end_date: zakat_date),
        interval: "1 day"
      ).balance_series

      series.values.map { |value| [ value.date, value.value.amount + constant_amount ] }.sort_by(&:first)
    end

    def history_starts_on
      return if account_ids.empty?

      @history_starts_on ||= Balance.where(account_id: account_ids).minimum(:date)
    end
end
