# frozen_string_literal: true

# Copyright (c) 2026 Bus Pirate

describe Chat::Message do
  before do
    SiteSetting.chat_slap_enabled = true
    SiteSetting.chat_slap_object = "a large trout"
  end

  describe ".cook with /slap" do
    it "renders an IRC-style action" do
      cooked = described_class.cook("/slap bob", author_username: "alice")
      action = Loofah.fragment(cooked).at_css("em.chat-message-action")

      expect(action).to be_present
      expect(action.text).to eq("alice slaps @bob around a bit with a large trout")
    end

    it "accepts an explicitly mentioned username" do
      cooked = described_class.cook("/slap @bob", author_username: "alice")

      expect(Loofah.fragment(cooked).text).to include("alice slaps @bob")
    end

    it "supports configured slap objects" do
      SiteSetting.chat_slap_object = "a rubber chicken"

      cooked = described_class.cook("/slap bob", author_username: "alice")

      expect(cooked).to include("a rubber chicken")
    end

    it "does not transform ordinary chat messages" do
      expect(described_class.cook("hello /slap bob", author_username: "alice")).to match_html(
        "<p>hello /slap bob</p>",
      )
    end

    it "does not transform slash-command-like usernames" do
      expect(described_class.cook("/slapping bob", author_username: "alice")).to match_html(
        "<p>/slapping bob</p>",
      )
    end
  end

  describe "#action?" do
    it "identifies a valid slap command as an action" do
      expect(described_class.new(message: "/slap @bob")).to be_action
    end

    it "does not identify the command as an action while disabled" do
      SiteSetting.chat_slap_enabled = false

      expect(described_class.new(message: "/slap @bob")).not_to be_action
      cooked = described_class.cook("/slap @bob", author_username: "alice")
      expect(Loofah.fragment(cooked).text).to eq("/slap @bob")
    end
  end
end
