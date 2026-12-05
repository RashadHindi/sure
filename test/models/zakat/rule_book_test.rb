require "test_helper"

class Zakat::RuleBookTest < ActiveSupport::TestCase
  setup do
    @book = Zakat::RuleBook.new(Zakat::Methodology.for("general"))
  end

  test "describes every account treatment the calculator can apply" do
    keys = @book.treatments.map { |t| t[:key] }

    assert_equal Zakat::Treatment::ALL.keys.sort, keys.sort
    @book.treatments.each { |t| assert t[:rule].present?, "#{t[:key]} has no rule text" }
  end

  test "every rule names a known source and other views attach to real topics" do
    rule_keys = @book.rules.map(&:key)

    @book.rules.each { |r| assert_nothing_raised { Zakat.source(r.source_key) } }
    assert_empty Zakat::RuleBook::OTHER_VIEWS.keys - rule_keys
  end

  test "states the rules the methodology actually uses" do
    nisab = @book.rules.find { |r| r.key == "nisab" }
    rate = @book.rules.find { |r| r.key == "rate_and_year" }

    assert_match "#{Zakat::Methodology::GOLD_NISAB_GRAMS} g of gold", nisab.app_rule
    assert_match "2.5% of net zakatable wealth after a lunar year of 354 days", rate.app_rule

    solar = Zakat::RuleBook.new(Zakat::Methodology.for("general", year_basis: "solar"))
    assert_match "2.577% of net zakatable wealth after a solar year of 365 days", solar.rules.find { |r| r.key == "rate_and_year" }.app_rule
  end

  test "lists other schools' views next to the app's rule" do
    jewelry = @book.to_h[:rules].find { |r| r[:topic] == "Jewelry" }

    assert_match "exempt", jewelry[:app_rule]
    assert jewelry[:other_views].any? { |v| v[:held_by].include?("Hanafi") }
    assert_equal "Majority view (Maliki, Shafi'i, Hanbali) on jewelry", jewelry[:source][:title]
  end
end
