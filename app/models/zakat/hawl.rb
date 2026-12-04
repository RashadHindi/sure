# Whether wealth stayed at or above the nisab for a full Hijri year before
# the Zakat day. `reached_nisab_on` is the first day of the unbroken run that
# ends on the Zakat day; nil when wealth is below the nisab on that day.
Zakat::Hawl = Data.define(:reached_nisab_on, :days_held, :complete, :history_starts_on, :rule_id) do
  def complete? = complete
end
