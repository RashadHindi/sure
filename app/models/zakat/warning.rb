Zakat::Warning = Data.define(:code, :message, :account_id) do
  def initialize(code:, message:, account_id: nil)
    super
  end
end
