module ZakatHelper
  def zakat_money(amount, currency)
    Money.new(amount || 0, currency).format
  end

  def zakat_treatment_options(account)
    Zakat::Treatment.options_for(account).map { |key| [ t("zakat.treatments.#{key}.label"), key ] }
  end

  def zakat_source_link(key)
    return if key.blank?
    source = Zakat.source(key)
    if source[:url]
      link_to source[:title], source[:url], target: "_blank", rel: "noopener", class: "underline hover:text-primary"
    else
      source[:title]
    end
  end

  def zakat_line_explanation(line, rules)
    key = line.treatment == "personal_jewelry" && rules.personal_jewelry_zakatable? ? "personal_jewelry_zakatable" : line.treatment
    t("zakat.treatments.#{key}.rule", default: t("zakat.treatments.#{line.treatment}.rule"))
  end

  def zakat_chart_payload(result)
    {
      currency: result.currency,
      series: result.series,
      resets: result.resets.map { |e| { date: e.date.iso8601 } },
      dues: result.dues.map { |d| { date: d.date.iso8601, zakat: d.zakat.to_f } },
      hawlStart: result.hawl_started_on&.iso8601,
      hawlDue: result.hawl_due_on&.iso8601
    }
  end

  def zakat_payment_pill(due)
    tone = { paid: :green, partial: :amber, unpaid: :red, not_tracked: :gray }.fetch(due.payment_status)
    render DS::Pill.new(label: t("zakat.history.status.#{due.payment_status}"), tone: tone)
  end

  def zakat_hawl_percent(result)
    return 0 unless result.hawl_started_on && result.hawl_due_on
    elapsed = (result.as_of - result.hawl_started_on).to_f
    ((elapsed / (result.hawl_due_on - result.hawl_started_on)) * 100).clamp(0, 100).round
  end
end
