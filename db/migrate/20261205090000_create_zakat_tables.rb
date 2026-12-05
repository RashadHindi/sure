class CreateZakatTables < ActiveRecord::Migration[8.1]
  def change
    create_table :zakat_profiles, id: :uuid do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }, type: :uuid, index: { unique: true }
      t.string :methodology, null: false, default: "general"
      t.string :year_basis, null: false, default: "lunar"
      t.timestamps
    end
    add_check_constraint :zakat_profiles, "year_basis IN ('lunar', 'solar')", name: "chk_zakat_profiles_year_basis"

    create_table :zakat_account_settings, id: :uuid do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }, type: :uuid
      t.references :account, null: false, foreign_key: { on_delete: :cascade }, type: :uuid
      t.string :treatment, null: false
      t.decimal :zakatable_percent, precision: 5, scale: 2
      t.boolean :debtor_can_pay, null: false, default: true
      t.decimal :annual_due_amount, precision: 19, scale: 4
      t.timestamps
    end
    add_index :zakat_account_settings, %i[user_id account_id], unique: true
    add_check_constraint :zakat_account_settings,
      "zakatable_percent IS NULL OR (zakatable_percent >= 0 AND zakatable_percent <= 100)",
      name: "chk_zakat_account_settings_percent"

    create_table :zakat_debt_receipts, id: :uuid do |t|
      t.references :user, null: false, foreign_key: { on_delete: :cascade }, type: :uuid
      t.references :account, null: false, foreign_key: { on_delete: :cascade }, type: :uuid
      t.decimal :amount, precision: 19, scale: 4, null: false
      t.string :currency, null: false
      t.date :received_on, null: false
      t.timestamps
    end

    create_table :gold_prices, id: :uuid do |t|
      t.date :date, null: false, index: { unique: true }
      t.decimal :price_per_gram_usd, precision: 19, scale: 6, null: false
      t.string :source, null: false, default: "yahoo_finance"
      t.timestamps
    end
  end
end
