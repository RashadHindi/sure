# Shows the family's Zakat result. Until ZakatProfile and
# family.zakat_calculation exist, the page renders Zakat::Result.sample;
# `?sample=` picks which status the sample shows.
class ZakatController < ApplicationController
  SAMPLE_STATUSES = %w[due below_nisab not_configured].freeze

  def show
    @result = Zakat::Result.sample(status: sample_status, currency: Current.family.currency)
    @breadcrumbs = [ [ t("breadcrumbs.home"), root_path ], [ t("zakat.show.title"), nil ] ]
  end

  private
    def sample_status
      SAMPLE_STATUSES.include?(params[:sample]) ? params[:sample].to_sym : :due
    end
end
