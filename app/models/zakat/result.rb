# The outcome of a Zakat calculation. Every line and threshold carries the
# rule ID it was decided by, so the page can explain and cite each number.
Zakat::Result = Data.define(
  :status,             # :due, :below_nisab or :not_configured
  :currency,
  :zakat_date,
  :suggested_zakat_date, # one Hijri year after wealth reached the nisab
  :nisab,              # Zakat::Nisab
  :hawl,               # Zakat::Hawl, nil unless the nisab is known
  :zakatable_total,    # Money, after interest is taken out
  :interest_excluded,  # Money taken out of the cash accounts
  :interest_to_purify, # Money of interest to give away, apart from Zakat
  :rate,
  :zakat_due,          # Money, zero unless :due
  :lines,              # [Zakat::LineItem]
  :warnings,           # [Zakat::Warning]
  :monthly             # [Zakat::Month], empty until the monthly view exists
) do
  def next_zakat_date = zakat_date + Zakat::HAWL_DAYS
  def due? = status == :due

  def lines_of(kind)
    lines.select { |line| line.kind == kind }
  end

  def rule_ids
    ([ nisab.rule_id, Zakat::Rules::HAWL, Zakat::Rules::RATE, Zakat::Rules::COMBINE, hawl&.rule_id ] + lines.map(&:rule_id)).compact.uniq
  end

  class << self
    # Realistic data for building pages before real settings exist.
    def sample(status: :due, currency: "USD")
      money = ->(amount) { Money.new(amount, currency) }
      zakat_date = Date.current
      line = lambda do |name, kind, category, value, included, rule_id|
        Zakat::LineItem.new(
          account_id: nil, account_name: name, kind: kind, category: category,
          value: money.(value), included_amount: money.(included), rule_id: rule_id,
          explanation: Zakat::Rules.explanation(rule_id)
        )
      end

      lines = [
        line.("Checking", :included, "cash", 8_400, 8_400, "asset-cash"),
        line.("Savings", :included, "cash", 21_350, 21_350, "asset-cash"),
        line.("Gold coins (100 g, 21k)", :included, "gold_silver", 8_312.50, 8_312.50, "gold-silver-savings"),
        line.("Land for sale", :included, "property_for_sale", 40_000, 40_000, "property-for-sale"),
        line.("Wedding jewelry (40 g, 18k)", :excluded, "jewelry_worn", 2_850, 0, "jewelry-worn-exempt"),
        line.("Home", :excluded, "home", 320_000, 0, "home-exempt"),
        line.("Car", :excluded, "personal_use", 18_000, 0, "personal-use-exempt"),
        line.("Bitcoin wallet", :unsupported, "unsupported", 3_200, 0, "not-supported-yet"),
        line.("Credit card", :info, nil, 1_150, 0, "debts-not-deducted")
      ]

      interest = 350
      zakatable = lines.select(&:included?).sum { |l| l.included_amount.amount } - interest
      nisab_amount = 85 * 95
      due = status == :due

      new(
        status: status,
        currency: currency,
        zakat_date: zakat_date,
        suggested_zakat_date: zakat_date - 146,
        nisab: Zakat::Nisab.new(
          amount: status == :not_configured ? nil : money.(nisab_amount), grams: Zakat::NISAB_GOLD_GRAMS,
          price_per_gram: money.(95), price_date: zakat_date, price_source: :market, rule_id: Zakat::Rules::NISAB
        ),
        hawl: Zakat::Hawl.new(reached_nisab_on: zakat_date - 500, days_held: 500, complete: true, history_starts_on: zakat_date - 900, rule_id: Zakat::Rules::HAWL_CHECK),
        zakatable_total: money.(zakatable),
        interest_excluded: money.(interest),
        interest_to_purify: money.(interest),
        rate: Zakat::RATE,
        zakat_due: money.(due ? zakatable * Zakat::RATE : 0),
        lines: lines,
        warnings: [ Zakat::Warning.new(code: :unclassified_account, message: I18n.t("zakat.warnings.unclassified_account", name: "Collectables")) ],
        monthly: []
      )
    end
  end
end
