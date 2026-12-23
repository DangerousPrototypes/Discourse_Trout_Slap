# frozen_string_literal: true

module DiscourseChatSlap
  class Renderer
    TARGET_TOKEN = "\uE000DISCOURSE_CHAT_SLAP_TARGET\uE001"
    OBJECT_TOKEN = "\uE002DISCOURSE_CHAT_SLAP_OBJECT\uE003"
    MARKDOWN_PUNCTUATION = /[!"#$%&'()*+,\-.\/:;<=>?@\[\]\\^_`{|}~]/

    def self.cook(evaluation, opts)
      new(evaluation, opts).cook
    end

    def initialize(evaluation, opts)
      @evaluation = evaluation
      @opts = opts
    end

    def cook
      fragment = Loofah.html5_fragment(Chat::Message.cook(markdown_source, @opts))
      fragment.traverse do |node|
        node.content = node.content.gsub(OBJECT_TOKEN, Configuration.object) if node.text?
      end
      wrap_action(fragment)
      fragment.to_html
    end

    private

    def markdown_source
      formatted =
        Configuration.template % {
          target: TARGET_TOKEN,
          object: OBJECT_TOKEN,
        }
      escaped = formatted.gsub(MARKDOWN_PUNCTUATION) { |character| "\\#{character}" }
      escaped = escaped.gsub(TARGET_TOKEN, "@#{@evaluation.target.username}")
      "#{escape_markdown(@opts[:author_username].to_s)} #{escaped}"
    end

    def escape_markdown(value)
      value.gsub(MARKDOWN_PUNCTUATION) { |character| "\\#{character}" }
    end

    def wrap_action(fragment)
      elements = fragment.children.select(&:element?)
      return if elements.length != 1 || elements.first.name != "p"

      paragraph = elements.first
      emphasis = Nokogiri::XML::Node.new("em", fragment.document)
      paragraph.children.to_a.each { |child| emphasis.add_child(child) }
      paragraph.add_child(emphasis)
    end
  end
end
