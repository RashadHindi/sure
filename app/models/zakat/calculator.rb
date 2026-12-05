# Computes a user's zakat from the daily balances Sure already keeps. Nothing
# is cached: balances are re-materialized whenever entries are added, edited,
# deleted or imported (including in past months), so each calculation reflects
# the latest records.
class Zakat::Calculator
  # COMEX gold futures (the nisab price source) start trading here.
  GOLD_HISTORY_START = Date.new(2000, 9, 1)
  MONTHS_SHOWN = 12
  # Transactions in a category matching this (case-insensitive) are zakat payments.
  PAYMENT_CATEGORY_PATTERN = "zakat|zakah|زكا".freeze
  CHART_YEARS = 2

  # records_repayments: whether repayments of this money owed to the user owe zakat of their own.
  Line = Data.define(:account, :treatment, :source, :balance, :value, :counted, :notes, :records_repayments)
  # years: how many years of zakat the repayment owes (one, or each full year the debt was owed).
  Receipt = Data.define(:receipt, :value, :years, :zakat)
  Payment = Data.define(:entry, :date, :value)
  # wealth is after subtracting unpaid_zakat, the zakat still owed that day from earlier zakat dates.
  Due = Data.define(:date, :hawl_started_on, :wealth, :unpaid_zakat, :nisab, :zakat, :paid, :tracked) do
    def outstanding = tracked ? [ zakat - paid, 0 ].max : BigDecimal("0")

    def payment_status
      return :not_tracked unless tracked
      return :paid if paid >= zakat
      paid.positive? ? :partial : :unpaid
    end
  end
  Month = Data.define(:month_end, :wealth, :nisab, :above_nisab, :estimate)
  Result = Data.define(
    :as_of, :currency, :rules, :status, :lines, :receipts, :wealth, :zakatable_assets, :deductions,
    :unpaid_zakat, :nisab, :gold_price_per_gram, :gold_price_date, :hawl_started_on, :hawl_due_on, :projected_zakat,
    :receipts_zakat, :last_due, :resets, :monthly, :series, :warnings, :history_starts_on,
    :dues, :payments, :outstanding, :paid_in_advance, :payment_category_found, :payments_tracked_from
  ) do
    def above_nisab? = status == :in_hawl

    # The one-line answer the page leads with.
    def headline
      return :no_gold_price if status == :no_gold_price
      return :outstanding if outstanding.positive?
      # Only a method that ignores mid-year dips keeps a zakat year running below nisab.
      return :below_nisab_hawl_running if status == :below_nisab && hawl_due_on
      return :below_nisab if status == :below_nisab
      last_due&.payment_status == :paid ? :all_paid : :in_hawl
    end

    def next_zakat = [ projected_zakat + receipts_zakat - paid_in_advance, 0 ].max
    def counted_lines = lines.select { |l| l.counted.positive? }
    def deducted_lines = lines.select { |l| l.counted.negative? }
    def exempt_lines = lines.select { |l| l.counted.zero? }
  end

  attr_reader :user, :as_of

  def initialize(user, as_of: Date.current)
    @user = user
    @as_of = as_of
    @warnings = []
    @rate_cache = {}
  end

  def result
    @result ||= build_result
  end

  private
    attr_reader :warnings

    def build_result
      tracker = Zakat::HawlTracker.new(
        wealth_by_date: wealth_series,
        nisab_by_date: nisab_series,
        hawl_days: rules.hawl_days,
        continuity: rules.hawl_continuity
      )

      dues, payments, advance = dues_with_payments(tracker)
      outstanding = dues.sum(BigDecimal("0"), &:outstanding)
      unpaid_zakat = rules.deduct_unpaid_zakat? ? outstanding : BigDecimal("0")

      today_lines = lines_on(as_of)
      zakatable = today_lines.select { |l| l.counted.positive? }.sum(BigDecimal("0"), &:counted)
      deductions = -today_lines.select { |l| l.counted.negative? }.sum(BigDecimal("0"), &:counted) + unpaid_zakat
      wealth = zakatable - deductions
      nisab = nisab_series[as_of]
      status = if nisab.nil? then :no_gold_price
      elsif wealth >= nisab then :in_hawl
      else :below_nisab
      end

      hawl_start = tracker.current_start
      flag_limited_history(hawl_start, tracker)
      receipts = receipt_lines(tracker)

      Result.new(
        as_of: as_of,
        currency: currency,
        rules: rules,
        status: status,
        lines: today_lines,
        receipts: receipts,
        wealth: wealth,
        zakatable_assets: zakatable,
        deductions: deductions,
        unpaid_zakat: unpaid_zakat,
        nisab: nisab,
        gold_price_per_gram: nisab && nisab / rules.nisab_grams,
        gold_price_date: GoldPrice.where(date: ..as_of).maximum(:date),
        hawl_started_on: hawl_start,
        hawl_due_on: tracker.current_due_on,
        projected_zakat: status == :in_hawl ? (wealth * rules.rate).round(2) : BigDecimal("0"),
        receipts_zakat: receipts.sum(BigDecimal("0"), &:zakat),
        last_due: dues.last,
        resets: tracker.reset_events.last(5),
        monthly: monthly_breakdown(dues, payments),
        series: series_for_chart,
        warnings: warnings.uniq,
        history_starts_on: history_starts_on,
        dues: dues.reverse,
        payments: payments,
        outstanding: outstanding,
        paid_in_advance: advance,
        payment_category_found: payment_category_ids.any?,
        payments_tracked_from: tracked_from(tracker)
      )
    end

    def profile
      @profile ||= user.zakat_profile || user.build_zakat_profile
    end

    def rules
      @rules ||= profile.methodology_rules
    end

    def currency
      user.family.currency
    end

    # The hawl chain can only be anchored at a reset, so the series starts at
    # the user's first record (bounded by available gold prices), with at
    # least the charted years.
    def start_date
      @start_date ||= begin
        first_record = [ history_starts_on, accounts.map { |a| a.created_at.to_date }.min ].compact.min
        [ [ first_record || as_of, as_of - CHART_YEARS * rules.hawl_days ].min, GOLD_HISTORY_START ].max
      end
    end

    def dates
      start_date..as_of
    end

    def accounts
      @accounts ||= user.finance_accounts.visible.includes(:accountable).to_a
    end

    def settings
      @settings ||= user.zakat_account_settings.index_by(&:account_id)
    end

    def treatment_for(account)
      settings[account.id]&.treatment || Zakat::Treatment.default_for(account)
    end

    def doubtful_debt?(account)
      setting = settings[account.id]
      treatment_for(account) == "receivable" && setting.present? && !setting.debtor_can_pay
    end

    # A repayment owes zakat of its own when the debt wasn't counted every year: a
    # doubtful debt, or any money lent under a method that doesn't count loans yearly.
    def receipt_owes_zakat?(account)
      return false unless treatment_for(account) == "receivable"

      !rules.receivables_counted_yearly? || doubtful_debt?(account)
    end

    # { account_id => { date => balance in account currency } }, forward-filled.
    def balances
      @balances ||= begin
        rows = Balance.joins(:account)
                      .where(account_id: accounts.map(&:id))
                      .where("balances.currency = accounts.currency")
                      .where(date: ..as_of)
                      .where("balances.date >= ?", start_date - 31)
                      .order(:date)
                      .pluck(:account_id, :date, :end_balance)
        prior = Balance.joins(:account)
                       .where(account_id: accounts.map(&:id))
                       .where("balances.currency = accounts.currency")
                       .where("balances.date < ?", start_date - 31)
                       .select("DISTINCT ON (balances.account_id) balances.account_id, balances.end_balance")
                       .order("balances.account_id, balances.date DESC")
                       .to_h { |b| [ b.account_id, b.end_balance ] }

        by_account = rows.group_by(&:first)
        accounts.to_h do |account|
          known = (by_account[account.id] || []).to_h { |_, date, value| [ date, value ] }
          [ account.id, fill_forward(account, known, prior[account.id]) ]
        end
      end
    end

    def fill_forward(account, known, prior)
      if known.empty? && prior.nil?
        # Not materialized yet: treat the current balance as held since the account was created.
        since = account.created_at.to_date
        return dates.to_h { |d| [ d, d >= since ? account.balance.to_d : BigDecimal("0") ] }
      end

      last = prior
      dates.to_h do |date|
        last = known[date] if known.key?(date)
        [ date, last || BigDecimal("0") ]
      end
    end

    def history_starts_on
      @history_starts_on ||= Balance.where(account_id: accounts.map(&:id)).minimum(:date)
    end

    # Converts at the month-end rate (or as_of for the current month) to keep
    # provider lookups bounded across years of daily values.
    def to_family_currency(amount, from, date)
      return amount if from == currency || amount.zero?
      rate = rate_for(from, [ date.end_of_month, as_of ].min)
      rate ? amount * rate : nil
    end

    def rate_for(from, date)
      @rate_cache.fetch([ from, date ]) do
        rate = ExchangeRate.find_or_fetch_rate(from: from, to: currency, date: date)&.rate
        warnings << [ :missing_rate, from ] unless rate
        @rate_cache[[ from, date ]] = rate
      end
    end

    # Under a method where debts don't reduce zakat, what the user owes (overdrafts
    # included) counts as nothing.
    def counted_value(account, treatment, value)
      counted = treatment_value(account, treatment, value)
      counted.negative? && !rules.deduct_debts? ? BigDecimal("0") : counted
    end

    def treatment_value(account, treatment, value)
      setting = settings[account.id]
      case treatment
      when "cash", "crypto", "shares_trading", "trade_goods", "gold_investment"
        value
      when "shares_long_term"
        percent = setting&.zakatable_percent
        percent ? value * percent / 100 : value
      when "personal_jewelry"
        rules.personal_jewelry_zakatable? ? value : BigDecimal("0")
      when "receivable"
        rules.receivables_counted_yearly? && debtor_can_pay?(setting) ? value : BigDecimal("0")
      when "debt_current"
        -value
      when "debt_long_term"
        due = annual_instalments(account, setting)
        due ? -[ value, due ].min : BigDecimal("0")
      else
        BigDecimal("0")
      end
    end

    def debtor_can_pay?(setting) = setting.nil? || setting.debtor_can_pay

    # Under a method that sets debts against belongings first: what this account
    # could pay toward them. Belongings are non-zakatable things that could be
    # sold to repay a debt, plus money lent to someone who can pay it back.
    def belongings_value(account, treatment, value)
      return BigDecimal("0") unless value.positive?

      case treatment
      when "personal_use", "rental_property" then value
      when "personal_jewelry" then rules.personal_jewelry_zakatable? ? BigDecimal("0") : value
      when "receivable" then !rules.receivables_counted_yearly? && debtor_can_pay?(settings[account.id]) ? value : BigDecimal("0")
      else BigDecimal("0")
      end
    end

    # Covers the largest debts first, so each debt line shows what is still subtracted.
    def offset_debts_by_belongings(lines)
      cover = lines.sum(BigDecimal("0")) { |l| belongings_value(l.account, l.treatment, l.value) }
      lines.sort_by(&:counted).map do |line|
        next line unless line.counted.negative? && cover.positive?

        covered = [ cover, -line.counted ].min
        cover -= covered
        note = covered == -line.counted ? :covered_by_belongings : :partly_covered_by_belongings
        line.with(counted: line.counted + covered, notes: line.notes + [ note ])
      end
    end

    # Next 12 months of instalments, in family currency.
    def annual_instalments(account, setting)
      @annual_instalments ||= {}
      @annual_instalments.fetch(account.id) do
        native = setting&.annual_due_amount
        native ||= account.accountable.try(:monthly_payment)&.amount&.*(rules.long_term_debt_months)
        @annual_instalments[account.id] = native && to_family_currency(native.to_d, account.currency, as_of)
      end
    end

    def lines_on(date)
      lines = accounts.map do |account|
        treatment = treatment_for(account)
        native = balances.dig(account.id, date) || BigDecimal("0")
        value = to_family_currency(native, account.currency, date)
        notes = []
        counted = if value.nil?
          notes << :missing_rate
          BigDecimal("0")
        else
          counted_value(account, treatment, value)
        end
        notes << :negative_balance if account.asset? && native.negative? && counted.negative?
        notes.concat(line_notes(account, treatment))
        Line.new(account: account, treatment: treatment, source: rules.treatment_source(treatment),
                 balance: Money.new(native, account.currency), value: value || BigDecimal("0"), counted: counted, notes: notes,
                 records_repayments: rules.zakat_on_debt_receipts? && receipt_owes_zakat?(account))
      end
      lines = offset_debts_by_belongings(lines) if rules.debts_offset_by_belongings?
      lines.sort_by { |l| [ -l.counted.abs, l.account.name ] }
    end

    def line_notes(account, treatment)
      setting = settings[account.id]
      notes = []
      notes << :default_treatment unless setting
      notes << :long_term_percent_missing if treatment == "shares_long_term" && setting&.zakatable_percent.nil?
      notes << :instalments_missing if treatment == "debt_long_term" && rules.deduct_debts? && annual_instalments(account, setting).nil?
      # A method that never counts loans yearly says so in the rule itself.
      if treatment == "receivable" && rules.receivables_counted_yearly? && setting && !setting.debtor_can_pay
        notes << (rules.zakat_on_debt_receipts? ? :doubtful_debt : :doubtful_debt_joins_cash)
      end
      notes << :no_ruling if treatment == "crypto"
      notes
    end

    # Daily net zakatable wealth in family currency. Under a method that sets debts
    # against belongings, only debts beyond that day's belongings are subtracted.
    def wealth_series
      @wealth_series ||= begin
        offset = rules.debts_offset_by_belongings?
        series = dates.to_h { |d| [ d, BigDecimal("0") ] }
        debts = Hash.new(BigDecimal("0"))
        belongings = Hash.new(BigDecimal("0"))
        accounts.each do |account|
          treatment = treatment_for(account)
          balances[account.id].each do |date, native|
            value = to_family_currency(native, account.currency, date)
            next unless value

            counted = counted_value(account, treatment, value)
            if offset && counted.negative?
              debts[date] += counted
              next
            end
            series[date] += counted
            belongings[date] += belongings_value(account, treatment, value) if offset
          end
        end
        series.each_key { |date| series[date] += [ debts[date] + belongings[date], BigDecimal("0") ].min } if offset
        series
      end
    end

    def nisab_series
      @nisab_series ||= begin
        usd = GoldPrice.daily_usd_series(start_date: start_date, end_date: as_of)
        warnings << [ :no_gold_price ] if usd.empty?
        usd.filter_map do |date, per_gram|
          value = to_family_currency(per_gram * rules.nisab_grams, "USD", date)
          [ date, value ] if value
        end.to_h
      end
    end

    # Collected doubtful debts owe zakat in the hawl they arrive: one year, or
    # every full year the debt was owed, each year's zakat coming off the amount
    # before the next. A method may instead zakat them with the user's other
    # money. A debt the debtor can pay is already counted every year through
    # its balance (unless the method doesn't count loans yearly), so repayments
    # recorded on it would count the money twice.
    def receipt_lines(tracker)
      return [] unless rules.zakat_on_debt_receipts?

      since = tracker.due_events.last&.date || (as_of - rules.hawl_days)
      receipts = user.zakat_debt_receipts.where(received_on: (since + 1)..as_of).includes(:account)
      receipts.select { |receipt| receipt_owes_zakat?(receipt.account) }.map do |receipt|
        value = to_family_currency(receipt.amount, receipt.currency, receipt.received_on) || BigDecimal("0")
        years = receipt_years(receipt)
        Receipt.new(receipt: receipt, value: value, years: years, zakat: (value * (1 - (1 - rules.rate)**years)).round(2))
      end
    end

    # Full zakat years from the debt's first record in Sure to its repayment.
    def receipt_years(receipt)
      return 1 if rules.debt_receipt_zakat == :one_year

      owed_since = debt_started_on[receipt.account_id] || receipt.account.created_at.to_date
      [ (receipt.received_on - owed_since).to_i / rules.hawl_days, 0 ].max
    end

    def debt_started_on
      @debt_started_on ||= Entry.where(account_id: user.zakat_debt_receipts.select(:account_id)).group(:account_id).minimum(:date)
    end

    # Dues before this date are assumed settled outside the app; by default
    # only the latest zakat date onward is tracked.
    def tracked_from(tracker)
      profile.payments_tracked_from || tracker.due_events.last&.date || as_of
    end

    # Applies zakat payments to the oldest tracked due first. Payments made
    # before a due date count toward it (paying early is allowed once nisab is
    # reached); anything left over is paid in advance toward the next due.
    # When the method treats unpaid zakat as a debt, each zakat date subtracts
    # what earlier tracked dues still owed that day; a year left below nisab by
    # it owes nothing.
    def dues_with_payments(tracker)
      from = tracked_from(tracker)
      first_tracked = tracker.due_events.find { |e| e.date >= from }
      payments = zakat_payments(since: first_tracked&.hawl_started_on || tracker.current_start || from)
      remaining = [ payments.sum(BigDecimal("0"), &:value), BigDecimal("0") ].max

      dues = []
      tracker.due_events.each do |event|
        tracked = event.date >= from
        unpaid = tracked ? unpaid_zakat_on(event.date, dues, payments) : BigDecimal("0")
        wealth = event.wealth - unpaid
        zakat = wealth >= event.nisab ? (wealth * rules.rate).round(2) : BigDecimal("0")
        paid = tracked ? [ remaining, zakat ].min : BigDecimal("0")
        remaining -= paid
        dues << Due.new(date: event.date, hawl_started_on: event.hawl_started_on, wealth: wealth, unpaid_zakat: unpaid,
                        nisab: event.nisab, zakat: zakat, paid: paid, tracked: tracked)
      end

      [ dues, payments, remaining ]
    end

    # Zakat from tracked dues before this date not yet paid by it (oldest first).
    def unpaid_zakat_on(date, dues, payments)
      return BigDecimal("0") unless rules.deduct_unpaid_zakat?

      owed = dues.select { |d| d.tracked && d.date < date }.sum(BigDecimal("0"), &:zakat)
      return BigDecimal("0") unless owed.positive?

      paid = payments.select { |p| p.date <= date }.sum(BigDecimal("0"), &:value)
      [ owed - paid, BigDecimal("0") ].max
    end

    def payment_category_ids
      @payment_category_ids ||= user.family.categories.where("categories.name ~* ?", PAYMENT_CATEGORY_PATTERN).pluck(:id)
    end

    # Outflows (positive amounts) in a zakat category from accounts in the user's finances.
    def zakat_payments(since:)
      return [] if payment_category_ids.empty?

      Entry.joins("INNER JOIN transactions ON transactions.id = entries.entryable_id")
           .where(entryable_type: "Transaction", account_id: accounts.map(&:id), excluded: false)
           .where(transactions: { category_id: payment_category_ids })
           .where(date: since..as_of)
           .order(:date)
           .map { |entry| Payment.new(entry: entry, date: entry.date, value: to_family_currency(entry.amount.to_d, entry.currency, entry.date) || BigDecimal("0")) }
    end

    # What zakat would be if the zakat date fell at each month end (an estimate),
    # plus how wealth compared with that day's nisab.
    def monthly_breakdown(dues, payments)
      (0...MONTHS_SHOWN).map do |offset|
        month_end = [ (as_of << offset).end_of_month, as_of ].min
        wealth = (wealth_series[month_end] || BigDecimal("0")) - unpaid_zakat_on(month_end, dues, payments)
        nisab = nisab_series[month_end]
        above = nisab.present? && wealth >= nisab
        Month.new(month_end: month_end, wealth: wealth, nisab: nisab, above_nisab: above,
                  estimate: above ? (wealth * rules.rate).round(2) : BigDecimal("0"))
      end.reverse
    end

    def series_for_chart
      chart_start = as_of - CHART_YEARS * rules.hawl_days
      wealth_series.select { |date, _| date >= chart_start }.map do |date, wealth|
        { date: date.iso8601, wealth: wealth.to_f.round(2), nisab: nisab_series[date]&.to_f&.round(2) }
      end
    end

    # A hawl that starts on the first day we can see may really have started earlier.
    def flag_limited_history(hawl_start, tracker)
      visible_from = [ history_starts_on || as_of, start_date ].max
      starts = [ hawl_start, *tracker.due_events.map(&:hawl_started_on) ].compact
      warnings << [ :limited_history, visible_from ] if starts.any? { |d| d <= visible_from + 1 }
    end
end
