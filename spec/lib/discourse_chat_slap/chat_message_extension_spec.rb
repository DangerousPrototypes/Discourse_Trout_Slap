# frozen_string_literal: true

# Copyright (c) 2026 Bus Pirate

describe DiscourseChatSlap do
  fab!(:author) { Fabricate(:user, username: "alice") }
  fab!(:target) { Fabricate(:user, username: "bob") }
  fab!(:channel) { Fabricate(:category_channel) }

  before do
    SiteSetting.chat_slap_enabled = true
    SiteSetting.chat_slap_formatting_enabled = true
    SiteSetting.chat_slap_template = "slaps %{target} around a bit with %{object}"
    SiteSetting.chat_slap_object = "a large trout"
    SiteSetting.chat_slap_aliases = "/slap|/trout"
    SiteSetting.chat_slap_allowed_groups = Group::AUTO_GROUPS[:logged_in_users].to_s
    SiteSetting.chat_slap_target_groups = Group::AUTO_GROUPS[:logged_in_users].to_s
    SiteSetting.chat_slap_allowed_channels = ""
    SiteSetting.chat_slap_allowed_categories = ""
    SiteSetting.chat_slap_allow_self = false
    SiteSetting.chat_slap_allow_global_target = false
    SiteSetting.chat_slap_rate_limit = 0
    SiteSetting.chat_slap_max_action_length = 500

    channel.add(author)
    channel.add(target)
  end

  describe "rendering commands" do
    it "renders an IRC-style action without relying on Chat CSS classes" do
      message = create_message("/slap bob")

      expect(Loofah.fragment(message.cooked).text).to eq(
        "alice slaps @bob around a bit with a large trout",
      )
      expect(serialized_is_action(message)).to eq(true)
    end

    it "accepts an explicitly mentioned username and configured aliases" do
      message = create_message("/trout @bob")

      expect(Loofah.fragment(message.cooked).text).to include("alice slaps @bob")
    end

    it "uses the full configured action template" do
      SiteSetting.chat_slap_template = "bonks %{target} with %{object}"

      expect(Loofah.fragment(create_message("/slap bob").cooked).text).to eq(
        "alice bonks @bob with a large trout",
      )
    end

    it "supports configured slap objects" do
      SiteSetting.chat_slap_object = "a rubber chicken"

      expect(create_message("/slap bob").cooked).to include("a rubber chicken")
    end

    it "falls back to the default object when the setting is blank" do
      SiteSetting.chat_slap_object = ""

      expect(Loofah.fragment(create_message("/slap bob").cooked).text).to include(
        "a large trout",
      )
    end

    it "supports multiple spaces and tabs" do
      expect(Loofah.fragment(create_message("/slap \t  bob").cooked).text).to include(
        "@bob",
      )
    end

    it "supports leading and trailing horizontal whitespace" do
      expect(Loofah.fragment(create_message(" \t/slap bob \t").cooked).text).to include(
        "@bob",
      )
    end

    it "does not interpret command-like text inside an ordinary message" do
      expect(create_message("hello /slap bob").cooked).to match_html("<p>hello /slap bob</p>")
      expect(create_message("/slapping bob").cooked).to match_html("<p>/slapping bob</p>")
    end

    it "does not interpret a command after a newline" do
      message = create_message("hello\n/slap bob")

      expect(Loofah.fragment(message.cooked).text).to include("hello\n/slap bob")
      expect(serialized_is_action(message)).to eq(false)
    end

    it "renders configured Markdown and HTML as text" do
      SiteSetting.chat_slap_template = "sends %{target} **carefully** %{object}"
      SiteSetting.chat_slap_object = "<script>alert(1)</script> @all"

      fragment = Loofah.fragment(create_message("/slap bob").cooked)

      expect(fragment.text).to include("**carefully** alert(1) @all")
      expect(fragment.to_html).not_to include("<script")
      expect(fragment.css("strong, script")).to be_empty
      expect(fragment.css(".mention").map(&:text)).to eq(["@bob"])
    end
  end

  describe "validation and target policy" do
    it "rejects missing and blank targets with a clear message" do
      errors = validation_errors("/slap")
      expect(errors).to include(I18n.t("discourse_chat_slap.errors.missing_target"))

      errors = validation_errors("/slap @")
      expect(errors).to include(I18n.t("discourse_chat_slap.errors.missing_target"))
    end

    it "rejects extra arguments" do
      expect(validation_errors("/slap bob extra")).to include(
        I18n.t("discourse_chat_slap.errors.invalid_syntax"),
      )
    end

    it "rejects commands containing line breaks" do
      expect(validation_errors("/slap\nbob")).to include(
        I18n.t("discourse_chat_slap.errors.invalid_syntax"),
      )
    end

    it "rejects unknown users" do
      expect(validation_errors("/slap no_such_user")).to include(
        I18n.t("discourse_chat_slap.errors.target_not_found"),
      )
    end

    it "uses Discourse username lookup for Unicode usernames" do
      SiteSetting.unicode_usernames = true
      unicode_target = Fabricate(:user, username: "jérôme")
      channel.add(unicode_target)

      expect(Loofah.fragment(create_message("/slap @jérôme").cooked).text).to include(
        "@jérôme",
      )
    end

    it "rejects global boomerang targets by default" do
      error = I18n.t("discourse_chat_slap.errors.global_target_not_allowed")

      expect(validation_errors("/slap all")).to include(error)
      expect(validation_errors("/slap @all")).to include(error)
      expect(validation_errors("/slap here")).to include(error)
      expect(validation_errors("/slap @here")).to include(error)
    end

    it "boomerangs global targets back to the author" do
      SiteSetting.chat_slap_allow_global_target = true

      %w[all @all here @here].each do |target_name|
        message = create_message("/slap #{target_name}")
        fragment = Loofah.fragment(message.cooked)
        expected_actor = "@#{target_name.delete_prefix("@")}"

        expect(fragment.text).to include("#{expected_actor} slaps @alice")
        expect(fragment.css(".mention").map(&:text)).to eq([expected_actor, "@alice"])
      end
    end

    it "rejects suspended targets" do
      target.update!(suspended_till: 1.day.from_now)

      expect(validation_errors("/slap bob")).to include(
        I18n.t("discourse_chat_slap.errors.target_not_eligible"),
      )
    end

    it "rejects staged targets" do
      target.update_column(:staged, true)

      expect(validation_errors("/slap bob")).to include(
        I18n.t("discourse_chat_slap.errors.target_not_eligible"),
      )
    end

    it "rejects anonymous targets" do
      target.stubs(:anonymous?).returns(true)
      User.stubs(:find_by_username).with("bob").returns(target)

      expect(validation_errors("/slap bob")).to include(
        I18n.t("discourse_chat_slap.errors.target_not_eligible"),
      )
    end

    it "leaves channel visibility handling to Chat's mention notifier" do
      target.guardian.stubs(:can_join_chat_channel?).returns(false)

      expect(create_message("/slap bob")).to be_persisted
    end

    it "honors the self-slap policy" do
      expect(validation_errors("/slap alice")).to include(
        I18n.t("discourse_chat_slap.errors.self_slap_not_allowed"),
      )

      SiteSetting.chat_slap_allow_self = true
      expect(create_message("/slap alice")).to be_persisted
    end

    it "honors command group permission" do
      SiteSetting.chat_slap_allowed_groups = Group::AUTO_GROUPS[:admins].to_s

      expect(validation_errors("/slap bob")).to include(
        I18n.t("discourse_chat_slap.errors.permission_denied"),
      )
    end

    it "honors target group permission" do
      SiteSetting.chat_slap_target_groups = Group::AUTO_GROUPS[:admins].to_s

      expect(validation_errors("/slap bob")).to include(
        I18n.t("discourse_chat_slap.errors.target_not_allowed"),
      )
    end

    it "honors channel and category allow-lists" do
      SiteSetting.chat_slap_allowed_channels = (channel.id + 10_000).to_s
      expect(validation_errors("/slap bob")).to include(
        I18n.t("discourse_chat_slap.errors.channel_not_allowed"),
      )

      SiteSetting.chat_slap_allowed_categories = channel.chatable_id.to_s
      expect(create_message("/slap bob")).to be_persisted
    end

    it "limits the combined generated action length" do
      SiteSetting.chat_slap_max_action_length = 50
      SiteSetting.chat_slap_object = "x" * 100

      expect(validation_errors("/slap bob")).to include(
        I18n.t("discourse_chat_slap.errors.result_too_long"),
      )
    end

    it "enforces the per-user rate limit" do
      SiteSetting.chat_slap_rate_limit = 5
      limiter = mock
      RateLimiter.expects(:new).returns(limiter)
      limiter.expects(:performed!).with(raise_error: false).returns(false)

      message =
        Chat::Message.new(
          chat_channel: channel,
          message: "/slap bob",
          user: author,
          last_editor: author,
        )

      expect(message.save).to eq(false)
      expect(message.errors[:message]).to include(
        I18n.t("discourse_chat_slap.errors.rate_limited"),
      )
    end
  end

  describe "enablement and compatibility" do
    it "retains the literal command when formatting is disabled" do
      SiteSetting.chat_slap_formatting_enabled = false
      message = create_message("/slap bob")

      expect(message.cooked).to match_html("<p>/slap bob</p>")
      expect(serialized_is_action(message)).to eq(false)
    end

    it "does not register slap behavior while the plugin is disabled" do
      SiteSetting.chat_slap_enabled = false
      message = create_message("/slap no_such_user")

      expect(message.cooked).to match_html("<p>/slap no_such_user</p>")
      expect(serialized_is_action(message)).to eq(false)
    end

    it "preserves native /me actions" do
      SiteSetting.chat_slap_enabled = false
      message = create_message("/me waves")

      expect(serialized_is_action(message)).to eq(true)
      expect(Loofah.fragment(message.cooked).text).to eq("alice waves")
    end

    it "installs callbacks only once" do
      plugin = Discourse.plugins_by_name.fetch("discourse-chat-slap")

      expect(DiscourseChatSlap::Installer.install(plugin)).to eq(false)
    end

    it "validates template placeholders and aliases at configuration time" do
      template_validator = DiscourseChatSlap::TemplateSettingValidator.new
      alias_validator = DiscourseChatSlap::AliasListSettingValidator.new

      expect(template_validator).to be_valid_value("bonks %{target} with %{object}")
      expect(template_validator).not_to be_valid_value("bonks everyone")
      expect(template_validator).not_to be_valid_value("bonks %{unknown}")
      expect(alias_validator).to be_valid_value("/slap|/trout")
      expect(alias_validator).not_to be_valid_value("/slap|/slap")
      expect(alias_validator).not_to be_valid_value("slap")

      object_validator = DiscourseChatSlap::ObjectSettingValidator.new
      expect(object_validator).to be_valid_value("**literal**")
      expect(object_validator).not_to be_valid_value("two\nlines")
    end
  end

  describe "message lifecycle integration" do
    it "reformats an edited message" do
      message = create_message("hello")

      message.update!(message: "/slap bob")

      expect(Loofah.fragment(message.cooked).text).to include("alice slaps @bob")
      expect(serialized_is_action(message)).to eq(true)
    end

    it "works through server-side chat message creation" do
      result =
        Chat::CreateMessage.call(
          guardian: author.guardian,
          params: {
            chat_channel_id: channel.id,
            message: "/slap bob",
            upload_ids: [],
          },
          options: {
            enforce_membership: false,
          },
        )

      expect(result).to run_successfully
      expect(Loofah.fragment(result[:message_instance].cooked).text).to include(
        "alice slaps @bob",
      )
    end

    it "reformats during background message processing" do
      message = create_message("/slap bob")
      message.update_column(:cooked, "<p>/slap bob</p>")

      Jobs::Chat::ProcessMessage.new.execute(
        chat_message_id: message.id,
        skip_notifications: true,
      )

      expect(Loofah.fragment(message.reload.cooked).text).to include("alice slaps @bob")
    end

    it "creates mention notifications from the rendered action" do
      message = create_message("/slap bob")

      expect_enqueued_with(job: Jobs::Chat::NotifyMentioned) do
        Jobs::Chat::ProcessMessage.new.execute(chat_message_id: message.id)
      end

      expect(message.reload.user_mentions.where(user: target)).to exist
    end
  end

  def create_message(raw, user: author)
    Fabricate(:chat_message, chat_channel: channel, message: raw, user:)
  end

  def validation_errors(raw)
    candidate =
      Chat::Message.new(
        chat_channel: channel,
        message: raw,
        user: author,
        last_editor: author,
      )
    candidate.valid?
    candidate.errors[:message]
  end

  def serialized_is_action(message)
    Chat::MessageSerializer
      .new(message, scope: Guardian.new(author), root: false)
      .as_json[:is_action]
  end
end
