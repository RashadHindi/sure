class GoldPriceSyncJob < ApplicationJob
  queue_as :scheduled

  def perform
    GoldPrice.ensure_fetched(start_date: 2.years.ago.to_date, end_date: Date.current)
  end
end
