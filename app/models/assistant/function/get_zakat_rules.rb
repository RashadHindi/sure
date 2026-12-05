class Assistant::Function::GetZakatRules < Assistant::Function
  class << self
    def name
      "get_zakat_rules"
    end

    def description
      <<~INSTRUCTIONS
        Use this for any question about zakat rules: nisab, rate, the zakat year (hawl), what is
        counted or exempt, debts, jewelry, shares, retirement, rental property or crypto.

        It returns the rule book this app applies for the user's chosen method (each rule with
        its source), how every account type is treated, other recognised scholarly views on the
        same questions with their sources, and the app's limits.

        Answer from the app's rules first and name the source. When the user asks what others
        say, or a rule lists other views, compare them side by side and say which one the app
        uses. Do not issue fatwas; for personal cases suggest asking a qualified scholar.
      INSTRUCTIONS
    end
  end

  def call(_params = {})
    profile = user.zakat_profile || user.build_zakat_profile
    Zakat::RuleBook.new(profile.methodology_rules).to_h
  end
end
