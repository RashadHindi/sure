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

  test "puts the assistant sidebar in zakat mode instead of having its own AI tab" do
    get zakat_path

    assert_select "[data-testid=zakat-tabs] [role=tab]", text: "Ask AI", count: 0
    assert_select "[data-controller='zakat-assistant'][data-zakat-assistant-zakat-url-value=?]", new_chat_path(kind: "zakat")
    assert_select "[data-zakat-assistant-general-url-value=?]", chats_path
    assert_select "button[data-action='app-layout#openRightSidebar']", count: 0
    assert_select ".lg\\:hidden a[href=?]", new_chat_path(kind: "zakat"), text: /Ask AI/
    assert_select "textarea", count: 0
  end

  test "starts at the zakat questions and returns to the last general chat on leaving" do
    @user.chats.create!(title: "Earlier zakat", kind: "zakat")
    @user.update!(last_viewed_chat: chats(:one))

    get zakat_path

    assert_select "[data-zakat-assistant-zakat-url-value=?]", new_chat_path(kind: "zakat")
    assert_select "[data-zakat-assistant-general-url-value=?]", chat_path(chats(:one))
    assert_select "meta[name=turbo-cache-control][content=no-cache]"
  end

  test "other pages' assistant never opens a zakat chat" do
    @user.update!(last_viewed_chat: @user.chats.create!(title: "My zakat", kind: "zakat"))

    get root_path

    assert_select "turbo-frame#sidebar_chat[src=?]", chats_path
  end

  test "has no Ask AI button when the family's assistant is off" do
    Family.any_instance.stubs(:assistant_enabled?).returns(false)

    get zakat_path

    assert_select "a[href=?]", new_chat_path(kind: "zakat"), count: 0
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

  test "switches to the Hanafi method and back, and rejects unknown methods" do
    patch profile_zakat_path, params: { zakat_profile: { methodology: "hanafi" } }
    assert_equal "hanafi", @user.reload.zakat_profile.methodology

    get zakat_path
    assert_select "h1 + *", text: /Hanafi method/
    assert_select "select[name='zakat_profile[methodology]'] option[selected][value=hanafi]"
    assert_select "[role=tabpanel][data-id=rules]", text: /Only the start and end of the year matter/
    assert_match "value of 87.48 g of gold today", response.body
    assert_match "the value of 87.48 g of gold, priced every day", response.body
    assert_match "You need the nisab on the first and last day", response.body
    assert_match "but gold and silver jewelry is.", response.body
    assert_select "[role=tabpanel][data-id=rules]", text: /is a debt too, and is deducted until you pay it/
    assert_select "[role=tabpanel][data-id=rules]", text: /Jewelry that belongs to your wife or anyone else is their zakat/
    assert_select "[data-zakat-assistant-method-value=hanafi]"

    patch profile_zakat_path, params: { zakat_profile: { methodology: "zahiri" } }
    assert_equal "hanafi", @user.reload.zakat_profile.methodology

    patch profile_zakat_path, params: { zakat_profile: { methodology: "general" } }
    assert_equal "general", @user.reload.zakat_profile.methodology
  end

  test "the method picker defaults to the general method" do
    get zakat_path

    assert_select "select[name='zakat_profile[methodology]'] option", count: Zakat::Methodology::KEYS.size
    assert_select "select[name='zakat_profile[methodology]'] option[selected][value=general]"
    assert_match "the value of 85 g of gold, priced every day", response.body
    assert_match "One day below it and the year starts again", response.body
    assert_select "[role=tabpanel][data-id=rules]", text: /Unpaid zakat from earlier years is not deducted as a debt/
    assert_select "[data-zakat-assistant-method-value=general]"
  end

  test "the Shafi'i method shows debts as not deducted on every tab" do
    @user.zakat_account_settings.create!(account: accounts(:loan), treatment: "debt_long_term")
    patch profile_zakat_path, params: { zakat_profile: { methodology: "shafii" } }
    assert_equal "shafii", @user.reload.zakat_profile.methodology

    get zakat_path

    assert_select "h1 + *", text: /Shafi'i method/
    assert_select "select[name='zakat_profile[methodology]'] option[selected][value=shafii]"
    assert_match "the value of 85 g of gold, priced every day", response.body
    assert_match "Debts aren&#39;t subtracted in the Shafi&#39;i school", response.body
    assert_select "#zakat-accounts", text: /In the Shafi'i school debts don't reduce zakat on what you hold/
    assert_select "input[name='zakat_account_setting[annual_due_amount]']", count: 0
    assert_select "[role=tabpanel][data-id=calculation]", text: /not subtracted by your method/
    assert_select "[role=tabpanel][data-id=rules]", text: /Debts are not deducted/
    assert_select "[role=tabpanel][data-id=rules]", text: /doesn't add gold to silver/
    assert_select "[role=tabpanel][data-id=rules] a[href*=?]", "darul-iftaa-jordan/226013"
    assert_select "[data-zakat-assistant-method-value=shafii]"
  end

  test "the Hanbali method follows the Hanbali school on every tab" do
    @user.zakat_account_settings.create!(account: accounts(:loan), treatment: "debt_long_term")
    patch profile_zakat_path, params: { zakat_profile: { methodology: "hanbali" } }
    assert_equal "hanbali", @user.reload.zakat_profile.methodology

    get zakat_path

    assert_select "h1 + *", text: /Hanbali method/
    assert_select "select[name='zakat_profile[methodology]'] option[selected][value=hanbali]"
    assert_match "the value of 85 g of gold, priced every day", response.body
    assert_match "One day below it and the year starts again", response.body
    assert_match "minus debts you can subtract, including zakat you still owe", response.body
    assert_select "input[name='zakat_account_setting[annual_due_amount]']"
    assert_select "[role=tabpanel][data-id=rules]", text: /has its own year, so paying it on your zakat date counts as paying it early/
    assert_select "[role=tabpanel][data-id=rules]", text: /zakat is a debt owed to Allah/
    assert_select "[role=tabpanel][data-id=rules]", text: /The Hanbali texts subtract the whole debt/
    assert_select "[role=tabpanel][data-id=rules] a[href*=?]", "islamweb.net/audio/lectures/fullcontent/347087"
    assert_select "[data-zakat-assistant-method-value=hanbali]"
  end

  test "under the Hanbali method a repaid doubtful debt counts the years it was owed" do
    account = accounts(:other_asset)
    @user.zakat_account_settings.create!(account: account, treatment: "receivable", debtor_can_pay: false)
    @user.create_zakat_profile!(methodology: "hanbali")

    post account_receipts_zakat_path(account_id: account.id, tab: "accounts"),
         params: { zakat_debt_receipt: { amount: 100, received_on: Date.current } }
    assert_equal "Repayment recorded. Zakat for the years it was owed is now added for it.", flash[:notice]

    get zakat_path(tab: "accounts")
    assert_select "#zakat-group-receipts", text: /Zakat on repaid debts for the years they were owed/
    assert_select "#zakat-accounts", text: /the Hanbali school lets you pay this each year or for all the years once repaid/
  end

  test "the Maliki method follows the Maliki school on every tab" do
    patch profile_zakat_path, params: { zakat_profile: { methodology: "maliki" } }
    assert_equal "maliki", @user.reload.zakat_profile.methodology

    get zakat_path

    assert_select "h1 + *", text: /Maliki method/
    assert_select "select[name='zakat_profile[methodology]'] option[selected][value=maliki]"
    assert_match "the value of 85 g of gold, priced every day", response.body
    assert_match "One day below it and the year starts again", response.body
    assert_match "minus debts your belongings can&#39;t cover and zakat you still owe", response.body
    assert_select "[role=tabpanel][data-id=rules]", text: /zakat may be paid only about a month early/
    assert_select "[role=tabpanel][data-id=rules]", text: /Debts are first set against belongings that could be sold to pay them/
    assert_select "[role=tabpanel][data-id=rules]", text: /The Maliki texts count the whole debt/
    assert_select "[role=tabpanel][data-id=rules] a[href=?]", "https://sunnah.com/malik/17"
    assert_select "[data-zakat-assistant-method-value=maliki]"
  end

  test "under the Maliki method a debt the user's belongings can pay isn't subtracted" do
    @user.zakat_account_settings.create!(account: accounts(:property), treatment: "personal_use")
    @user.create_zakat_profile!(methodology: "maliki")

    get zakat_path(tab: "accounts")

    assert_select "#zakat-accounts li", text: /Credit Card.*Not subtracted.*Your belongings can pay all of this debt, so none of it is subtracted/m
    assert_select "#zakat-accounts", text: /In the Maliki school their value is set against your debts first/
  end

  test "under the Maliki method any repaid loan owes one year of zakat" do
    account = accounts(:other_asset)
    @user.zakat_account_settings.create!(account: account, treatment: "receivable", debtor_can_pay: true)
    @user.create_zakat_profile!(methodology: "maliki")

    get zakat_path(tab: "accounts")
    assert_select "#zakat-accounts", text: /money you lent owes zakat once, for one year, when it is repaid/
    assert_select "#zakat-accounts", text: /Not counted each year. Record repayments below; each one/, count: 0
    assert_select "form[action=?]", account_receipts_zakat_path(account_id: account.id, tab: "accounts")

    post account_receipts_zakat_path(account_id: account.id, tab: "accounts"),
         params: { zakat_debt_receipt: { amount: 100, received_on: Date.current } }
    assert_equal "Repayment recorded. One year of zakat is now added for it.", flash[:notice]

    get zakat_path(tab: "accounts")
    assert_select "#zakat-group-receipts", text: /One year of zakat on repaid loans/
    assert_select "#zakat-accounts", text: /Repayment from #{account.name} on .+ \(one year of zakat\)/
  end

  test "under the Shafi'i method a repaid doubtful debt counts the years it was owed" do
    account = accounts(:other_asset)
    @user.zakat_account_settings.create!(account: account, treatment: "receivable", debtor_can_pay: false)
    @user.create_zakat_profile!(methodology: "shafii")

    post account_receipts_zakat_path(account_id: account.id, tab: "accounts"),
         params: { zakat_debt_receipt: { amount: 100, received_on: Date.current } }
    assert_equal "Repayment recorded. Zakat for the years it was owed is now added for it.", flash[:notice]

    get zakat_path(tab: "accounts")
    assert_select "#zakat-group-receipts", text: /Zakat on repaid debts for the years they were owed/
    assert_select "#zakat-accounts", text: /Repayment of doubtful debt from #{account.name}/
  end

  test "under the Hanafi method a doubtful debt has no repayment to record" do
    account = accounts(:other_asset)
    @user.zakat_account_settings.create!(account: account, treatment: "receivable", debtor_can_pay: false)
    @user.zakat_debt_receipts.create!(account: account, amount: 100, currency: "USD", received_on: Date.current)
    @user.create_zakat_profile!(methodology: "hanafi")

    get zakat_path

    assert_select "input[name='zakat_debt_receipt[amount]']", count: 0
    assert_select "#zakat-group-receipts", count: 0
    assert_select "#zakat-accounts", text: /Once repaid, the money is in your accounts and is zakated with them/
  end

  test "under the Hanafi method unpaid zakat is shown as a debt" do
    @user.create_zakat_profile!(methodology: "hanafi")
    result = Zakat::Calculator.new(@user).result
    Zakat::Calculator.any_instance.stubs(:result).returns(result.with(unpaid_zakat: BigDecimal("140"), deductions: result.deductions + 140))

    get zakat_path

    assert_select "#zakat-unpaid-zakat", text: /Zakat still to pay/
    assert_select "#zakat-unpaid-zakat", text: /−\$140\.00/
    assert_select "#zakat-unpaid-zakat a[href*=?]", "qibla-hanafi"
    assert_select "#zakat-group-deducted"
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
