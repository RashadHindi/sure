require "test_helper"

class ZakatControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in users(:family_admin)
    ensure_tailwind_build
  end

  test "shows the amount due, the breakdown and the interest to purify" do
    get zakat_url

    assert_response :success
    assert_select "h1", text: I18n.t("zakat.show.title")
    assert_select "p", text: I18n.t("zakat.status.due.label")
    assert_select "h2", text: I18n.t("zakat.kinds.included")
    assert_select "h2", text: I18n.t("zakat.kinds.excluded")
    assert_select "h2", text: I18n.t("zakat.kinds.unsupported")
    assert_select "h2", text: I18n.t("zakat.kinds.info")
    assert_select "summary", text: I18n.t("zakat.line.why")
    assert_includes response.body, I18n.t("zakat.purify.body")
  end

  test "shows every warning the result carries" do
    get zakat_url

    assert_includes response.body, I18n.t("zakat.warnings.unclassified_account", name: "Collectables")
  end

  test "explains a result below the nisab" do
    get zakat_url(sample: "below_nisab")

    assert_response :success
    assert_select "p", text: I18n.t("zakat.status.below_nisab.headline")
  end

  test "asks for a gold price when the nisab is unknown" do
    get zakat_url(sample: "not_configured")

    assert_response :success
    assert_select "p", text: I18n.t("zakat.status.not_configured.headline")
  end

  test "links to the settings page" do
    get zakat_url(sample: "not_configured")

    assert_select "a[href=?]", edit_zakat_profile_path, count: 2
  end

  test "an unknown sample status falls back to due" do
    get zakat_url(sample: "destroy")

    assert_response :success
    assert_select "p", text: I18n.t("zakat.status.due.label")
  end
end
