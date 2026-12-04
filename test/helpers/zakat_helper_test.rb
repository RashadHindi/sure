require "test_helper"

class ZakatHelperTest < ActionView::TestCase
  include ApplicationHelper

  test "breakdown groups follow page order and skip empty kinds" do
    result = Zakat::Result.sample
    result = result.with(lines: result.lines_of(:excluded) + result.lines_of(:included))

    assert_equal %i[included excluded], zakat_breakdown_groups(result).map(&:first)
  end

  # Read from the files, not I18n.t: fallbacks would answer a missing Arabic
  # label with the English one and hide the gap.
  test "every engine category has a label in English and Arabic" do
    %w[en ar].each do |locale|
      labels = view_locale(locale).dig("zakat", "categories")

      Zakat::Rules.categories.each do |category|
        assert labels.key?(category), "#{locale} label missing for #{category}"
      end
    end
  end

  test "debts and unclassified accounts get their own labels" do
    debt = Zakat::Result.sample.lines_of(:info).first
    unclassified = debt.with(kind: :unsupported, category: nil, rule_id: Zakat::Rules::UNCLASSIFIED)

    assert_equal I18n.t("zakat.categories.debt"), zakat_category_label(debt)
    assert_equal I18n.t("zakat.categories.unclassified"), zakat_category_label(unclassified)
  end

  test "a missing value shows a dash" do
    assert_equal I18n.t("zakat.not_available"), zakat_money(nil)
  end

  test "the rate shows as a percentage" do
    assert_equal "2.5%", zakat_rate(Zakat::RATE)
  end

  test "Arabic view keys match English, placeholders included" do
    en = leaves(view_locale("en"))
    ar = leaves(view_locale("ar"))

    assert_equal en.keys.sort, ar.keys.sort
    en.each do |key, value|
      assert_equal value.scan(/%\{\w+\}/).sort, ar.fetch(key).scan(/%\{\w+\}/).sort, "placeholders differ for #{key}"
    end
  end

  private
    def view_locale(locale)
      YAML.load_file(Rails.root.join("config/locales/views/zakat/#{locale}.yml")).fetch(locale)
    end

    def leaves(hash, prefix = nil)
      hash.each_with_object({}) do |(key, value), out|
        path = [ prefix, key ].compact.join(".")
        value.is_a?(Hash) ? out.merge!(leaves(value, path)) : out[path] = value.to_s
      end
    end
end
