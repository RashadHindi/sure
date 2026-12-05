class ZakatController < ApplicationController
  TABS = %w[overview accounts calculation history rules].freeze

  def show
    @active_tab = params[:tab].presence_in(TABS) || TABS.first
    @profile = Current.user.zakat_profile || Current.user.build_zakat_profile
    @result = Current.user.zakat_calculation
    @settings = Current.user.zakat_account_settings.index_by(&:account_id)
    @breadcrumbs = [ [ t("breadcrumbs.home"), root_path ], [ t("zakat.show.title"), nil ] ]
  end

  def profile
    profile = Current.user.zakat_profile || Current.user.build_zakat_profile
    if profile.update(profile_params)
      redirect_to return_path, notice: t("zakat.profile.saved")
    else
      redirect_to return_path, alert: profile.errors.full_messages.to_sentence
    end
  end

  def update_account
    account = Current.user.finance_accounts.find(params[:account_id])
    setting = Current.user.zakat_account_settings.find_or_initialize_by(account: account)

    if setting.update(account_setting_params)
      redirect_to return_path, notice: t("zakat.accounts.saved", name: account.name)
    else
      redirect_to return_path, alert: setting.errors.full_messages.to_sentence
    end
  end

  def create_receipt
    account = Current.user.finance_accounts.find(params[:account_id])
    receipt = Current.user.zakat_debt_receipts.new(receipt_params.merge(account: account, currency: account.currency))

    if receipt.save
      rules = (Current.user.zakat_profile || ZakatProfile.new).methodology_rules
      redirect_to return_path, notice: t("zakat.receipts.saved.#{rules.debt_receipt_zakat}")
    else
      redirect_to return_path, alert: receipt.errors.full_messages.to_sentence
    end
  end

  def destroy_receipt
    Current.user.zakat_debt_receipts.find(params[:id]).destroy!
    redirect_to return_path, notice: t("zakat.receipts.removed")
  end

  private
    # Saving returns to the tab the form was on: forms send it explicitly,
    # and the header's year selector relies on the tab kept in the URL.
    def return_path
      tab = params[:tab].presence || Rack::Utils.parse_query(URI(request.referer.to_s).query.to_s)["tab"]
      zakat_path(tab: tab.presence_in(TABS))
    rescue URI::InvalidURIError
      zakat_path
    end

    def profile_params
      params.require(:zakat_profile).permit(:methodology, :year_basis, :payments_tracked_from)
    end

    def account_setting_params
      params.require(:zakat_account_setting).permit(:treatment, :zakatable_percent, :debtor_can_pay, :annual_due_amount)
    end

    def receipt_params
      params.require(:zakat_debt_receipt).permit(:amount, :received_on)
    end
end
