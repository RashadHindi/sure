class AddKindToChats < ActiveRecord::Migration[8.1]
  def change
    add_column :chats, :kind, :string, null: false, default: "general"
    add_check_constraint :chats, "kind IN ('general', 'zakat')", name: "chk_chats_kind"
  end
end
