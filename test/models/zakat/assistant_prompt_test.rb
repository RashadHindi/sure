require "test_helper"

class Zakat::AssistantPromptTest < ActiveSupport::TestCase
  setup do
    @user = users(:family_admin)
    @zakat_chat = @user.chats.create!(title: "Zakat", kind: "zakat")
    @general_chat = @user.chats.create!(title: "Budget")
  end

  test "a zakat chat gets only the zakat tools and zakat-only instructions" do
    config = Assistant.config_for(@zakat_chat)

    assert_equal [ Assistant::Function::GetZakat, Assistant::Function::GetZakatRules, Assistant::Function::WebSearch ], config[:functions]
    assert_match "You only discuss zakat", config[:instructions]
    assert_match "comparison table", config[:instructions]
    assert_match "Currency: USD", config[:instructions]
  end

  test "the zakat instructions follow the method the user picked" do
    assert_match "## The user's method", Assistant.config_for(@zakat_chat)[:instructions]
    assert_match "The user's zakat method: General method.", Assistant.config_for(@zakat_chat)[:instructions]

    @user.create_zakat_profile!(methodology: "hanafi")
    instructions = Assistant.config_for(@zakat_chat.reload)[:instructions]

    assert_match "The user's zakat method: Hanafi method.", instructions
    assert_match "20 mithqal of gold", instructions

    @user.zakat_profile.update!(methodology: "shafii")
    assert_match "The user's zakat method: Shafi'i method.", Assistant.config_for(@zakat_chat.reload)[:instructions]

    @user.zakat_profile.update!(methodology: "hanbali")
    instructions = Assistant.config_for(@zakat_chat.reload)[:instructions]
    assert_match "The user's zakat method: Hanbali method.", instructions
    assert_match "a debt owed to Allah", instructions

    @user.zakat_profile.update!(methodology: "maliki")
    instructions = Assistant.config_for(@zakat_chat.reload)[:instructions]
    assert_match "The user's zakat method: Maliki method.", instructions
    assert_match "first set against belongings that could pay it", instructions
  end

  test "a general chat keeps the full assistant and never gets web search" do
    config = Assistant.config_for(@general_chat)

    assert_includes config[:functions], Assistant::Function::GetTransactions
    assert_includes config[:functions], Assistant::Function::GetZakatRules
    assert_not_includes config[:functions], Assistant::Function::WebSearch
    assert_no_match "You only discuss zakat", config[:instructions]
  end

  test "a zakat chat stays on the builtin assistant when the family uses an external one" do
    @user.family.update!(assistant_type: "external")

    assert_instance_of Assistant::Builtin, Assistant.for_chat(@zakat_chat)
    assert_instance_of Assistant::External, Assistant.for_chat(@general_chat)
  end

  test "web search is declared as a provider-hosted tool" do
    definition = Assistant::Function::WebSearch.new(@user).to_definition

    assert_equal "web_search", definition[:name]
    assert_equal "web_search", definition[:hosted]
  end
end
