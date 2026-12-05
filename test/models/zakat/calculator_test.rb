require "test_helper"

class Zakat::CalculatorTest < ActiveSupport::TestCase
  include EntriesTestHelper

  setup do
    @family = Family.create!(name: "Zakat family", currency: "USD", locale: "en", country: "US", timezone: "UTC")
    @user = User.create!(family: @family, email: "zakat-#{SecureRandom.hex(4)}@example.com", password: "testpassword123", role: :admin)
    @as_of = Date.current
    GoldPrice.stubs(:ensure_fetched)
    # 100 USD per gram -> nisab 8,500 USD
    GoldPrice.create!(date: @as_of - 5.years, price_per_gram_usd: 100)
  end

  test "cash held above nisab for a full lunar year is due at 2.5% of the anniversary balance" do
    checking = create_account("Checking", Depository.new, opening: 20_000, opened_on: @as_of - 400)

    result = calculate

    assert_equal :in_hawl, result.status
    assert_equal 20_000, result.wealth
    assert_equal 8_500, result.nisab
    assert_equal @as_of - 400 + 354, result.last_due.date
    assert_equal 500, result.last_due.zakat
    assert_equal 500, result.projected_zakat
    assert_equal "cash", result.lines.find { |l| l.account == checking }.treatment
  end

  test "editing a transaction in an earlier month that drops wealth below nisab resets the hawl" do
    checking = create_account("Checking", Depository.new, opening: 10_000, opened_on: @as_of - 400)
    assert_equal @as_of - 400 + 354, calculate.last_due.date

    entry = create_transaction(account: checking, date: @as_of - 200, amount: 5_000, currency: "USD")
    create_transaction(account: checking, date: @as_of - 199, amount: -5_000, currency: "USD")
    materialize(checking)

    result = calculate
    assert_nil result.last_due
    assert_equal @as_of - 199, result.hawl_started_on

    entry.destroy!
    materialize(checking)
    assert_equal @as_of - 400 + 354, calculate.last_due.date
  end

  test "home and car are exempt and credit cards are deducted" do
    create_account("Checking", Depository.new, opening: 12_000, opened_on: @as_of - 30)
    create_account("Home", Property.new, opening: 300_000, opened_on: @as_of - 30)
    create_account("Car", Vehicle.new, opening: 20_000, opened_on: @as_of - 30)
    create_account("Card", CreditCard.new, opening: 2_000, opened_on: @as_of - 30)

    result = calculate

    assert_equal 12_000, result.zakatable_assets
    assert_equal 2_000, result.deductions
    assert_equal 10_000, result.wealth
  end

  test "long-term debt only deducts the next twelve months of instalments" do
    create_account("Checking", Depository.new, opening: 50_000, opened_on: @as_of - 30)
    mortgage = create_account("Mortgage", Loan.new, opening: 200_000, opened_on: @as_of - 30)
    @user.zakat_account_settings.create!(account: mortgage, treatment: "debt_long_term", annual_due_amount: 12_000)

    assert_equal 38_000, calculate.wealth
  end

  test "long-term shares count only the zakatable percentage and personal jewelry is exempt" do
    shares = create_account("Index fund", Investment.new, opening: 40_000, opened_on: @as_of - 30)
    jewelry = create_account("Wedding jewelry", OtherAsset.new, opening: 15_000, opened_on: @as_of - 30)
    @user.zakat_account_settings.create!(account: shares, treatment: "shares_long_term", zakatable_percent: 25)

    result = calculate

    assert_equal "personal_jewelry", result.lines.find { |l| l.account == jewelry }.treatment
    assert_equal 10_000, result.wealth
  end

  test "a doubtful debt is not counted until received, then owes one year of zakat" do
    create_account("Checking", Depository.new, opening: 10_000, opened_on: @as_of - 30)
    loan_to_friend = create_account("Loan to Ahmad", OtherAsset.new, opening: 4_000, opened_on: @as_of - 30)
    @user.zakat_account_settings.create!(account: loan_to_friend, treatment: "receivable", debtor_can_pay: false)
    @user.zakat_debt_receipts.create!(account: loan_to_friend, amount: 1_000, currency: "USD", received_on: @as_of - 1)

    result = calculate

    assert_equal 10_000, result.wealth
    assert_equal 25, result.receipts_zakat
  end

  test "repayments on a debt the debtor can pay are not counted again" do
    create_account("Checking", Depository.new, opening: 10_000, opened_on: @as_of - 30)
    loan_to_friend = create_account("Loan to Ahmad", OtherAsset.new, opening: 4_000, opened_on: @as_of - 30)
    setting = @user.zakat_account_settings.create!(account: loan_to_friend, treatment: "receivable", debtor_can_pay: false)
    @user.zakat_debt_receipts.create!(account: loan_to_friend, amount: 1_000, currency: "USD", received_on: @as_of - 1)
    setting.update!(debtor_can_pay: true)

    result = calculate

    assert_equal 14_000, result.wealth
    assert_empty result.receipts
    assert_equal 0, result.receipts_zakat
  end

  test "below nisab owes nothing" do
    create_account("Checking", Depository.new, opening: 5_000, opened_on: @as_of - 400)

    result = calculate

    assert_equal :below_nisab, result.status
    assert_equal :below_nisab, result.headline
    assert_equal 0, result.projected_zakat
    assert_nil result.hawl_started_on
  end

  test "only accounts included in the user's finances are counted" do
    other = User.create!(family: @family, email: "other-#{SecureRandom.hex(4)}@example.com", password: "testpassword123", role: :member)
    create_account("Mine", Depository.new, opening: 10_000, opened_on: @as_of - 30)
    create_account("Theirs", Depository.new, opening: 90_000, opened_on: @as_of - 30, owner: other)

    assert_equal 10_000, calculate.wealth
  end

  test "solar year uses 2.577%" do
    create_account("Checking", Depository.new, opening: 100_000, opened_on: @as_of - 30)
    @user.create_zakat_profile!(year_basis: "solar")

    assert_equal 2_577, calculate.projected_zakat
  end

  test "the hawl is anchored at the first record, not a fixed window" do
    create_account("Checking", Depository.new, opening: 20_000, opened_on: @as_of - 5 * 354 - 10)

    result = calculate

    assert_equal 5, result.dues.size
    assert_equal @as_of - 10, result.last_due.date
    # The records begin above nisab, so the real hawl may predate them.
    assert_includes result.warnings, [ :limited_history, @as_of - 5 * 354 - 10 ]
  end

  test "payments in a Zakat category settle the latest due, oldest first" do
    checking = create_account("Checking", Depository.new, opening: 20_000, opened_on: @as_of - 400)
    category = @family.categories.create!(name: "Zakat", color: "#4da568")
    create_transaction(account: checking, date: @as_of - 30, amount: 300, currency: "USD", category: category)
    materialize(checking)

    due = calculate.last_due
    assert_equal :partial, due.payment_status
    assert_equal 300, due.paid
    assert_equal 200, calculate.outstanding
    assert_equal :outstanding, calculate.headline

    create_transaction(account: checking, date: @as_of - 5, amount: 250, currency: "USD", category: category)
    materialize(checking)

    result = calculate
    assert_equal :all_paid, result.headline
    # 2.5% of the $19,450 left after paying, less the $50 already paid in advance
    assert_equal BigDecimal("436.25"), result.next_zakat
    assert_equal :paid, result.last_due.payment_status
    assert_equal 0, result.outstanding
    assert_equal 50, result.paid_in_advance
  end

  test "older dues are not tracked unless the user tracks payments from an earlier date" do
    create_account("Checking", Depository.new, opening: 20_000, opened_on: @as_of - 800)

    result = calculate
    assert_equal [ :unpaid, :not_tracked ], result.dues.map(&:payment_status)
    assert_equal 500, result.outstanding

    @user.create_zakat_profile!(payments_tracked_from: @as_of - 800)
    assert_equal 1_000, calculate.outstanding
  end

  test "without a Zakat category nothing is treated as a payment" do
    create_account("Checking", Depository.new, opening: 20_000, opened_on: @as_of - 400)

    result = calculate
    assert_not result.payment_category_found
    assert_equal :unpaid, result.last_due.payment_status
  end

  test "retirement accounts are recognised by name and a negative asset balance is labelled as a deduction" do
    create_account("Checking", Depository.new, opening: 12_000, opened_on: @as_of - 30)
    retirement = create_account("Vanguard 401(k)", Investment.new, opening: 50_000, opened_on: @as_of - 30)
    overdrawn = create_account("Savings", Depository.new, opening: -2_000, opened_on: @as_of - 30)

    result = calculate

    assert_equal "retirement_locked", result.lines.find { |l| l.account == retirement }.treatment
    overdrawn_line = result.lines.find { |l| l.account == overdrawn }
    assert_includes overdrawn_line.notes, :negative_balance
    assert_equal 2_000, result.deductions
    assert_equal 10_000, result.wealth
  end

  private
    def calculate
      Zakat::Calculator.new(@user.reload, as_of: @as_of).result
    end

    def create_account(name, accountable, opening:, opened_on:, owner: @user)
      account = Account.create!(family: @family, owner: owner, name: name, balance: opening, currency: "USD", accountable: accountable, status: "active")
      create_valuation(account: account, amount: opening, date: opened_on, kind: "opening_anchor")
      materialize(account)
      account
    end

    def materialize(account)
      Balance::Materializer.new(account.reload, strategy: :forward).materialize_balances
    end
end
