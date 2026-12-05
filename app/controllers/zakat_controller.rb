class ZakatController < ApplicationController
  def show
    @profile = Current.user.zakat_profile || Current.user.build_zakat_profile
    @result = Current.user.zakat_calculation
    @settings = Current.user.zakat_account_settings.index_by(&:account_id)
    @breadcrumbs = [ [ t("breadcrumbs.home"), root_path ], [ t("zakat.show.title"), nil ] ]
  end

  def profile
    profile = Current.user.zakat_profile || Current.user.build_zakat_profile
    if profile.update(profile_params)
      redirect_to zakat_path(anchor: params[:return_to].presence_in(%w[zakat-history])), notice: t("zakat.profile.saved")
    else
      redirect_to zakat_path, alert: profile.errors.full_messages.to_sentence
    end
  end

  def update_account
    account = Current.user.finance_accounts.find(params[:account_id])
    setting = Current.user.zakat_account_settings.find_or_initialize_by(account: account)

    if setting.update(account_setting_params)
      redirect_to zakat_path(anchor: "zakat-accounts"), notice: t("zakat.accounts.saved", name: account.name)
    else
      redirect_to zakat_path(anchor: "zakat-accounts"), alert: setting.errors.full_messages.to_sentence
    end
  end

  def create_receipt
    account = Current.user.finance_accounts.find(params[:account_id])
    receipt = Current.user.zakat_debt_receipts.new(receipt_params.merge(account: account, currency: account.currency))

    if receipt.save
      redirect_to zakat_path(anchor: "zakat-accounts"), notice: t("zakat.receipts.saved")
    else
      redirect_to zakat_path(anchor: "zakat-accounts"), alert: receipt.errors.full_messages.to_sentence
    end
  end

  def destroy_receipt
    Current.user.zakat_debt_receipts.find(params[:id]).destroy!
    redirect_to zakat_path(anchor: "zakat-accounts"), notice: t("zakat.receipts.removed")
  end

  private
    def profile_params
      params.require(:zakat_profile).permit(:year_basis, :payments_tracked_from)
    end

    def account_setting_params
      params.require(:zakat_account_setting).permit(:treatment, :zakatable_percent, :debtor_can_pay, :annual_due_amount)
    end

    def receipt_params
      params.require(:zakat_debt_receipt).permit(:amount, :received_on)
    end
end
