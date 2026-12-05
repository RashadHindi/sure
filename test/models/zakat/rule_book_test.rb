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
    # Keeping unpaid zakat as owed, rather than subtracting it, is how the app tracks dues, not a ruling.
    sourced, unsourced = @book.rules.partition(&:source_key)

    assert_equal [ "unpaid_zakat" ], unsourced.map(&:key)
    sourced.each { |r| assert_nothing_raised { Zakat.source(r.source_key) } }
    assert_empty Zakat::RuleBook::OTHER_VIEWS.keys - rule_keys
  end

  test "the general method keeps unpaid zakat owed and shows the Hanafi deduction as another view" do
    unpaid = @book.rules.find { |r| r.key == "unpaid_zakat" }

    assert_match "not subtracted", unpaid.app_rule
    assert unpaid.other_views.any? { |v| v.held_by.start_with?("Hanafi school") }
  end

  test "states the rules the methodology actually uses" do
    nisab = @book.rules.find { |r| r.key == "nisab" }
    rate = @book.rules.find { |r| r.key == "rate_and_year" }

    assert_match "#{Zakat::Methodology::GOLD_NISAB_GRAMS} g of gold", nisab.app_rule
    assert_match "2.5% of net zakatable wealth after a lunar year of 354 days", rate.app_rule

    solar = Zakat::RuleBook.new(Zakat::Methodology.for("general", year_basis: "solar"))
    assert_match "2.577% of net zakatable wealth after a solar year of 365 days", solar.rules.find { |r| r.key == "rate_and_year" }.app_rule
  end

  test "the Hanafi rule book states the Hanafi rules and lists the majority as the other view" do
    book = Zakat::RuleBook.new(Zakat::Methodology.for("hanafi"))
    rules = book.rules.index_by(&:key)

    assert_match "87.48 g of gold", rules["nisab"].app_rule
    assert_match "only at the start and end of the year", rules["hawl_continuity"].app_rule
    assert_match "joins the wealth already held", rules["new_wealth_and_paying_early"].app_rule
    assert_match "even when worn", rules["jewelry"].app_rule
    assert_match "zakated with your other money", rules["debts_owed_to_you"].app_rule
    assert_equal "hanafi_jewelry", rules["jewelry"].source_key
    assert rules["jewelry"].other_views.any? { |v| v.held_by.start_with?("Majority") }
    assert_not rules["jewelry"].other_views.any? { |v| v.held_by.start_with?("Hanafi") }
    assert rules["nisab"].other_views.any? { |v| v.view.include?("612.36 g") }
    assert_match "Not mine", rules["jewelry"].app_rule
    assert_match "subtracted from zakatable wealth until it is paid", rules["unpaid_zakat"].app_rule
    assert_equal "hanafi_unpaid_zakat", rules["unpaid_zakat"].source_key
    assert rules["unpaid_zakat"].other_views.any? { |v| v.held_by.include?("MuftiOnline") }

    book.rules.each { |r| assert_nothing_raised { Zakat.source(r.source_key) } }
    book.treatments.each { |t| assert t[:rule].present?, "#{t[:key]} has no rule text" }
    assert_empty Zakat::RuleBook::HANAFI_OTHER_VIEWS.keys - book.rules.map(&:key)
  end

  test "the Shafi'i rule book states the Shafi'i rules and lists the general rules as other views" do
    book = Zakat::RuleBook.new(Zakat::Methodology.for("shafii"))
    rules = book.rules.index_by(&:key)

    assert_match "85 g of gold", rules["nisab"].app_rule
    assert_match "One day below nisab restarts the year", rules["hawl_continuity"].app_rule
    assert_match "has its own year in the Shafi'i school", rules["new_wealth_and_paying_early"].app_rule
    assert_match "Debts are not subtracted", rules["debts_you_owe"].app_rule
    assert_match "for every full year it was owed", rules["debts_owed_to_you"].app_rule
    assert_match "exempt", rules["jewelry"].app_rule
    assert_equal "shafii_debts", rules["debts_you_owe"].source_key
    assert_equal "shafii_jewelry", rules["jewelry"].source_key
    assert rules["debts_you_owe"].other_views.any? { |v| v.held_by.start_with?("AAOIFI") }
    assert_not rules["debts_you_owe"].other_views.any? { |v| v.held_by.start_with?("Shafi'i") }
    assert rules["debts_owed_to_you"].other_views.any? { |v| v.held_by.start_with?("IIFA Resolution 1") }
    assert rules["nisab"].other_views.any? { |v| v.view.include?("595 g") }

    sourced, unsourced = book.rules.partition(&:source_key)
    assert_equal [ "unpaid_zakat" ], unsourced.map(&:key)
    sourced.each { |r| assert_nothing_raised { Zakat.source(r.source_key) } }
    book.treatments.each { |t| assert t[:rule].present?, "#{t[:key]} has no rule text" }
    assert_empty Zakat::RuleBook::SHAFII_OTHER_VIEWS.keys - book.rules.map(&:key)
  end

  test "the Hanbali rule book states the Hanbali rules and lists the school's own texts as other views" do
    book = Zakat::RuleBook.new(Zakat::Methodology.for("hanbali"))
    rules = book.rules.index_by(&:key)

    assert_match "85 g of gold", rules["nisab"].app_rule
    assert_match "One day below nisab restarts the year", rules["hawl_continuity"].app_rule
    assert_match "has its own year in the Hanbali school", rules["new_wealth_and_paying_early"].app_rule
    assert_match "only the instalments due in the next 12 months", rules["debts_you_owe"].app_rule
    assert_match "subtracted from zakatable wealth until it is paid", rules["unpaid_zakat"].app_rule
    assert_match "for every full year it was owed", rules["debts_owed_to_you"].app_rule
    assert_match "exempt", rules["jewelry"].app_rule
    assert_equal %w[hanbali_nisab hanbali_debts hanbali_unpaid_zakat hanbali_receivables hanbali_jewelry],
                 rules.values_at("nisab", "debts_you_owe", "unpaid_zakat", "debts_owed_to_you", "jewelry").map(&:source_key)
    assert rules["debts_you_owe"].other_views.any? { |v| v.view.include?("long-term loans included") }
    assert_not rules["debts_you_owe"].other_views.any? { |v| v.held_by.start_with?("Hanbali school") }
    assert rules["unpaid_zakat"].other_views.any? { |v| v.held_by.start_with?("Ibn Aqil") }
    assert rules["jewelry"].other_views.any? { |v| v.held_by.start_with?("Ibn Baz") }
    assert rules["nisab"].other_views.any? { |v| v.view.include?("595 g") }
    assert_not rules["new_wealth_and_paying_early"].other_views.any? { |v| v.held_by.include?("Hanbali") }

    assert_empty book.rules.reject(&:source_key)
    book.rules.each { |r| assert_nothing_raised { Zakat.source(r.source_key) } }
    book.treatments.each { |t| assert t[:rule].present?, "#{t[:key]} has no rule text" }
    assert_empty Zakat::RuleBook::HANBALI_OTHER_VIEWS.keys - book.rules.map(&:key)
  end

  test "the Maliki rule book states the Maliki rules and lists the school's other reports as other views" do
    book = Zakat::RuleBook.new(Zakat::Methodology.for("maliki"))
    rules = book.rules.index_by(&:key)

    assert_match "85 g of gold", rules["nisab"].app_rule
    assert_match "One day below nisab restarts the year", rules["hawl_continuity"].app_rule
    assert_match "zakat may be paid only about a month early", rules["new_wealth_and_paying_early"].app_rule
    assert_match "first set against belongings that could be sold to pay it", rules["debts_you_owe"].app_rule
    assert_match "only the instalments due in the next 12 months count", rules["debts_you_owe"].app_rule
    assert_match "in full, without being set against belongings first", rules["unpaid_zakat"].app_rule
    assert_match "owes zakat once, for one year, when it is repaid", rules["debts_owed_to_you"].app_rule
    assert_match "exempt", rules["jewelry"].app_rule
    assert_equal %w[maliki_nisab maliki_new_wealth maliki_debts maliki_unpaid_zakat maliki_receivables maliki_jewelry],
                 rules.values_at("nisab", "new_wealth_and_paying_early", "debts_you_owe", "unpaid_zakat", "debts_owed_to_you", "jewelry").map(&:source_key)
    assert rules["debts_you_owe"].other_views.any? { |v| v.held_by.start_with?("The Maliki texts") }
    assert_not rules["debts_you_owe"].other_views.any? { |v| v.held_by.start_with?("Maliki school") }
    assert rules["unpaid_zakat"].other_views.any? { |v| v.held_by.start_with?("Sanad") }
    assert rules["new_wealth_and_paying_early"].other_views.any? { |v| v.held_by.start_with?("Malik (") }
    assert rules["debts_owed_to_you"].other_views.any? { |v| v.held_by.start_with?("IIFA Resolution 1") }
    assert_not rules["debts_owed_to_you"].other_views.any? { |v| v.held_by.start_with?("Maliki school") }

    assert_empty book.rules.reject(&:source_key)
    book.rules.each { |r| assert_nothing_raised { Zakat.source(r.source_key) } }
    book.treatments.each { |t| assert t[:rule].present?, "#{t[:key]} has no rule text" }
    assert_empty Zakat::RuleBook::MALIKI_OTHER_VIEWS.keys - book.rules.map(&:key)
  end

  test "lists other schools' views next to the app's rule" do
    jewelry = @book.to_h[:rules].find { |r| r[:topic] == "Jewelry" }

    assert_match "exempt", jewelry[:app_rule]
    assert jewelry[:other_views].any? { |v| v[:held_by].include?("Hanafi") }
    assert_equal "Majority view (Maliki, Shafi'i, Hanbali) on jewelry", jewelry[:source][:title]
  end
end
