# The inputs only the user can give: the Zakat day, an optional own price for
# gold or silver, and the category that holds bank interest.
class ZakatProfilesController < ApplicationController
  # "Use my own price" is a form switch, not a column: with the switch off the
  # price is blanked, and a blank price means the market price is used.
  MANUAL_PRICE_SWITCHES = {
    gold_price_per_gram: :use_manual_gold_price,
    silver_price_per_gram: :use_manual_silver_price
  }.freeze

  before_action :set_profile

  def edit
    prepare_form
  end

  def update
    if @profile.update(profile_params)
      redirect_to zakat_path, notice: t(".saved")
    else
      prepare_form
      render :edit, status: :unprocessable_entity
    end
  end

  private
    def set_profile
      @profile = Current.family.zakat_profile || Current.family.build_zakat_profile
    end

    def prepare_form
      result = Current.family.zakat_calculation(user: Current.user)
      market = Zakat::MetalPrices.new(Current.family.currency)

      @reached_nisab_on = result.hawl&.reached_nisab_on
      @suggested_zakat_date = result.suggested_zakat_date if @profile.zakat_date.blank?
      @market_gold_price = market.price_on("gold", result.zakat_date)
      @market_silver_price = market.price_on("silver", result.zakat_date)
      @interest_categories = Current.family.categories.alphabetically
      @breadcrumbs = [
        [ t("breadcrumbs.home"), root_path ],
        [ t("zakat.show.title"), zakat_path ],
        [ t("zakat_profiles.edit.title"), nil ]
      ]
    end

    def profile_params
      permitted = params.require(:zakat_profile).permit(
        :zakat_date, :gold_price_per_gram, :silver_price_per_gram,
        :metal_price_currency, :metal_price_date, :interest_category_id
      )

      MANUAL_PRICE_SWITCHES.each do |price, switch|
        permitted[price] = nil unless params.dig(:zakat_profile, switch) == "1"
      end

      permitted
    end
end
