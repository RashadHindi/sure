require "test_helper"

class Zakat::MetalPricesTest < ActiveSupport::TestCase
  setup do
    @prices = Zakat::MetalPrices.new("USD")
  end

  test "converts the stored price of a troy ounce into a price per gram" do
    ExchangeRate.create!(from_currency: "XAU", to_currency: "USD", date: 3.days.ago.to_date, rate: 3_110.34768)

    price = @prices.price_on("gold", Date.current)

    assert_in_delta 100, price.per_gram, 0.0001
    assert_equal 3.days.ago.to_date, price.date
    assert_not price.manual?
  end

  test "silver is read from its own pair" do
    ExchangeRate.create!(from_currency: "XAG", to_currency: "USD", date: Date.current, rate: 31.1034768)

    assert_in_delta 1, @prices.price_on("silver", Date.current).per_gram, 0.0001
  end

  test "no stored price means no price" do
    assert_nil @prices.price_on("gold", Date.current)
  end

  test "each day takes the latest price on or before it" do
    ExchangeRate.create!(from_currency: "XAU", to_currency: "USD", date: Date.new(2026, 1, 1), rate: 3_110.34768)
    ExchangeRate.create!(from_currency: "XAU", to_currency: "USD", date: Date.new(2026, 1, 4), rate: 6_220.69536)

    daily = @prices.daily("gold", start_date: Date.new(2026, 1, 2), end_date: Date.new(2026, 1, 5))

    assert_in_delta 100, daily[Date.new(2026, 1, 3)], 0.0001
    assert_in_delta 200, daily[Date.new(2026, 1, 4)], 0.0001
    assert_equal 4, daily.size
  end

  test "import asks the configured exchange-rate provider for the gold pair" do
    ExchangeRate.expects(:import_provider_rates)
      .with(from: "XAU", to: "USD", start_date: Date.new(2026, 1, 1), end_date: Date.new(2026, 2, 1))
      .returns(31)

    assert_equal 31, @prices.import("gold", start_date: Date.new(2026, 1, 1), end_date: Date.new(2026, 2, 1))
  end
end
