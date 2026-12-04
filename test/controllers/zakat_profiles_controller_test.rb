require "test_helper"

# Needs ZakatProfile (zakat_profiles table, Family has_one :zakat_profile) and
# Family#zakat_calculation(user:), which the data and engine branches provide.
class ZakatProfilesControllerTest < ActionDispatch::IntegrationTest
  setup do
    @user = users(:family_admin)
    @family = @user.family
    sign_in @user
    ensure_tailwind_build
  end

  test "shows the stored market price of gold per gram" do
    # 3,110.34768 an ounce is 100 a gram.
    ExchangeRate.create!(from_currency: "XAU", to_currency: @family.currency, date: Date.current, rate: 3_110.34768)

    get edit_zakat_profile_url

    assert_response :success
    assert_includes response.body, Money.new(100, @family.currency).format
    assert_includes response.body, I18n.t("zakat.price_sources.market")
  end

  test "says so when no market price is stored" do
    get edit_zakat_profile_url

    assert_response :success
    assert_includes response.body, I18n.t("zakat_profiles.metal_price.market_missing")
  end

  test "saves the Zakat day and interest category and returns to the Zakat page" do
    category = categories(:income)

    patch zakat_profile_url, params: { zakat_profile: { zakat_date: "2026-03-20", interest_category_id: category.id } }

    assert_redirected_to zakat_url
    profile = @family.reload.zakat_profile
    assert_equal Date.new(2026, 3, 20), profile.zakat_date
    assert_equal category.id, profile.interest_category_id
  end

  test "keeps an own gold price while the switch is on" do
    patch zakat_profile_url, params: { zakat_profile: { use_manual_gold_price: "1", gold_price_per_gram: "92.5" } }

    assert_equal BigDecimal("92.5"), @family.reload.zakat_profile.gold_price_per_gram
  end

  test "turning the switch off goes back to the market price" do
    @family.create_zakat_profile!(gold_price_per_gram: 92.5, silver_price_per_gram: 1.1)

    patch zakat_profile_url, params: { zakat_profile: { use_manual_gold_price: "0", gold_price_per_gram: "92.5", use_manual_silver_price: "0" } }

    profile = @family.reload.zakat_profile
    assert_nil profile.gold_price_per_gram
    assert_nil profile.silver_price_per_gram
  end
end
