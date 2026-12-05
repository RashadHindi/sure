class Assistant::Function::GetZakat < Assistant::Function
  class << self
    def name
      "get_zakat"
    end

    def description
      <<~INSTRUCTIONS
        Use this to answer questions about the user's zakat (Islamic obligatory alms): how much
        is due, when it is due, whether their wealth is above nisab, and why each account is or
        isn't counted.

        It returns the calculation the app's Zakat page shows, for the method the user picked
        (general, or a school such as Hanafi): the method and every rule it applies,
        the nisab in gold, the current zakat year (hawl), the expected zakat, each past zakat
        date with what was paid (payments are transactions in a "Zakat" category) and what is
        still outstanding, a monthly estimate, and every account with its treatment, the amount
        counted or deducted, and the source (resolution or school) behind the rule.

        Explain answers using the returned rules and sources. Say it is an estimate and that
        users can change how each account counts on the Zakat page. Do not issue fatwas beyond
        the returned rules; for personal cases suggest asking a qualified scholar.
      INSTRUCTIONS
    end
  end

  def call(_params = {})
    result = user.zakat_calculation
    currency = result.currency
    money = ->(amount) { amount && Money.new(amount, currency).format }

    {
      as_of: result.as_of,
      currency: currency,
      methodology: {
        key: result.rules.key,
        name: I18n.t("zakat.methodologies.#{result.rules.key}.short"),
        description: I18n.t("zakat.methodologies.#{result.rules.key}.description"),
        rules: Zakat::RuleBook.new(result.rules).rules.map { |rule| { topic: rule.topic, rule: rule.app_rule } },
        year_basis: result.rules.year_basis,
        rate_percent: (result.rules.rate * 100).to_f,
        hawl_days: result.rules.hawl_days,
        hawl_rule: I18n.t("zakat.rules.step_hawl.#{result.rules.hawl_continuity}", days: result.rules.hawl_days),
        nisab_grams_of_gold: result.rules.nisab_grams.to_f
      },
      status: result.status,
      summary: result.headline,
      nisab: money.call(result.nisab),
      gold_price_per_gram: money.call(result.gold_price_per_gram),
      gold_price_date: result.gold_price_date,
      zakatable_wealth: money.call(result.wealth),
      counted_assets: money.call(result.zakatable_assets),
      deducted_debts: money.call(result.deductions),
      unpaid_zakat_subtracted: money.call(result.unpaid_zakat),
      hawl_started_on: result.hawl_started_on,
      zakat_due_on: result.hawl_due_on,
      expected_zakat: money.call(result.projected_zakat + result.receipts_zakat),
      zakat_on_repaid_doubtful_debts: result.receipts.map do |line|
        { account: line.receipt.account.name, received_on: line.receipt.received_on, amount: money.call(line.value),
          years_of_zakat: line.years, zakat: money.call(line.zakat) }
      end,
      outstanding_zakat: money.call(result.outstanding),
      paid_in_advance: money.call(result.paid_in_advance),
      payments_tracked_from: result.payments_tracked_from,
      payment_category_found: result.payment_category_found,
      zakat_history: result.dues.first(10).map do |due|
        {
          date: due.date,
          hawl_started_on: due.hawl_started_on,
          wealth_that_day: money.call(due.wealth),
          unpaid_zakat_subtracted: money.call(due.unpaid_zakat),
          zakat_due: money.call(due.zakat),
          paid: due.tracked ? money.call(due.paid) : nil,
          status: due.payment_status
        }
      end,
      last_hawl_reset: result.resets.last&.date,
      accounts: result.lines.map do |line|
        {
          name: line.account.name,
          type: line.account.accountable_type,
          balance: line.balance.format,
          treatment: I18n.t("zakat.treatments.#{line.treatment}.label"),
          rule: I18n.t("zakat.treatments.#{result.rules.treatment_rule_key(line.treatment)}.rule"),
          notes: (line.notes - [ :default_treatment ]).map { |note| I18n.t("zakat.notes.#{note}") },
          source: line.source && Zakat.source(line.source)[:title],
          counted: money.call(line.counted),
          default_treatment: line.notes.include?(:default_treatment)
        }
      end,
      monthly_estimates: result.monthly.map do |month|
        { month: month.month_end.strftime("%Y-%m"), wealth: money.call(month.wealth), above_nisab: month.above_nisab, estimated_zakat: money.call(month.estimate) }
      end,
      warnings: result.warnings.map { |key, arg| I18n.t("zakat.warnings.#{key}", value: arg) }
    }
  end
end
