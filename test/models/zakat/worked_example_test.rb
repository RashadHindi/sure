require "test_helper"

# One household checked by hand against the general method. Gold is fixed at
# $100/g, so the nisab is 85 g x $100 = $8,500 on every day.
#
# Checking: $6,000 on 2025-01-01 (below nisab), +$6,000 on 2025-02-01 (hawl 1
# starts), -$5,000 on 2025-05-01 ($7,000, below nisab: hawl 1 resets),
# +$13,000 on 2025-06-01 ($20,000; every other account opens: hawl 2 starts).
# Hawl 2 completes 354 days later, on 2026-05-21. $600 of zakat is paid on
# 2026-06-10 and Khalid repays $1,000 of a doubtful debt on 2026-09-01.
class Zakat::WorkedExampleTest < ActiveSupport::TestCase
  include EntriesTestHelper

  AS_OF = Date.new(2026, 12, 1)
  OPENED = Date.new(2025, 6, 1)

  setup do
    GoldPrice.stubs(:ensure_fetched)
    GoldPrice.create!(date: Date.new(2024, 1, 1), price_per_gram_usd: 100)

    @family = Family.create!(name: "Aisha", currency: "USD", locale: "en", country: "US", timezone: "UTC")
    @user = User.create!(family: @family, email: "aisha-#{SecureRandom.hex(4)}@example.com", password: "testpassword123", role: :admin)
    @zakat_category = @family.categories.create!(name: "Zakat", color: "#4da568")

    @checking = account("Checking", Depository.new, 6_000, Date.new(2025, 1, 1))
    transaction(@checking, Date.new(2025, 2, 1), -6_000)     # salary in
    transaction(@checking, Date.new(2025, 5, 1), 5_000)      # big expense
    transaction(@checking, OPENED, -13_000)                  # bonus in
    transaction(@checking, Date.new(2026, 6, 10), 600, category: @zakat_category)
    transaction(@checking, Date.new(2026, 9, 1), -1_000)     # Khalid's repayment

    account("Savings", Depository.new, 5_000)
    account("Gold coins", OtherAsset.new, 3_000)
    account("Brokerage", Investment.new, 8_000)
    index_fund = account("Index fund", Investment.new, 10_000)
    account("Ethereum", Crypto.new, 2_000)
    account("Loan to Sara", OtherAsset.new, 1_500)
    khalid = account("Loan to Khalid", OtherAsset.new, 2_000)
    transaction(khalid, Date.new(2026, 9, 1), 1_000)         # $1,000 of it repaid
    account("Wedding jewelry", OtherAsset.new, 4_000)
    account("Pension", Investment.new, 20_000)
    account("Home", Property.new, 250_000)
    account("Rental flat", Property.new, 120_000)
    account("Car", Vehicle.new, 15_000)
    account("Credit card", CreditCard.new, 1_500)
    mortgage = account("Mortgage", Loan.new, 150_000)

    settings = @user.zakat_account_settings
    settings.create!(account: index_fund, treatment: "shares_long_term", zakatable_percent: 30)
    settings.create!(account: khalid, treatment: "receivable", debtor_can_pay: false)
    settings.create!(account: mortgage, treatment: "debt_long_term", annual_due_amount: 6_000)
    @user.zakat_debt_receipts.create!(account: khalid, amount: 1_000, currency: "USD", received_on: Date.new(2026, 9, 1))

    @family.accounts.each { |a| Balance::Materializer.new(a.reload, strategy: :forward).materialize_balances }
  end

  test "each account counts as the general method says" do
    counted = calculate.lines.to_h { |line| [ line.account.name, [ line.treatment, line.counted.to_i ] ] }

    assert_equal({
      "Checking" => [ "cash", 20_400 ],                  # 6,000 + 6,000 - 5,000 + 13,000 - 600 + 1,000
      "Savings" => [ "cash", 5_000 ],
      "Brokerage" => [ "shares_trading", 8_000 ],
      "Index fund" => [ "shares_long_term", 3_000 ],     # 30% of 10,000
      "Gold coins" => [ "gold_investment", 3_000 ],
      "Ethereum" => [ "crypto", 2_000 ],
      "Loan to Sara" => [ "receivable", 1_500 ],         # debtor can pay
      "Loan to Khalid" => [ "receivable", 0 ],           # debtor can't pay
      "Wedding jewelry" => [ "personal_jewelry", 0 ],
      "Pension" => [ "retirement_locked", 0 ],
      "Home" => [ "personal_use", 0 ],
      "Rental flat" => [ "rental_property", 0 ],
      "Car" => [ "personal_use", 0 ],
      "Credit card" => [ "debt_current", -1_500 ],
      "Mortgage" => [ "debt_long_term", -6_000 ]         # next 12 months only, not 150,000
    }, counted)
  end

  test "today's wealth, nisab and next zakat" do
    result = calculate

    assert_equal 42_900, result.zakatable_assets           # 20,400 + 5,000 + 8,000 + 3,000 + 3,000 + 2,000 + 1,500
    assert_equal 7_500, result.deductions                  # 1,500 + 6,000
    assert_equal 35_400, result.wealth
    assert_equal 8_500, result.nisab
    assert_equal :in_hawl, result.status
    assert_equal BigDecimal("885"), result.projected_zakat  # 2.5% x 35,400
    assert_equal BigDecimal("25"), result.receipts_zakat   # 2.5% x Khalid's 1,000
    assert_equal BigDecimal("910"), result.next_zakat      # 885 + 25
    assert_equal Date.new(2026, 5, 21), result.hawl_started_on
    assert_equal Date.new(2027, 5, 10), result.hawl_due_on # 2026-05-21 + 354 days
  end

  test "the dip below nisab resets the first hawl and the second one comes due" do
    result = calculate

    reset = result.resets.sole
    assert_equal Date.new(2025, 5, 1), reset.date
    assert_equal Date.new(2025, 2, 1), reset.hawl_started_on
    assert_equal 7_000, reset.wealth

    due = result.dues.sole
    assert_equal Date.new(2025, 6, 1), due.hawl_started_on
    assert_equal Date.new(2026, 5, 21), due.date            # 2025-06-01 + 354 days
    assert_equal 35_000, due.wealth                         # 42,500 assets - 7,500 debts
    assert_equal BigDecimal("875"), due.zakat               # 2.5% x 35,000
    assert_equal BigDecimal("600"), due.paid
    assert_equal :partial, due.payment_status
    assert_equal BigDecimal("275"), result.outstanding      # 875 - 600
    assert_equal :outstanding, result.headline
  end

  test "paying more than is due counts the rest toward the next zakat" do
    transaction(@checking, Date.new(2026, 7, 1), 400, category: @zakat_category)
    Balance::Materializer.new(@checking.reload, strategy: :forward).materialize_balances

    result = calculate

    assert_equal :paid, result.dues.sole.payment_status     # 600 + 400 = 1,000 >= 875
    assert_equal 0, result.outstanding
    assert_equal BigDecimal("125"), result.paid_in_advance  # 1,000 - 875
    assert_equal 35_000, result.wealth                      # checking now 20,000
    assert_equal BigDecimal("775"), result.next_zakat       # 875 + 25 - 125
    assert_equal :all_paid, result.headline
  end

  test "the solar year uses 365 days and 2.577%" do
    @user.create_zakat_profile!(year_basis: "solar")

    result = calculate
    due = result.dues.sole

    assert_equal Date.new(2026, 6, 1), due.date             # 2025-06-01 + 365 days
    assert_equal BigDecimal("901.95"), due.zakat            # 2.577% x 35,000
    assert_equal BigDecimal("301.95"), result.outstanding   # 901.95 - 600
    assert_equal BigDecimal("912.26"), result.projected_zakat # 2.577% x 35,400
    assert_equal BigDecimal("25.77"), result.receipts_zakat # 2.577% x 1,000
    assert_equal BigDecimal("938.03"), result.next_zakat
    assert_equal Date.new(2027, 6, 1), result.hawl_due_on
  end

  test "wealth one dollar under the nisab owes nothing, at the nisab it does" do
    family = Family.create!(name: "Bilal", currency: "USD", locale: "en", country: "US", timezone: "UTC")
    user = User.create!(family: family, email: "bilal-#{SecureRandom.hex(4)}@example.com", password: "testpassword123", role: :admin)
    cash = account("Cash", Depository.new, 8_499, OPENED, family: family, user: user)
    Balance::Materializer.new(cash.reload, strategy: :forward).materialize_balances

    below = Zakat::Calculator.new(user.reload, as_of: AS_OF).result
    assert_equal :below_nisab, below.status
    assert_equal 0, below.projected_zakat
    assert_empty below.dues

    transaction(cash, AS_OF - 10, -1)
    Balance::Materializer.new(cash.reload, strategy: :forward).materialize_balances

    at_nisab = Zakat::Calculator.new(user.reload, as_of: AS_OF).result
    assert_equal :in_hawl, at_nisab.status
    assert_equal BigDecimal("212.5"), at_nisab.projected_zakat # 2.5% x 8,500
    assert_equal AS_OF - 10, at_nisab.hawl_started_on
  end

  # Hanafi: nisab 87.48 g x $100 = $8,748, checked only at the start and end of
  # the year; worn jewelry counts; Khalid's repayment has no zakat of its own;
  # zakat still unpaid is a debt.
  test "under the Hanafi method the dip is ignored, jewelry counts and the year ends earlier" do
    @user.create_zakat_profile!(methodology: "hanafi")

    result = calculate

    assert_equal BigDecimal("8748"), result.nisab
    assert_empty result.resets                                # $7,000 on 2025-05-01 no longer restarts the year

    jewelry = result.lines.find { |l| l.account.name == "Wedding jewelry" }
    assert_equal 4_000, jewelry.counted
    assert_equal "hanafi_jewelry", jewelry.source

    due = result.dues.sole
    assert_equal Date.new(2025, 2, 1), due.hawl_started_on    # first day at $12,000
    assert_equal Date.new(2026, 1, 21), due.date              # 2025-02-01 + 354 days
    assert_equal 39_000, due.wealth                           # 42,500 + 4,000 jewelry - 7,500 debts
    assert_equal BigDecimal("975"), due.zakat                 # 2.5% x 39,000
    assert_equal BigDecimal("600"), due.paid
    assert_equal BigDecimal("375"), result.outstanding        # 975 - 600

    assert_equal 375, result.unpaid_zakat                     # still owed, so subtracted as a debt
    assert_equal 7_875, result.deductions                     # 1,500 + 6,000 + 375
    assert_equal 39_025, result.wealth                        # 42,900 + 4,000 - 7,875
    assert_equal BigDecimal("975.63"), result.projected_zakat # 2.5% x 39,025 = 975.625
    assert_equal 0, result.receipts_zakat                     # repaid money is already in Checking
    assert_equal BigDecimal("975.63"), result.next_zakat
    assert_equal Date.new(2027, 1, 10), result.hawl_due_on    # 2026-01-21 + 354 days
  end

  # $10,000 held from 2024-01-01, nisab $8,748, every zakat date tracked. Zakat
  # dates: 2024-12-20, 2025-12-09, 2026-11-28 (354 days apart). $250 is paid on
  # 2026-01-01, after the second zakat date.
  test "under the Hanafi and Hanbali methods zakat still unpaid on a zakat date is subtracted from that day's wealth" do
    family = Family.create!(name: "Hamza", currency: "USD", locale: "en", country: "US", timezone: "UTC")
    user = User.create!(family: family, email: "hamza-#{SecureRandom.hex(4)}@example.com", password: "testpassword123", role: :admin)
    user.create_zakat_profile!(methodology: "hanafi", payments_tracked_from: Date.new(2024, 1, 1))
    zakat = family.categories.create!(name: "Zakat", color: "#4da568")
    cash = account("Cash", Depository.new, 10_000, Date.new(2024, 1, 1), family: family, user: user)
    create_transaction(account: cash, date: Date.new(2026, 1, 1), amount: 250, currency: "USD", category: zakat)
    Balance::Materializer.new(cash.reload, strategy: :forward).materialize_balances

    result = Zakat::Calculator.new(user.reload, as_of: AS_OF).result
    first, second, third = result.dues.reverse

    assert_equal [ Date.new(2024, 12, 20), Date.new(2025, 12, 9), Date.new(2026, 11, 28) ], [ first, second, third ].map(&:date)
    assert_equal [ 0, 250, BigDecimal("243.75") ], [ first, second, third ].map(&:unpaid_zakat)
    assert_equal [ 10_000, 9_750, BigDecimal("9506.25") ], [ first, second, third ].map(&:wealth)
    assert_equal [ 250, BigDecimal("243.75"), BigDecimal("237.66") ], [ first, second, third ].map(&:zakat)
    # The first zakat date is owed in full on the second: the $250 came later.
    # On the third, 250 + 243.75 was owed and 250 paid, leaving 243.75.
    assert_equal BigDecimal("481.41"), result.outstanding     # 243.75 + 237.66
    assert_equal BigDecimal("481.41"), result.unpaid_zakat
    assert_equal BigDecimal("9268.59"), result.wealth         # 9,750 cash - 481.41
    assert_equal BigDecimal("231.71"), result.projected_zakat # 2.5% x 9,268.59 = 231.71475

    # Hanbali: same figures. Its 85 g nisab ($8,500) is never reached from below
    # here, and wealth never dips, so holding nisab all year changes nothing.
    user.zakat_profile.update!(methodology: "hanbali")
    hanbali = Zakat::Calculator.new(user.reload, as_of: AS_OF).result
    assert_equal [ 0, 250, BigDecimal("243.75") ], hanbali.dues.reverse.map(&:unpaid_zakat)
    assert_equal [ 250, BigDecimal("243.75"), BigDecimal("237.66") ], hanbali.dues.reverse.map(&:zakat)
    assert_equal BigDecimal("481.41"), hanbali.outstanding
    assert_equal BigDecimal("9268.59"), hanbali.wealth
  end

  test "under the Hanafi method a dip below nisab today keeps the zakat year running" do
    family = Family.create!(name: "Maryam", currency: "USD", locale: "en", country: "US", timezone: "UTC")
    user = User.create!(family: family, email: "maryam-#{SecureRandom.hex(4)}@example.com", password: "testpassword123", role: :admin)
    user.create_zakat_profile!(methodology: "hanafi")
    cash = account("Cash", Depository.new, 10_000, Date.new(2026, 6, 1), family: family, user: user)
    transaction(cash, Date.new(2026, 11, 1), 5_000)           # $5,000: below the $8,748 nisab
    Balance::Materializer.new(cash.reload, strategy: :forward).materialize_balances

    result = Zakat::Calculator.new(user.reload, as_of: AS_OF).result

    assert_equal :below_nisab, result.status
    assert_equal :below_nisab_hawl_running, result.headline
    assert_equal Date.new(2026, 6, 1), result.hawl_started_on
    assert_equal Date.new(2027, 5, 21), result.hawl_due_on     # 2026-06-01 + 354 days
    assert_equal 0, result.projected_zakat

    user.zakat_profile.update!(methodology: "general")
    general = Zakat::Calculator.new(user.reload, as_of: AS_OF).result
    assert_equal :below_nisab, general.headline
    assert_nil general.hawl_due_on
  end

  # Shafi'i: nisab 85 g x $100 = $8,500 held all year (the dip still restarts
  # it); debts aren't subtracted; worn jewelry is exempt; Khalid's loan was
  # owed one full year (2025-06-01 to 2026-09-01, 457 days).
  test "under the Shafi'i method debts aren't subtracted and jewelry is exempt" do
    @user.create_zakat_profile!(methodology: "shafii")

    result = calculate
    counted = result.lines.to_h { |line| [ line.account.name, line.counted.to_i ] }

    assert_equal 8_500, result.nisab
    assert_equal [ Date.new(2025, 5, 1) ], result.resets.map(&:date)
    assert_equal 0, counted["Credit card"]
    assert_equal 0, counted["Mortgage"]
    assert_equal 0, counted["Wedding jewelry"]
    assert_equal "shafii_debts", result.lines.find { |l| l.account.name == "Mortgage" }.source

    due = result.dues.sole
    assert_equal Date.new(2026, 5, 21), due.date
    assert_equal 42_500, due.wealth                           # 42,500 assets, nothing subtracted
    assert_equal BigDecimal("1062.5"), due.zakat              # 2.5% x 42,500
    assert_equal BigDecimal("462.5"), result.outstanding      # 1,062.50 - 600

    assert_equal 0, result.deductions
    assert_equal 42_900, result.wealth
    assert_equal BigDecimal("1072.5"), result.projected_zakat # 2.5% x 42,900
    receipt = result.receipts.sole
    assert_equal 1, receipt.years
    assert_equal BigDecimal("25"), receipt.zakat              # 2.5% x 1,000, one year
    assert_equal BigDecimal("1097.5"), result.next_zakat      # 1,072.50 + 25
  end

  # A doubtful loan recorded from 2022-01-01 and $1,000 of it repaid on
  # 2026-11-30, 1,794 days later: 5 full lunar years. Each year's zakat comes
  # off before the next: 25 + 24.375 + 23.765625 + 23.17148 + 22.59220 = 118.90.
  test "under the Shafi'i method a repaid doubtful debt owes zakat for every year it was owed" do
    family = Family.create!(name: "Zayd", currency: "USD", locale: "en", country: "US", timezone: "UTC")
    user = User.create!(family: family, email: "zayd-#{SecureRandom.hex(4)}@example.com", password: "testpassword123", role: :admin)
    user.create_zakat_profile!(methodology: "shafii")
    cash = account("Cash", Depository.new, 10_000, Date.new(2024, 1, 1), family: family, user: user)
    loan = account("Loan to Bakr", OtherAsset.new, 2_000, Date.new(2022, 1, 1), family: family, user: user)
    transaction(cash, Date.new(2026, 11, 30), -1_000)
    transaction(loan, Date.new(2026, 11, 30), 1_000)
    user.zakat_account_settings.create!(account: loan, treatment: "receivable", debtor_can_pay: false)
    user.zakat_debt_receipts.create!(account: loan, amount: 1_000, currency: "USD", received_on: Date.new(2026, 11, 30))
    family.accounts.each { |a| Balance::Materializer.new(a.reload, strategy: :forward).materialize_balances }

    receipt = Zakat::Calculator.new(user.reload, as_of: AS_OF).result.receipts.sole
    assert_equal 5, receipt.years
    assert_equal BigDecimal("118.9"), receipt.zakat

    user.zakat_profile.update!(methodology: "hanbali")
    receipt = Zakat::Calculator.new(user.reload, as_of: AS_OF).result.receipts.sole
    assert_equal 5, receipt.years
    assert_equal BigDecimal("118.9"), receipt.zakat

    user.zakat_profile.update!(methodology: "general")
    receipt = Zakat::Calculator.new(user.reload, as_of: AS_OF).result.receipts.sole
    assert_equal 1, receipt.years
    assert_equal BigDecimal("25"), receipt.zakat
  end

  # Hanbali: nisab 85 g ($8,500) held all year, so the 2025-05-01 dip restarts
  # the year as under the general method. Debts are subtracted (the mortgage by
  # its next 12 months), the $275 still unpaid from 2026-05-21 is a debt today,
  # and Khalid's loan was owed one full year (2025-06-01 to 2026-09-01, 457 days).
  test "under the Hanbali method unpaid zakat is a debt and a repaid doubtful debt counts its years" do
    @user.create_zakat_profile!(methodology: "hanbali")

    result = calculate
    counted = result.lines.to_h { |line| [ line.account.name, line.counted.to_i ] }
    sources = result.lines.to_h { |line| [ line.account.name, line.source ] }

    assert_equal 8_500, result.nisab
    assert_equal [ Date.new(2025, 5, 1) ], result.resets.map(&:date)
    assert_equal 0, counted["Wedding jewelry"]
    assert_equal(-1_500, counted["Credit card"])
    assert_equal(-6_000, counted["Mortgage"])
    assert_equal "hanbali_jewelry", sources["Wedding jewelry"]
    assert_equal "hanbali_debts", sources["Credit card"]
    assert_equal "aaoifi_35", sources["Mortgage"]

    due = result.dues.sole
    assert_equal Date.new(2026, 5, 21), due.date
    assert_equal 0, due.unpaid_zakat
    assert_equal 35_000, due.wealth                            # 42,500 assets - 7,500 debts
    assert_equal BigDecimal("875"), due.zakat
    assert_equal BigDecimal("275"), result.outstanding         # 875 - 600

    assert_equal BigDecimal("275"), result.unpaid_zakat
    assert_equal 7_775, result.deductions                      # 1,500 + 6,000 + 275 unpaid zakat
    assert_equal 35_125, result.wealth                         # 42,900 - 7,775
    assert_equal BigDecimal("878.13"), result.projected_zakat  # 2.5% x 35,125 = 878.125
    receipt = result.receipts.sole
    assert_equal 1, receipt.years
    assert_equal BigDecimal("25"), receipt.zakat
    assert_equal BigDecimal("903.13"), result.next_zakat       # 878.13 + 25
  end

  # Maliki: nisab 85 g held all year, so the same reset and zakat date. The home,
  # car, rental flat, jewelry and Sara's loan easily cover the $7,500 of debts, so
  # nothing is subtracted for them. Sara's loan isn't counted each year, the $425
  # still unpaid from 2026-05-21 is subtracted in full, and Khalid's repayment
  # owes one year of zakat.
  test "under the Maliki method belongings cover debts, loans count once repaid and unpaid zakat is subtracted" do
    @user.create_zakat_profile!(methodology: "maliki")

    result = calculate
    lines = result.lines.index_by { |line| line.account.name }

    assert_equal 8_500, result.nisab
    assert_equal [ Date.new(2025, 5, 1) ], result.resets.map(&:date)
    assert_equal 0, lines["Credit card"].counted
    assert_equal 0, lines["Mortgage"].counted
    assert_includes lines["Credit card"].notes, :covered_by_belongings
    assert_includes lines["Mortgage"].notes, :covered_by_belongings
    assert_equal 0, lines["Loan to Sara"].counted
    assert lines["Loan to Sara"].records_repayments
    assert_equal [ :default_treatment ], lines["Loan to Sara"].notes   # the rule itself says it counts once repaid
    assert_equal 0, lines["Wedding jewelry"].counted
    assert_equal "maliki_jewelry", lines["Wedding jewelry"].source
    assert_equal "maliki_debts", lines["Credit card"].source
    assert_equal "maliki_debts", lines["Home"].source
    assert_equal "maliki_receivables", lines["Loan to Sara"].source

    due = result.dues.sole
    assert_equal Date.new(2026, 5, 21), due.date
    assert_equal 41_000, due.wealth                            # 42,500 assets - Sara's 1,500; debts covered
    assert_equal BigDecimal("1025"), due.zakat
    assert_equal BigDecimal("425"), result.outstanding         # 1,025 - 600

    assert_equal BigDecimal("425"), result.unpaid_zakat
    assert_equal 425, result.deductions
    assert_equal 40_975, result.wealth                         # 41,400 - 425
    assert_equal BigDecimal("1024.38"), result.projected_zakat # 2.5% x 40,975 = 1,024.375
    receipt = result.receipts.sole
    assert_equal 1, receipt.years
    assert_equal BigDecimal("25"), receipt.zakat
    assert_equal BigDecimal("1049.38"), result.next_zakat      # 1,024.38 + 25
  end

  # Maliki: a $5,000 card against a $2,000 car and $1,000 lent to someone who can
  # pay leaves $2,000 to subtract. Once the loan is doubtful it can't pay debts,
  # so $3,000 is subtracted. The daily series the zakat year is tracked on agrees.
  test "under the Maliki method only the part of a debt belongings can't cover is subtracted" do
    family = Family.create!(name: "Idris", currency: "USD", locale: "en", country: "US", timezone: "UTC")
    user = User.create!(family: family, email: "idris-#{SecureRandom.hex(4)}@example.com", password: "testpassword123", role: :admin)
    user.create_zakat_profile!(methodology: "maliki")
    opened = Date.current - 100
    accounts = [
      account("Cash", Depository.new, 30_000, opened, family: family, user: user),
      account("Car", Vehicle.new, 2_000, opened, family: family, user: user),
      account("Credit card", CreditCard.new, 5_000, opened, family: family, user: user),
      loan = account("Loan to Hamid", OtherAsset.new, 1_000, opened, family: family, user: user)
    ]
    accounts.each { |a| Balance::Materializer.new(a.reload, strategy: :forward).materialize_balances }
    calculate_for = -> { Zakat::Calculator.new(user.reload, as_of: Date.current).result }

    result = calculate_for.()
    card = result.lines.find { |l| l.account.name == "Credit card" }
    assert_equal(-2_000, card.counted)
    assert_includes card.notes, :partly_covered_by_belongings
    assert_equal 28_000, result.wealth
    assert_equal result.wealth, result.monthly.last.wealth

    user.zakat_account_settings.create!(account: loan, treatment: "receivable", debtor_can_pay: false)
    result = calculate_for.()
    assert_equal 27_000, result.wealth
    assert_equal result.wealth, result.monthly.last.wealth

    user.zakat_profile.update!(methodology: "general")
    assert_equal 25_000, calculate_for.().wealth                # 30,000 - 5,000; the doubtful loan isn't counted
  end

  # Nothing is cached: each calculation reads the latest accounts, balances and
  # settings. Cash opened 200 days ago, so no zakat date (and no unpaid zakat)
  # gets in the way, and every total stays above every method's nisab.
  test "every method recalculates when accounts, transactions, debts and settings change" do
    family = Family.create!(name: "Bilal", currency: "USD", locale: "en", country: "US", timezone: "UTC")
    user = User.create!(family: family, email: "bilal-#{SecureRandom.hex(4)}@example.com", password: "testpassword123", role: :admin)
    user.create_zakat_profile!(methodology: "general")
    today = Date.current
    cash = account("Cash", Depository.new, 20_000, today - 200, family: family, user: user)
    materialize = ->(acct) { Balance::Materializer.new(acct.reload, strategy: :forward).materialize_balances }
    materialize.(cash)

    wealth = -> do
      Zakat::Methodology::KEYS.to_h do |key|
        user.zakat_profile.update!(methodology: key)
        [ key, Zakat::Calculator.new(user.reload, as_of: today).result.wealth.to_i ]
      end
    end
    every_method = ->(amount) { Zakat::Methodology::KEYS.to_h { |key| [ key, amount ] } }

    assert_equal every_method.(20_000), wealth.()

    # Counts from the day it's added, even before its balances are materialized.
    gold = Account.create!(family: family, owner: user, name: "Gold bars", balance: 5_000, currency: "USD",
                           accountable: OtherAsset.new, status: "active")
    assert_equal every_method.(25_000), wealth.()

    transaction(cash, today - 10, 2_000)                     # an expense
    materialize.(cash)
    assert_equal every_method.(23_000), wealth.()

    transaction(cash, today - 150, -1_000)                   # income added for a past date
    materialize.(cash)
    assert_equal every_method.(24_000), wealth.()

    card = account("Credit card", CreditCard.new, 1_000, today - 5, family: family, user: user)
    materialize.(card)
    assert_equal every_method.(23_000).merge("shafii" => 24_000), wealth.()   # Shafi'i doesn't subtract debts

    user.zakat_account_settings.create!(account: gold, treatment: "not_mine")
    assert_equal every_method.(18_000).merge("shafii" => 19_000), wealth.()

    car = account("Car", Vehicle.new, 3_000, today - 5, family: family, user: user)
    materialize.(car)
    assert_equal every_method.(18_000).merge("shafii" => 19_000, "maliki" => 19_000), wealth.()   # the car covers the card
  end

  test "the general method doesn't subtract unpaid zakat" do
    result = calculate

    assert_equal 0, result.unpaid_zakat
    assert_equal [ 0 ], result.dues.map(&:unpaid_zakat)
  end

  test "under the Hanafi method a year that ends below nisab owes nothing, and falling to zero restarts the year" do
    family = Family.create!(name: "Yusuf", currency: "USD", locale: "en", country: "US", timezone: "UTC")
    user = User.create!(family: family, email: "yusuf-#{SecureRandom.hex(4)}@example.com", password: "testpassword123", role: :admin)
    user.create_zakat_profile!(methodology: "hanafi")
    cash = account("Cash", Depository.new, 10_000, Date.new(2025, 1, 1), family: family, user: user)
    transaction(cash, Date.new(2025, 6, 1), 9_000)            # $1,000 mid-year: ignored
    transaction(cash, Date.new(2025, 7, 1), -9_000)           # back to $10,000
    transaction(cash, Date.new(2025, 12, 1), 5_000)           # $5,000 on the zakat date 2025-12-21
    transaction(cash, Date.new(2026, 1, 15), -5_000)          # $10,000 again: a new year starts
    transaction(cash, Date.new(2026, 6, 1), 10_000)           # $0: the year restarts
    transaction(cash, Date.new(2026, 6, 2), -9_000)           # $9,000: a new year starts
    Balance::Materializer.new(cash.reload, strategy: :forward).materialize_balances

    result = Zakat::Calculator.new(user.reload, as_of: AS_OF).result

    assert_empty result.dues
    assert_equal [ Date.new(2025, 12, 21), Date.new(2026, 6, 1) ], result.resets.map(&:date)
    assert_equal Date.new(2026, 6, 2), result.hawl_started_on
    assert_equal BigDecimal("225"), result.projected_zakat    # 2.5% x 9,000
  end

  private
    def calculate
      Zakat::Calculator.new(@user.reload, as_of: AS_OF).result
    end

    def account(name, accountable, balance, opened_on = OPENED, family: @family, user: @user)
      account = Account.create!(family: family, owner: user, name: name, balance: balance, currency: "USD",
                                accountable: accountable, status: "active")
      create_valuation(account: account, amount: balance, date: opened_on, kind: "opening_anchor")
      account
    end

    # Negative amounts are money in, positive are money out.
    def transaction(account, date, amount, category: nil)
      create_transaction(account: account, date: date, amount: amount, currency: "USD", category: category)
    end
end
