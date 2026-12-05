require "test_helper"

class Assistant::Function::GetZakatTest < ActiveSupport::TestCase
  setup do
    @user = users(:family_admin)
    @fn = Assistant::Function::GetZakat.new(@user)
    GoldPrice.stubs(:ensure_fetched)
    GoldPrice.create!(date: 2.years.ago.to_date, price_per_gram_usd: 100)
  end

  test "is offered to the assistant" do
    assert_includes Assistant.function_classes(@user), Assistant::Function::GetZakat
    assert_equal "get_zakat", @fn.to_definition[:name]
  end

  test "returns the calculation with each account's rule and source" do
    result = @fn.call

    assert_equal "general", result[:methodology][:key]
    assert_equal 85, result[:methodology][:nisab_grams_of_gold]
    checking = result[:accounts].find { |a| a[:name] == "Checking Account" }
    assert_equal "Cash and bank balance", checking[:treatment]
    assert_match "IIFA Resolution 21", checking[:source]
    assert_equal 12, result[:monthly_estimates].size
  end

  test "explains each account and the rules by the user's method" do
    @user.zakat_account_settings.create!(account: accounts(:other_asset), treatment: "personal_jewelry")

    general = Assistant::Function::GetZakat.new(@user.reload).call
    jewelry = general[:accounts].find { |a| a[:name] == accounts(:other_asset).name }
    assert_match "Not counted", jewelry[:rule]
    assert_equal "General method", general[:methodology][:name]

    @user.create_zakat_profile!(methodology: "hanafi")
    hanafi = Assistant::Function::GetZakat.new(@user.reload).call
    jewelry = hanafi[:accounts].find { |a| a[:name] == accounts(:other_asset).name }

    assert_equal "Hanafi method", hanafi[:methodology][:name]
    assert_equal 87.48, hanafi[:methodology][:nisab_grams_of_gold]
    assert_match "The Hanafi school makes gold and silver jewelry zakatable", jewelry[:rule]
    assert_match "Hanafi school on gold and silver jewelry", jewelry[:source]
    topics = hanafi[:methodology][:rules].to_h { |r| [ r[:topic], r[:rule] ] }
    assert_match "only at the start and end of the year", topics["Zakat year (hawl) continuity"]
    assert_match "subtracted from zakatable wealth", topics["Zakat you haven't paid yet"]
    assert_equal "$0.00", hanafi[:unpaid_zakat_subtracted]
  end

  test "under the Shafi'i method debts are explained as not subtracted" do
    @user.create_zakat_profile!(methodology: "shafii")

    result = Assistant::Function::GetZakat.new(@user.reload).call
    loan = result[:accounts].find { |a| a[:name] == accounts(:loan).name }

    assert_equal "Shafi'i method", result[:methodology][:name]
    assert_equal "$0.00", loan[:counted]
    assert_match "In the Shafi'i school debts don't reduce zakat", loan[:rule]
    assert_equal "$0.00", result[:deducted_debts]
  end

  test "under the Hanbali method the tool gives the Hanbali rules" do
    @user.create_zakat_profile!(methodology: "hanbali")

    result = Assistant::Function::GetZakat.new(@user.reload).call
    topics = result[:methodology][:rules].to_h { |r| [ r[:topic], r[:rule] ] }

    assert_equal "Hanbali method", result[:methodology][:name]
    assert_match "has its own year in the Hanbali school", topics["Money gained during the year"]
    assert_match "subtracted from zakatable wealth", topics["Zakat you haven't paid yet"]
    assert_match "for every full year it was owed", topics["Money owed to you"]
  end

  test "under the Maliki method the tool explains belongings covering debts and loans counted once repaid" do
    @user.create_zakat_profile!(methodology: "maliki")

    result = Assistant::Function::GetZakat.new(@user.reload).call
    topics = result[:methodology][:rules].to_h { |r| [ r[:topic], r[:rule] ] }
    card = result[:accounts].find { |a| a[:name] == accounts(:credit_card).name }

    assert_equal "Maliki method", result[:methodology][:name]
    assert_match "first set against belongings", topics["Debts you owe"]
    assert_match "owes zakat once, for one year, when it is repaid", topics["Money owed to you"]
    assert_equal "$0.00", card[:counted]
    assert_includes card[:notes], I18n.t("zakat.notes.covered_by_belongings")
  end
end
