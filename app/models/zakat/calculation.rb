# Zakat on what a family (or one member, when a user is given) owns on the
# Zakat day. Reads Sure's balances, entries and stored exchange rates; never
# writes and never calls a rate provider, so it is safe to run on a page.
#
#   Zakat::Calculation.new(family:, settings:, account_settings:, user:).result
#
# `settings` answers the methods of Zakat::Settings; `account_settings` maps
# account ids to objects that answer the methods of Zakat::AccountSetting.
class Zakat::Calculation
  def initialize(family:, settings:, account_settings: {}, user: nil)
    @family = family
    @settings = settings
    @account_settings = account_settings.transform_keys(&:to_s)
    @user = user
    @warnings = []
  end

  def result
    @result ||= build_result
  end

  private
    attr_reader :family, :settings, :account_settings, :user, :warnings

    def build_result
      lines = accounts.map { |account| line_for(account) }
      interest = interest_to_purify(lines)
      cash_total = lines.select { |l| l.included? && l.category == "cash" }.sum(BigDecimal("0")) { |l| l.included_amount.amount }
      interest_excluded = [ interest, cash_total ].min
      zakatable = lines.select(&:included?).sum(BigDecimal("0")) { |l| l.included_amount.amount } - interest_excluded

      nisab = build_nisab
      status = if !nisab.configured? then :not_configured
      elsif zakatable >= nisab.amount.amount then :due
      else :below_nisab
      end

      hawl = nisab.configured? ? build_hawl(lines, nisab.amount.amount) : nil

      Zakat::Result.new(
        status: status,
        currency: currency,
        zakat_date: zakat_date,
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

    # --- One line per account ---

    def line_for(account)
      setting = account_settings[account.id.to_s]
      classifier = Zakat::AccountClassifier.new(account, setting)
      category = classifier.category

      return debt_line(account) if account.classification == "liability"
      return unclassified_line(account) if category.nil?

      rule = Zakat::Rules.for(category)
      value, explanation = value_for(account, category, setting)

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
    # cannot be converted.
    def value_for(account, category, setting)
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
      value = convert(pure_grams * price, metal_price_currency)
      explanation = Zakat::Rules.explanation(
        "by_weight",
        weight: setting.weight_grams.to_d.round(2).to_s("F"),
        karat: (setting.purity.to_d * 24).round(1).to_s("F").delete_suffix(".0"),
        pure: pure_grams.round(2).to_s("F"),
        price: Money.new(price, metal_price_currency).format
      )
      [ value, explanation ]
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

    # --- Nisab ---

    def metal_price_currency
      settings.metal_price_currency.presence || currency
    end

    def metal_price(metal)
      price = metal.to_s == "silver" ? settings.silver_price_per_gram : settings.gold_price_per_gram
      price.present? && price.to_d.positive? ? price.to_d : nil
    end

    def build_nisab
      price = metal_price("gold")
      amount = price && convert(price * Zakat::NISAB_GOLD_GRAMS, metal_price_currency)

      if price.nil?
        warnings << Zakat::Warning.new(code: :missing_gold_price, message: I18n.t("zakat.warnings.missing_gold_price"))
      elsif amount.nil?
        warnings << Zakat::Warning.new(code: :missing_exchange_rate, message: I18n.t("zakat.warnings.missing_exchange_rate", currency: metal_price_currency, name: "gold price"))
      end

      Zakat::Nisab.new(
        amount: amount && money(amount),
        grams: Zakat::NISAB_GOLD_GRAMS,
        price_per_gram: price && Money.new(price, metal_price_currency),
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

    def build_hawl(lines, nisab_amount)
      included = lines.select(&:included?)
      by_weight_ids = included.select { |l| weight_valued?(l) }.map(&:account_id)

      hawl = Zakat::HawlCheck.new(
        account_ids: included.map(&:account_id) - by_weight_ids,
        constant_amount: included.select { |l| by_weight_ids.include?(l.account_id) }.sum(BigDecimal("0")) { |l| l.included_amount.amount },
        nisab_amount: nisab_amount,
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

    def weight_valued?(line)
      setting = account_settings[line.account_id.to_s]
      Zakat::Rules.by_weight?(line.category) && setting&.weight_grams.present? && setting&.purity.present? && metal_price(setting.metal).present?
    end

    # --- Helpers ---

    def warn(code, account, **vars)
      message = I18n.t("zakat.warnings.#{code}", **vars)
      warnings << Zakat::Warning.new(code: code, message: message, account_id: account.id)
    end

    def money(amount)
      Money.new(amount, currency)
    end
end
