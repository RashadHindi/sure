require "test_helper"

class ZakatControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:family_admin)
    sign_in @user
    ensure_tailwind_build
    GoldPrice.stubs(:ensure_fetched)
    GoldPrice.create!(date: 2.years.ago.to_date, price_per_gram_usd: 100)
  end

  test "shows the zakat page with each account's rule" do
    get zakat_path

    assert_response :success
    assert_select "h1", text: "Zakat"
    assert_select "#zakat-accounts", text: /Checking Account/
    assert_select "[data-controller='zakat-chart']"
  end

  test "renders when the gold price is unavailable" do
    GoldPrice.delete_all

    get zakat_path

    assert_response :success
    assert_match "couldn&#39;t get the gold price", response.body
  end

  test "updates an account's treatment" do
    account = accounts(:other_asset)

    patch account_zakat_path(account_id: account.id), params: { zakat_account_setting: { treatment: "gold_investment" } }

    assert_redirected_to zakat_path(anchor: "zakat-accounts")
    assert_equal "gold_investment", @user.zakat_account_settings.find_by(account: account).treatment
  end

  test "cannot set a treatment on an account outside the user's finances" do
    other_family_account = Account.create!(family: families(:empty), name: "Elsewhere", balance: 10, currency: "USD",
                                           accountable: Depository.new, status: "active")

    patch account_zakat_path(account_id: other_family_account.id), params: { zakat_account_setting: { treatment: "cash" } }

    assert_response :not_found
    assert_not ZakatAccountSetting.exists?(account: other_family_account)
  end

  test "rejects a liability treatment on an asset" do
    patch account_zakat_path(account_id: accounts(:depository).id), params: { zakat_account_setting: { treatment: "debt_current" } }

    assert_not @user.zakat_account_settings.exists?(account: accounts(:depository))
  end

  test "switches to the solar year" do
    patch profile_zakat_path, params: { zakat_profile: { year_basis: "solar" } }

    assert_equal "solar", @user.reload.zakat_profile.year_basis
  end

  test "records a repayment on a doubtful debt" do
    account = accounts(:other_asset)
    @user.zakat_account_settings.create!(account: account, treatment: "receivable", debtor_can_pay: false)

    post account_receipts_zakat_path(account_id: account.id), params: { zakat_debt_receipt: { amount: 100, received_on: Date.current } }

    assert_equal 100, @user.zakat_debt_receipts.last.amount
  end
end
