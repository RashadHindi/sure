require "test_helper"

class Assistant::Function::GetZakatRulesTest < ActiveSupport::TestCase
  setup do
    @user = users(:family_admin)
    @fn = Assistant::Function::GetZakatRules.new(@user)
  end

  test "is offered to the general assistant too" do
    assert_includes Assistant.function_classes(@user), Assistant::Function::GetZakatRules
    assert_equal "get_zakat_rules", @fn.to_definition[:name]
  end

  test "returns the rule book for the user's zakat year" do
    @user.create_zakat_profile!(year_basis: "solar")

    result = @fn.call

    assert_equal "general", result[:methodology][:key]
    rate = result[:rules].find { |r| r[:topic] == "Rate and zakat year" }
    assert_match "2.577%", rate[:app_rule]
    assert result[:rules].all? { |r| r[:source].nil? || r[:source][:title].present? }
    assert_includes result[:account_treatments].map { |t| t[:key] }, "receivable"
    assert result[:limits].any? { |l| l.include?("not a fatwa") }
  end
end
