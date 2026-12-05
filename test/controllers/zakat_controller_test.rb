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
    assert_select "#zakat-totals", text: /Still to pay/
    assert_select "[data-testid=zakat-tabs] [role=tab]", count: ZakatController::TABS.size
    assert_select "input[type=search][aria-label='Search accounts']"
  end

  test "the Ask AI tab starts zakat chats" do
    User.any_instance.stubs(:ai_available?).returns(true)
    @user.update!(ai_enabled: true)

    get zakat_path(tab: "ask_ai")

    assert_select "#zakat-ask-ai form[action='#{chats_path}'] input[name='chat[kind]'][value=zakat]"
    assert_select "#zakat-ask-ai textarea[name='chat[content]']"
  end

  test "the Ask AI tab explains when AI isn't set up" do
    User.any_instance.stubs(:ai_available?).returns(false)

    get zakat_path(tab: "ask_ai")

    assert_select "#zakat-ask-ai", text: /isn't set up/
    assert_select "#zakat-ask-ai form", count: 0
  end

  test "opens the tab named in the URL" do
    get zakat_path(tab: "history")

    assert_select "[data-testid=zakat-tabs] [role=tab][aria-selected=true]", text: "History"
    assert_select "[role=tabpanel][data-id=history]:not(.hidden)"
    assert_select "[role=tabpanel][data-id=overview].hidden"
  end

  test "saving the zakat year returns to the tab it was changed on" do
    patch profile_zakat_path, params: { zakat_profile: { year_basis: "solar" } },
                              headers: { "Referer" => zakat_url(tab: "calculation") }

    assert_redirected_to zakat_path(tab: "calculation")
    assert_equal "solar", @user.reload.zakat_profile.year_basis
  end

  test "ignores unknown tabs when redirecting" do
    patch profile_zakat_path, params: { tab: "../admin", zakat_profile: { year_basis: "lunar" } }

    assert_redirected_to zakat_path
  end

  test "renders every treatment's extra fields" do
    settings = @user.zakat_account_settings
    settings.create!(account: accounts(:other_asset), treatment: "receivable", debtor_can_pay: false)
    settings.create!(account: accounts(:investment), treatment: "shares_long_term", zakatable_percent: 25)
    settings.create!(account: accounts(:loan), treatment: "debt_long_term", annual_due_amount: 1_200)
    @user.zakat_debt_receipts.create!(account: accounts(:other_asset), amount: 100, currency: "USD", received_on: Date.current)

    get zakat_path

    assert_response :success
    assert_select "input[type=checkbox][name='zakat_account_setting[debtor_can_pay]']:not([checked])"
    assert_select "input[name='zakat_account_setting[zakatable_percent]'][value='25.0']"
    assert_select "input[name='zakat_account_setting[annual_due_amount]']"
    assert_select "input[name='zakat_debt_receipt[amount]']"
    assert_select "#zakat-history"
  end

  test "unticking the debtor checkbox saves false" do
    account = accounts(:other_asset)
    @user.zakat_account_settings.create!(account: account, treatment: "receivable")

    patch account_zakat_path(account_id: account.id), params: { zakat_account_setting: { treatment: "receivable", debtor_can_pay: "false" } }

    assert_not @user.zakat_account_settings.find_by(account: account).debtor_can_pay
  end

  test "renders when the gold price is unavailable" do
    GoldPrice.delete_all

    get zakat_path

    assert_response :success
    assert_match "couldn&#39;t get the gold price", response.body
  end

  test "updates an account's treatment" do
    account = accounts(:other_asset)

    patch account_zakat_path(account_id: account.id, tab: "accounts"), params: { zakat_account_setting: { treatment: "gold_investment" } }

    assert_redirected_to zakat_path(tab: "accounts")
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
