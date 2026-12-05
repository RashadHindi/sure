# The model provider's own web search, offered to zakat chats so questions the
# rule book doesn't cover can be compared against published sources. The
# provider runs the search itself, so this is never called locally; providers
# that can't run it leave it out of the request (see `hosted` in to_definition).
class Assistant::Function::WebSearch < Assistant::Function
  class << self
    def name
      "web_search"
    end

    def description
      "Search the web for zakat rulings and fatwas from published sources."
    end
  end

  def to_definition
    super.merge(hosted: "web_search")
  end

  def call(_params = {})
    { error: "Web search runs at the model provider and is unavailable here.", hint: "Answer from the rule book and say the app has no rule for this." }
  end
end
