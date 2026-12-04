# The Zakat category of an account: the user's own setting when there is one,
# else a default from the account's type and subtype. Returns nil for a
# liability (debts are not deducted in this version) and for an OtherAsset
# nobody has classified, since its purpose cannot be guessed.
class Zakat::AccountClassifier
  PROPERTY_DEFAULTS = {
    "investment_property" => "rental_property",
    "commercial" => "rental_property",
    "plot" => "land_savings",
    "agri_land" => "land_savings"
  }.freeze

  def initialize(account, setting = nil)
    @account = account
    @setting = setting
  end

  def category
    return if account.classification == "liability"
    return setting.category if setting.present?

    default_category
  end

  def user_set?
    setting.present?
  end

  private
    attr_reader :account, :setting

    def default_category
      case account.accountable_type
      when "Depository" then "cash"
      when "Property" then PROPERTY_DEFAULTS.fetch(account.subtype.to_s, "home")
      when "Vehicle" then "personal_use"
      when "Investment", "Crypto" then "unsupported"
      end
    end
end
