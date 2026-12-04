# Presentation for the Zakat pages: labels, tones and formatting for what
# Zakat::Result already decided. No Zakat rule is applied here.
module ZakatHelper
  BREAKDOWN_KINDS = %i[included excluded unsupported info].freeze

  KIND_TONES = {
    included: :success,
    excluded: :neutral,
    unsupported: :warning,
    info: :info
  }.freeze

  # Written out in full so Tailwind finds and builds each class. Each shows
  # an own-price field while its switch (id zakat_manual_<metal>) is on.
  OWN_PRICE_REVEAL_CLASSES = {
    gold: "hidden group-has-[#zakat_manual_gold:checked]:block",
    silver: "hidden group-has-[#zakat_manual_silver:checked]:block"
  }.freeze

  SOURCES_PATH =Rails.root.join("config/zakat/sources.yml")

  # [[kind, lines]] in page order, leaving out kinds with no lines.
  def zakat_breakdown_groups(result)
    BREAKDOWN_KINDS.filter_map do |kind|
      lines = result.lines_of(kind)
      [ kind, lines ] if lines.any?
    end
  end

  def zakat_kind_title(kind)
    t("zakat.kinds.#{kind}")
  end

  def zakat_kind_tone(kind)
    KIND_TONES.fetch(kind, :neutral)
  end

  # Debts have no category; unclassified accounts have none yet.
  def zakat_category_label(line)
    return t("zakat.categories.debt") if line.kind == :info
    return t("zakat.categories.unclassified") if line.category.nil?

    t("zakat.categories.#{line.category}")
  end

  # A Money, or a dash when the engine could not value it.
  def zakat_money(money)
    format_money(money) || t("zakat.not_available")
  end

  def zakat_rate(rate)
    number_to_percentage(rate * 100, precision: 1, strip_insignificant_zeros: true)
  end

  # A Zakat::MetalPrices::Price as "$95.12 per gram · 4 Dec 2026".
  def zakat_metal_price(price)
    t("zakat.metal_price", price: format_money(Money.new(price.per_gram, price.currency)), date: format_date(price.date))
  end

  def zakat_own_price_reveal_class(metal)
    OWN_PRICE_REVEAL_CLASSES.fetch(metal.to_sym)
  end

  def zakat_price_source_label(source)
    t("zakat.price_sources.#{source}")
  end

  # The citation for a rule from config/zakat/sources.yml, or nil when the
  # file or the rule is not there yet.
  def zakat_source(rule_id)
    zakat_sources[rule_id.to_s]
  end

  private
    def zakat_sources
      @zakat_sources ||= if SOURCES_PATH.exist?
        YAML.safe_load_file(SOURCES_PATH).to_h.transform_values { |source| source.to_h.symbolize_keys }
      else
        {}
      end
    end
end
