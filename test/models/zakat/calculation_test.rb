require "test_helper"

class Zakat::CalculationTest < ActiveSupport::TestCase
  GOLD_PRICE = 100 # USD per gram of 24k gold, so the nisab is $8,500

  setup do
    @family = Family.create!(name: "Zakat family", currency: "USD", locale: "en", country: "US", timezone: "UTC")
    @settings = Zakat::Settings.new(zakat_date: Date.current, gold_price_per_gram: GOLD_PRICE, metal_price_currency: "USD")
    @account_settings = {}
  end

  # --- Nisab and rate ---

  test "nothing is due below the nisab" do
    cash_account("Checking", 8_000)

    result = calculate

    assert_equal :below_nisab, result.status
    assert_equal 8_500, result.nisab.amount.amount
    assert_equal 0, result.zakat_due.amount
  end

  test "2.5 percent is due at the nisab after a full Hijri year" do
    cash_account("Checking", 8_500)

    result = calculate

    assert_equal :due, result.status
    assert_in_delta 212.5, result.zakat_due.amount, 0.001
    assert result.hawl.complete?
  end

  test "no gold price means the calculation is not configured" do
    cash_account("Checking", 50_000)
    @settings = Zakat::Settings.new(zakat_date: Date.current)

    result = calculate

    assert_equal :not_configured, result.status
    assert_equal 0, result.zakat_due.amount
    assert_includes warning_codes(result), :missing_gold_price
  end

  # --- Market gold prices ---

  test "the nisab uses the stored market gold price when the user gives none" do
    store_gold_price(3_110.34768, Date.current) # $100 per gram
    cash_account("Checking", 9_000)
    @settings = Zakat::Settings.new(zakat_date: Date.current)

    result = calculate

    assert_in_delta 8_500, result.nisab.amount.amount, 0.01
    assert_equal :market, result.nisab.price_source
    assert_equal :due, result.status
  end

  test "a price the user gives replaces the market price" do
    store_gold_price(3_110.34768, Date.current)
    cash_account("Checking", 9_000)
    @settings = Zakat::Settings.new(zakat_date: Date.current, gold_price_per_gram: 120, metal_price_currency: "USD")

    result = calculate

    assert_equal 10_200, result.nisab.amount.amount
    assert_equal :manual, result.nisab.price_source
    assert_equal :below_nisab, result.status
  end

  test "each past day of the hawl is checked against that day's gold price" do
    store_gold_price(3_110.34768, 500.days.ago.to_date)              # $100 per gram, nisab $8,500
    store_gold_price(3_110.34768 * 1.2, 100.days.ago.to_date)        # $120 per gram, nisab $10,200
    store_gold_price(3_110.34768, 50.days.ago.to_date)               # back to $100
    cash_account("Savings", 9_000, opened_on: 500.days.ago.to_date)
    @settings = Zakat::Settings.new(zakat_date: Date.current)

    hawl = calculate.hawl

    assert_equal 50.days.ago.to_date, hawl.reached_nisab_on
    assert_not hawl.complete?
  end

  test "gold held by weight alone completes its year" do
    store_gold_price(3_110.34768, 500.days.ago.to_date)
    gold = other_asset("Gold coins", 1)
    classify(gold, "gold_silver", metal: "gold", weight_grams: 100, purity: 1)
    @settings = Zakat::Settings.new(zakat_date: Date.current)

    result = calculate

    assert_equal :due, result.status
    assert result.hawl.complete?
  end

  test "the Zakat day is suggested one Hijri year after wealth reached the nisab" do
    account = cash_account("Savings", 2_000, opened_on: 500.days.ago.to_date)
    add_transaction(account, -8_000, 200.days.ago.to_date)

    assert_equal 200.days.ago.to_date + Zakat::HAWL_DAYS, calculate.suggested_zakat_date
  end

  test "the suggested Zakat day repeats every Hijri year" do
    cash_account("Savings", 10_000, opened_on: 380.days.ago.to_date)

    result = calculate

    assert_equal 380.days.ago.to_date, result.hawl.reached_nisab_on
    assert_equal 26.days.ago.to_date, result.suggested_zakat_date
  end

  # --- Combining and currencies ---

  test "accounts are added together and other currencies converted at the Zakat day rate" do
    ExchangeRate.create!(from_currency: "EUR", to_currency: "USD", date: Date.current, rate: 1.1)
    cash_account("Checking", 5_000)
    cash_account("Euro savings", 4_000, currency: "EUR")

    result = calculate

    assert_in_delta 9_400, result.zakatable_total.amount, 0.001
    assert_equal :due, result.status
  end

  test "an account with no stored exchange rate is left out with a warning" do
    cash_account("Checking", 9_000)
    cash_account("Dinar account", 1_000, currency: "JOD")

    result = calculate

    line = line_named(result, "Dinar account")
    assert_equal :excluded, line.kind
    assert_equal "missing-exchange-rate", line.rule_id
    assert_includes warning_codes(result), :missing_exchange_rate
    assert_in_delta 9_000, result.zakatable_total.amount, 0.001
  end

  # --- Gold, silver and jewelry ---

  test "saved gold is valued on its pure weight" do
    gold = other_asset("Gold coins", 1)
    classify(gold, "gold_silver", metal: "gold", weight_grams: 100, purity: BigDecimal("21") / 24)

    line = line_named(calculate, "Gold coins")

    assert_equal :included, line.kind
    assert_in_delta 8_750, line.included_amount.amount, 0.001
    assert_match "87.5 g of pure metal", line.explanation
  end

  test "worn jewelry is not zakatable but jewelry kept as savings is" do
    worn = other_asset("Wedding ring", 1)
    saved = other_asset("Gold bracelets", 1)
    classify(worn, "jewelry_worn", metal: "gold", weight_grams: 40, purity: BigDecimal("18") / 24)
    classify(saved, "jewelry_excess", metal: "gold", weight_grams: 40, purity: BigDecimal("18") / 24)

    result = calculate

    assert_equal 0, line_named(result, "Wedding ring").included_amount.amount
    assert_equal "jewelry-worn-exempt", line_named(result, "Wedding ring").rule_id
    assert_in_delta 3_000, line_named(result, "Gold bracelets").included_amount.amount, 0.001
  end

  test "silver without a silver price falls back to the account balance" do
    silver = other_asset("Silver bars", 700)
    classify(silver, "gold_silver", metal: "silver", weight_grams: 1_000, purity: 1)

    result = calculate

    assert_in_delta 700, line_named(result, "Silver bars").included_amount.amount, 0.001
    assert_includes warning_codes(result), :metal_price_missing
  end

  test "gems are not zakatable unless held for sale" do
    kept = other_asset("Diamond", 5_000)
    for_sale = other_asset("Pearls for sale", 2_000)
    classify(kept, "gems")
    classify(for_sale, "trade_goods")

    result = calculate

    assert_equal :excluded, line_named(result, "Diamond").kind
    assert_equal :included, line_named(result, "Pearls for sale").kind
    assert_in_delta 2_000, result.zakatable_total.amount, 0.001
  end

  # --- Property and personal use ---

  test "home, rental property, land kept as savings and cars are not zakatable" do
    asset("Home", 300_000, Property.new(subtype: "single_family_home"))
    asset("Rented flat", 150_000, Property.new(subtype: "investment_property"))
    asset("Olive land", 40_000, Property.new(subtype: "agri_land"))
    asset("Car", 20_000, Vehicle.new)

    result = calculate

    assert_equal %w[home-exempt land-savings-exempt personal-use-exempt rental-property-exempt],
                 result.lines.map(&:rule_id).sort
    assert_equal 0, result.zakatable_total.amount
  end

  test "property held for sale is zakatable at its value" do
    land = asset("Plot for sale", 60_000, Property.new(subtype: "plot"))
    classify(land, "property_for_sale")

    result = calculate

    assert_equal :included, line_named(result, "Plot for sale").kind
    assert_in_delta 1_500, result.zakat_due.amount, 0.001
  end

  # --- Interest ---

  test "bank interest is taken out and shown as money to give away" do
    interest = @family.categories.create!(name: "Interest", color: "#000000")
    savings = cash_account("Savings", 10_000)
    savings.entries.create!(name: "Interest", date: 30.days.ago.to_date, amount: -400, currency: "USD",
                            entryable: Transaction.new(category: interest))
    materialize(savings)
    @settings = @settings.with(interest_category_id: interest.id)

    result = calculate

    assert_in_delta 400, result.interest_to_purify.amount, 0.001
    assert_in_delta 10_000, result.zakatable_total.amount, 0.001
  end

  test "a warning asks for the interest category when none is chosen" do
    cash_account("Checking", 10_000)

    assert_includes warning_codes(calculate), :interest_category_missing
  end

  # --- Debts and unsupported assets ---

  test "debts are shown but not deducted" do
    cash_account("Checking", 10_000)
    asset("Visa", 2_000, CreditCard.new)

    result = calculate

    assert_equal :info, line_named(result, "Visa").kind
    assert_equal "debts-not-deducted", line_named(result, "Visa").rule_id
    assert_in_delta 250, result.zakat_due.amount, 0.001
  end

  test "crypto and investments are left out as not supported yet" do
    cash_account("Checking", 10_000)
    asset("Bitcoin", 5_000, Crypto.new)
    asset("Brokerage", 5_000, Investment.new(subtype: "brokerage"))

    result = calculate

    assert_equal %i[unsupported unsupported], [ line_named(result, "Bitcoin").kind, line_named(result, "Brokerage").kind ]
    assert_in_delta 10_000, result.zakatable_total.amount, 0.001
    assert_equal 2, warning_codes(result).count(:not_supported_yet)
  end

  test "an asset nobody has classified asks for a category" do
    other_asset("Collectables", 3_000)

    result = calculate

    assert_equal "needs-classification", line_named(result, "Collectables").rule_id
    assert_includes warning_codes(result), :unclassified_account
  end

  test "the user's category replaces the default" do
    checking = cash_account("Business till", 9_000)
    classify(checking, "excluded")

    result = calculate

    assert_equal "user-excluded", line_named(result, "Business till").rule_id
    assert_equal :below_nisab, result.status
  end

  # --- Hawl from balance history ---

  test "wealth that reached the nisab 200 days ago has not completed its year" do
    account = cash_account("Savings", 2_000, opened_on: 500.days.ago.to_date)
    add_transaction(account, -8_000, 200.days.ago.to_date)

    result = calculate

    assert_equal :due, result.status
    assert_equal 200.days.ago.to_date, result.hawl.reached_nisab_on
    assert_not result.hawl.complete?
    assert_includes warning_codes(result), :hawl_not_complete
  end

  test "a dip below the nisab during the year restarts the year" do
    account = cash_account("Savings", 10_000, opened_on: 500.days.ago.to_date)
    add_transaction(account, 5_000, 120.days.ago.to_date)
    add_transaction(account, -5_000, 100.days.ago.to_date)

    hawl = calculate.hawl

    assert_equal 100.days.ago.to_date, hawl.reached_nisab_on
    assert_not hawl.complete?
  end

  test "a record added for an earlier month changes the result" do
    account = cash_account("Savings", 10_000, opened_on: 500.days.ago.to_date)
    assert calculate.hawl.complete?

    add_transaction(account, 3_000, 150.days.ago.to_date)

    result = calculate
    assert_in_delta 7_000, result.zakatable_total.amount, 0.001
    assert_equal :below_nisab, result.status
  end

  test "the Zakat day can be in the past" do
    account = cash_account("Savings", 10_000, opened_on: 500.days.ago.to_date)
    add_transaction(account, -20_000, 10.days.ago.to_date)
    @settings = @settings.with(zakat_date: 30.days.ago.to_date)

    result = calculate

    assert_in_delta 10_000, result.zakatable_total.amount, 0.001
    assert_equal 30.days.ago.to_date + Zakat::HAWL_DAYS, result.next_zakat_date
  end

  # --- Who can see what ---

  test "another family's accounts are never counted" do
    other = Family.create!(name: "Other", currency: "USD", locale: "en", country: "US", timezone: "UTC")
    Account.create!(family: other, name: "Their savings", balance: 50_000, currency: "USD", accountable: Depository.new)
    cash_account("Checking", 1_000)

    result = calculate

    assert_equal [ "Checking" ], result.lines.map(&:account_name)
  end

  test "a member only counts the accounts included in their finances" do
    owner = @family.users.create!(first_name: "A", last_name: "B", email: "zakat-owner@example.com", password: "Password1!", role: "admin")
    other_member = @family.users.create!(first_name: "C", last_name: "D", email: "zakat-member@example.com", password: "Password1!", role: "member")
    mine = cash_account("Mine", 9_000)
    mine.update!(owner: owner)
    theirs = cash_account("Theirs", 9_000)
    theirs.update!(owner: other_member)

    result = Zakat::Calculation.new(family: @family, settings: @settings, user: owner).result

    assert_equal [ "Mine" ], result.lines.map(&:account_name)
  end

  private
    def calculate
      Zakat::Calculation.new(family: @family, settings: @settings, account_settings: @account_settings).result
    end

    def classify(account, category, **attributes)
      @account_settings[account.id] = Zakat::AccountSetting.new(category: category, **attributes)
    end

    def cash_account(name, amount, currency: "USD", opened_on: 400.days.ago.to_date)
      asset(name, amount, Depository.new, currency: currency, opened_on: opened_on)
    end

    def other_asset(name, amount)
      asset(name, amount, OtherAsset.new)
    end

    def asset(name, amount, accountable, currency: "USD", opened_on: 400.days.ago.to_date)
      account = Account.create!(family: @family, name: name, balance: amount, currency: currency, accountable: accountable)
      account.entries.create!(name: "Opening balance", date: opened_on, amount: amount, currency: currency,
                              entryable: Valuation.new(kind: "opening_anchor"))
      materialize(account)
      account
    end

    # Positive amounts are outflows, negative amounts inflows.
    def add_transaction(account, amount, date)
      account.entries.create!(name: "Transaction", date: date, amount: amount, currency: account.currency, entryable: Transaction.new)
      materialize(account)
    end

    def materialize(account)
      Balance::Materializer.new(account, strategy: :forward).materialize_balances
    end

    # Price of one troy ounce of gold in USD, as the exchange-rate provider stores it.
    def store_gold_price(per_ounce, date)
      ExchangeRate.create!(from_currency: "XAU", to_currency: "USD", date: date, rate: per_ounce)
    end

    def line_named(result, name)
      result.lines.find { |line| line.account_name == name }
    end

    def warning_codes(result)
      result.warnings.map(&:code)
    end
end
