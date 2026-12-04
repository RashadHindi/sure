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
end
