# Builds a small demo household with round numbers that exercises every Zakat
# rule. Walkthrough with the expected results: docs/zakat/demo-user.md
#
#   bin/rails zakat:demo
namespace :zakat do
  desc "Create (or reset) the Zakat demo user with simple numbers"
  task demo: :environment do
    ZakatDemo.new.run
  end
end

class ZakatDemo
  EMAIL = "zakat.demo@example.com".freeze
  # Local demo credentials, like the main demo's Password1!; never use outside development.
  PASSWORD = "ZakatDemo1!".freeze

  # All dates are fixed so the walkthrough's numbers never move.
  OPENED = Date.new(2024, 6, 1)        # Checking opens with $5,000 (below nisab)
  SALARY = Date.new(2024, 8, 1)        # +$15,000 -> $20,000, first hawl starts
  BIG_EXPENSE = Date.new(2025, 3, 1)   # -$17,000 -> $3,000, below nisab: hawl resets
  BONUS = Date.new(2025, 3, 10)        # +$27,000 -> $30,000, new hawl starts; other accounts open
  ZAKAT_PAID = Date.new(2026, 3, 5)    # $1,000 paid toward the $1,135 due on 2026-02-27
  OMAR_REPAID = Date.new(2026, 10, 1)  # Omar repays $1,000 of a doubtful debt

  def run
    raise "Run zakat:demo in development only" if Rails.env.production?

    ActiveRecord::Base.transaction do
      User.find_by(email: EMAIL)&.family&.destroy!
      build
    end
    @family.accounts.each { |account| Balance::Materializer.new(account.reload, strategy: :forward).materialize_balances }

    result = @user.reload.zakat_calculation
    puts "Zakat demo ready: #{EMAIL} (password in lib/tasks/zakat_demo.rake)"
    puts "Wealth today #{Money.new(result.wealth, 'USD').format}, last zakat due #{result.last_due&.date} " \
         "#{Money.new(result.last_due&.zakat || 0, 'USD').format}, outstanding #{Money.new(result.outstanding, 'USD').format}"
  end

  private
    def build
      @family = Family.create!(name: "Zakat Demo", currency: "USD", locale: "en", country: "US",
                               timezone: "UTC", date_format: "%Y-%m-%d")
      @user = @family.users.create!(email: EMAIL, password: PASSWORD, first_name: "Zakat", last_name: "Demo",
                                    role: "admin", onboarded_at: Time.current)
      zakat_category = @family.categories.create!(name: "Zakat", color: "#4da568")

      checking = account("Checking", Depository.new, 5_000, OPENED)
      transaction(checking, SALARY, -15_000, "Salary")
      transaction(checking, BIG_EXPENSE, 17_000, "Car repair and tuition")
      transaction(checking, BONUS, -27_000, "Bonus")
      transaction(checking, ZAKAT_PAID, 1_000, "Zakat payment", category: zakat_category)
      transaction(checking, OMAR_REPAID, -1_000, "Omar repaid part of his loan")

      account("Savings", Depository.new, 10_000)
      account("Brokerage", Investment.new(subtype: "brokerage"), 8_000)
      index_fund = account("Index fund (long term)", Investment.new(subtype: "brokerage"), 20_000)
      account("Bitcoin", Crypto.new, 2_000)
      account("Vanguard 401(k)", Investment.new, 50_000)
      account("Home", Property.new, 300_000)
      account("Rental apartment", Property.new, 150_000)
      account("Car", Vehicle.new, 20_000)
      account("Wedding jewelry", OtherAsset.new, 6_000)
      account("Gold bars", OtherAsset.new, 4_000)
      account("Loan to Ahmad", OtherAsset.new, 3_000)
      omar = account("Loan to Omar", OtherAsset.new, 1_000)
      account("Credit card", CreditCard.new, 1_000)
      car_loan = account("Car loan", Loan.new, 12_000)
      mortgage = account("Mortgage", Loan.new, 200_000)

      settings = @user.zakat_account_settings
      settings.create!(account: index_fund, treatment: "shares_long_term", zakatable_percent: 25)
      settings.create!(account: car_loan, treatment: "debt_long_term", annual_due_amount: 3_600)
      settings.create!(account: mortgage, treatment: "debt_long_term", annual_due_amount: 12_000)
      settings.create!(account: omar, treatment: "receivable", debtor_can_pay: false)
      @user.zakat_debt_receipts.create!(account: omar, amount: 1_000, currency: "USD", received_on: OMAR_REPAID)
      @user.create_zakat_profile!(year_basis: "lunar")
    end

    def account(name, accountable, balance, opened_on = BONUS)
      account = @family.accounts.create!(owner: @user, name: name, balance: balance, currency: "USD",
                                         accountable: accountable, status: "active")
      account.entries.create!(name: "Opening balance", date: opened_on, amount: balance, currency: "USD",
                              entryable: Valuation.new(kind: "opening_anchor"))
      account
    end

    # Negative amounts are inflows, positive are outflows.
    def transaction(account, date, amount, name, category: nil)
      account.entries.create!(name: name, date: date, amount: amount, currency: "USD",
                              entryable: Transaction.new(category: category))
    end
end
