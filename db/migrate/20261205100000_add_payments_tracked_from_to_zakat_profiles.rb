class AddPaymentsTrackedFromToZakatProfiles < ActiveRecord::Migration[8.1]
  def change
    add_column :zakat_profiles, :payments_tracked_from, :date
  end
end
