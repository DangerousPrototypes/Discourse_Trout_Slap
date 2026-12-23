# frozen_string_literal: true

module DiscourseChatSlap
  class Renderer
    TEMPLATE_PARTS = /(%\{(?:target|object)\})/

    def self.cook(evaluation, opts)
      new(evaluation, opts).cook
    end

    def initialize(evaluation, opts)
      @evaluation = evaluation
      @opts = opts
    end

    def cook
      fragment = Loofah.html5_fragment("<p></p>")
      @document = fragment.document
      paragraph = fragment.at_css("p")
      emphasis = Nokogiri::XML::Node.new("em", @document)
      emphasis.add_child(text_node("#{@opts[:author_username]} "))
      append_template(emphasis)
      paragraph.add_child(emphasis)
      fragment.to_html
    end

    private

    def append_template(parent)
      Configuration.template.split(TEMPLATE_PARTS).each do |part|
        case part
        when "%{target}"
          mention_nodes.each { |node| parent.add_child(node) }
        when "%{object}"
          parent.add_child(text_node(Configuration.object))
        else
          parent.add_child(text_node(part))
        end
      end
    end

    def mention_nodes
      cooked = Chat::Message.cook("@#{@evaluation.target.username}", @opts)
      fragment = Loofah.html5_fragment(cooked)
      paragraph = fragment.at_css("p")
      nodes = paragraph ? paragraph.children : fragment.children
      nodes.map { |child| child.dup(1) }
    end

    def text_node(value)
      Nokogiri::XML::Text.new(value.to_s, @document)
    end
  end
end
