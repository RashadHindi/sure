module ChatsHelper
  def chat_frame
    :sidebar_chat
  end

  def chat_view_path(chat)
    return new_chat_path if params[:chat_view] == "new"
    return chats_path if chat.nil? || params[:chat_view] == "all"

    chat.persisted? ? chat_path(chat) : new_chat_path
  end

  # On the Zakat page the assistant reopens the user's last zakat chat, or starts a new one.
  def zakat_chat_view_path(chat)
    chat&.zakat? && chat.persisted? ? chat_path(chat) : new_chat_path(kind: "zakat")
  end
end
