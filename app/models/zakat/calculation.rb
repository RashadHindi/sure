# Zakat on what a family (or one member, when a user is given) owns on the
# Zakat day. Reads Sure's balances, entries and stored exchange rates (gold
# and silver prices included); never writes and never calls a provider, so it
# is safe to run on a page.
#
#   Zakat::Calculation.new(family:, settings:, account_settings:, user:).result
#
# `settings` answers the methods of Zakat::Settings; `account_settings` maps
# account ids to objects that answer the methods of Zakat::AccountSetting.
# A gold or silver price in the settings replaces the market price.
class Zakat::Calculation
  def initialize(family:, settings:, account_settings: {}, user: nil)
    @family = family
    @settings = settings
    @account_settings = account_settings.transform_keys(&:to_s)
    @user = user
    @warnings = []
    @holdings_by_weight = []
  end

  def result
    @result ||= build_result
  end

  private
    attr_reader :family, :settings, :account_settings, :user, :warnings, :holdings_by_weight

    def build_result
      lines = accounts.map { |account| line_for(account) }
      interest = interest_to_purify(lines)
      cash_total = sum_included(lines.select { |l| l.category == "cash" })
      interest_excluded = [ interest, cash_total ].min
      zakatable = sum_included(lines) - interest_excluded

      nisab = build_nisab
      status = if !nisab.configured? then :not_configured
      elsif zakatable >= nisab.amount.amount then :due
      else :below_nisab
      end

      hawl = nisab.configured? ? build_hawl(lines) : nil

      Zakat::Result.new(
        status: status,
        currency: currency,
        zakat_date: zakat_date,
        suggested_zakat_date: suggested_zakat_date(hawl),
        nisab: nisab,
        hawl: hawl,
        zakatable_total: money(zakatable),
        interest_excluded: money(interest_excluded),
        interest_to_purify: money(interest),
        rate: Zakat::RATE,
        zakat_due: money(status == :due ? zakatable * Zakat::RATE : 0),
        lines: lines,
        warnings: warnings,
        monthly: []
      )
    end

    def currency
      family.currency
    end

    def zakat_date
      @zakat_date ||= settings.zakat_date || Date.current
    end

    def accounts
      @accounts ||= begin
        scope = family.accounts.visible.included_in_reports
        scope = scope.included_in_finances_for(user) if user
        scope.includes(:accountable).order(:name).to_a
      end
    end

    def sum_included(lines)
      lines.select(&:included?).sum(BigDecimal("0")) { |l| l.included_amount.amount }
    end

    # --- One line per account ---

    def line_for(account)
      setting = account_settings[account.id.to_s]
      category = Zakat::AccountClassifier.new(account, setting).category

      return debt_line(account) if account.classification == "liability"
      return unclassified_line(account) if category.nil?

      rule = Zakat::Rules.for(category)
      value, explanation = value_for(account, category, setting, counted: rule[:kind] == :included)

      if value.nil?
        warn(:missing_exchange_rate, account, currency: account.currency, name: account.name)
        return line(account, :excluded, category, nil, 0, Zakat::Rules::MISSING_RATE)
      end

      warn(:not_supported_yet, account, name: account.name) if rule[:kind] == :unsupported
      included = rule[:kind] == :included ? [ value, 0 ].max : 0
      line(account, rule[:kind], category, value, included, rule[:rule_id], explanation)
    end

    def debt_line(account)
      value = balance_in_currency(account)
      line(account, :info, nil, value&.abs, 0, Zakat::Rules::DEBTS)
    end

    def unclassified_line(account)
      warn(:unclassified_account, account, name: account.name)
      line(account, :unsupported, nil, balance_in_currency(account), 0, Zakat::Rules::UNCLASSIFIED)
    end

    def line(account, kind, category, value, included, rule_id, extra = nil)
      explanation = [ Zakat::Rules.explanation(rule_id), extra ].compact.join(" ")

      Zakat::LineItem.new(
        account_id: account.id,
        account_name: account.name,
        kind: kind,
        category: category,
        value: value && money(value),
        included_amount: money(included),
        rule_id: rule_id,
        explanation: explanation
      )
    end

    # --- Values on the Zakat day ---

    # [value in the family currency, extra explanation]; value nil when it
    # cannot be converted. Metals with a weight are valued on their pure
    # weight; the counted ones are remembered for the hawl check.
    def value_for(account, category, setting, counted:)
      return [ balance_in_currency(account), nil ] unless Zakat::Rules.by_weight?(category)

      if setting.nil? || setting.weight_grams.blank? || setting.purity.blank? || setting.metal.blank?
        warn(:metal_weight_missing, account, name: account.name)
        return [ balance_in_currency(account), nil ]
      end

      price = metal_price(setting.metal)
      if price.nil?
        warn(:metal_price_missing, account, metal: setting.metal, name: account.name)
        return [ balance_in_currency(account), nil ]
      end

      pure_grams = setting.weight_grams.to_d * setting.purity.to_d
      holdings_by_weight << { account_id: account.id, metal: setting.metal.to_s, pure_grams: pure_grams } if counted

      explanation = Zakat::Rules.explanation(
        "by_weight",
        weight: setting.weight_grams.to_d.round(2).to_s("F"),
        karat: (setting.purity.to_d * 24).round(1).to_s("F").delete_suffix(".0"),
        pure: pure_grams.round(2).to_s("F"),
        price: money(price.per_gram).format
      )
      [ pure_grams * price.per_gram, explanation ]
    end

    def balance_in_currency(account)
      amount = balances_on_zakat_date.fetch(account.id) { account.balance || 0 }
      convert(amount.to_d, account.currency)
    end

    # The last balance on or before the Zakat day, per account, in the
    # account's own currency.
    def balances_on_zakat_date
      @balances_on_zakat_date ||= Balance
        .joins(:account)
        .where(account_id: accounts.map(&:id))
        .where("balances.date <= ?", zakat_date)
        .where("balances.currency = accounts.currency")
        .select("DISTINCT ON (balances.account_id) balances.account_id, balances.end_balance")
        .order("balances.account_id, balances.date DESC")
        .to_a
        .to_h { |balance| [ balance.account_id, balance.end_balance ] }
    end

    # Uses only stored rates: the latest on or before the Zakat day, else the
    # earliest after it. nil when the currency has none.
    def convert(amount, from_currency)
      return amount if from_currency.blank? || from_currency == currency

      rate = rate_for(from_currency)
      rate && amount * rate
    end

    def rate_for(from_currency)
      @rates ||= {}
      return @rates[from_currency] if @rates.key?(from_currency)

      @rates[from_currency] = ExchangeRate.find_stored_rate(from: from_currency, to: currency, date: zakat_date)&.rate
    end

    # --- Metal prices ---

    def metal_prices
      @metal_prices ||= Zakat::MetalPrices.new(currency)
    end

    # The price per gram in the family currency on the Zakat day: the one in
    # the settings when the user gave one, else the stored market price.
    def metal_price(metal)
      @metal_price ||= {}
      return @metal_price[metal.to_s] if @metal_price.key?(metal.to_s)

      @metal_price[metal.to_s] = manual_price(metal) || metal_prices.price_on(metal, zakat_date)
    end

    def manual_price(metal)
      amount = metal.to_s == "silver" ? settings.silver_price_per_gram : settings.gold_price_per_gram
      return unless amount.present? && amount.to_d.positive?

      from = settings.metal_price_currency.presence || currency
      per_gram = convert(amount.to_d, from)
      return unless per_gram

      Zakat::MetalPrices::Price.new(per_gram: per_gram, currency: currency, date: settings.metal_price_date || zakat_date, source: :manual)
    end

    # Price per gram on a past day, for the hawl check: the user's price
    # every day when they gave one, else that day's market price.
    def metal_price_on(metal, date)
      price = metal_price(metal)
      return price&.per_gram if price.nil? || price.manual?

      @daily_prices ||= {}
      @daily_prices[metal.to_s] ||= metal_prices.daily(metal, start_date: zakat_date - Zakat::HAWL_LOOKBACK_DAYS, end_date: zakat_date)
      @daily_prices[metal.to_s][date] || price.per_gram
    end

    # --- Nisab ---

    def build_nisab
      price = metal_price("gold")
      warnings << Zakat::Warning.new(code: :missing_gold_price, message: I18n.t("zakat.warnings.missing_gold_price")) if price.nil?

      Zakat::Nisab.new(
        amount: price && money(price.per_gram * Zakat::NISAB_GOLD_GRAMS),
        grams: Zakat::NISAB_GOLD_GRAMS,
        price_per_gram: price && money(price.per_gram),
        price_date: price&.date,
        price_source: price&.source,
        rule_id: Zakat::Rules::NISAB
      )
    end

    # --- Interest (rule 14) ---

    # Interest received into counted cash accounts during the Hijri year
    # ending on the Zakat day. Interest from earlier years is taken to have
    # been given away at the previous Zakat day.
    def interest_to_purify(lines)
      cash_ids = lines.select { |l| l.included? && l.category == "cash" }.map(&:account_id)
      return BigDecimal("0") if cash_ids.empty?

      if settings.interest_category_id.blank?
        warnings << Zakat::Warning.new(code: :interest_category_missing, message: I18n.t("zakat.warnings.interest_category_missing"))
        return BigDecimal("0")
      end

      category_ids = family.categories
        .where(id: settings.interest_category_id)
        .or(family.categories.where(parent_id: settings.interest_category_id))
        .pluck(:id)
      return BigDecimal("0") if category_ids.empty?

      Entry
        .joins("INNER JOIN transactions ON transactions.id = entries.entryable_id AND entries.entryable_type = 'Transaction'")
        .where(account_id: cash_ids, excluded: false)
        .where(date: (zakat_date - Zakat::HAWL_DAYS + 1)..zakat_date)
        .where(transactions: { category_id: category_ids })
        .where("entries.amount < 0")
        .group(:currency)
        .sum(:amount)
        .sum(BigDecimal("0")) { |entry_currency, amount| convert(-amount.to_d, entry_currency) || 0 }
    end

    # --- Hawl ---

    def build_hawl(lines)
      weighed_ids = holdings_by_weight.map { |h| h[:account_id] }

      hawl = Zakat::HawlCheck.new(
        account_ids: lines.select(&:included?).map(&:account_id) - weighed_ids,
        nisab_on: ->(date) { metal_price_on("gold", date) * Zakat::NISAB_GOLD_GRAMS },
        weighed_value_on: ->(date) { holdings_by_weight.sum(BigDecimal("0")) { |h| h[:pure_grams] * metal_price_on(h[:metal], date) } },
        zakat_date: zakat_date,
        currency: currency
      ).hawl

      if hawl.reached_nisab_on && !hawl.complete?
        warnings << Zakat::Warning.new(
          code: :hawl_not_complete,
          message: I18n.t("zakat.warnings.hawl_not_complete", date: I18n.l(hawl.reached_nisab_on), days: hawl.days_held)
        )
      end

      if hawl.history_starts_on && hawl.history_starts_on > zakat_date - Zakat::HAWL_DAYS
        warnings << Zakat::Warning.new(code: :short_history, message: I18n.t("zakat.warnings.short_history", date: I18n.l(hawl.history_starts_on)))
      end

      hawl
    end

    # The Zakat day the history points to: one Hijri year after wealth reached
    # the nisab, or the latest yearly repeat of it on or before the Zakat day.
    def suggested_zakat_date(hawl)
      return unless hawl&.reached_nisab_on

      first_due = hawl.reached_nisab_on + Zakat::HAWL_DAYS
      return first_due if first_due > zakat_date

      first_due + ((zakat_date - first_due).to_i / Zakat::HAWL_DAYS) * Zakat::HAWL_DAYS
    end

    # --- Helpers ---

    def warn(code, account, **vars)
      warnings << Zakat::Warning.new(code: code, message: I18n.t("zakat.warnings.#{code}", **vars), account_id: account.id)
    end

    def money(amount)
      Money.new(amount, currency)
    end
end
