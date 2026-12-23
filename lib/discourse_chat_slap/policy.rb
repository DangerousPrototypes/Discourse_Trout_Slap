# frozen_string_literal: true

module DiscourseChatSlap
  class Policy
    GLOBAL_TARGETS = %w[all here].freeze

    Evaluation =
      Struct.new(:status, :command, :target, :actor_username, :error, keyword_init: true) do
      def action?
        status == :action
      end
    end

    def self.evaluate(message)
      new(message).evaluate
    end

    def initialize(message)
      @message = message
      @command = Command.parse(message.message)
    end

    def evaluate
      return evaluation(:literal) if !@command.recognized?
      return evaluation(:literal) if !SiteSetting.chat_slap_formatting_enabled
      return evaluation(:invalid, error: @command.error) if @command.error
      return evaluation(:invalid, error: :permission_denied) if !command_allowed?
      return evaluation(:invalid, error: :channel_not_allowed) if !channel_allowed?
      if global_target?
        if !SiteSetting.chat_slap_allow_global_target
          return evaluation(:invalid, error: :global_target_not_allowed)
        end

        target = actor
        return evaluation(:invalid, error: :target_not_eligible) if !target_eligible?(target)
        return evaluation(:invalid, error: :result_too_long) if result_too_long?(target)

        actor_name = "@#{@command.target_username.downcase}"
        return evaluation(:action, target:, actor_username: actor_name)
      end

      target = User.find_by_username(@command.target_username)
      return evaluation(:invalid, error: :target_not_found) if !target
      return evaluation(:invalid, error: :target_not_eligible) if !target_eligible?(target)
      return evaluation(:invalid, error: :target_not_allowed) if !target_allowed?(target)
      return evaluation(:invalid, error: :self_slap_not_allowed) if self_slap_denied?(target)
      return evaluation(:invalid, error: :result_too_long) if result_too_long?(target)

      evaluation(:action, target:)
    end

    private

    def evaluation(status, target: nil, actor_username: nil, error: nil)
      Evaluation.new(status:, command: @command, target:, actor_username:, error:)
    end

    def actor
      @actor ||= User.find_by(id: @message.last_editor_id) || @message.user
    end

    def command_allowed?
      actor && actor.in_any_groups?(SiteSetting.chat_slap_allowed_groups_map)
    end

    def channel_allowed?
      channel_ids = Configuration.allowed_channels
      category_ids = Configuration.allowed_categories
      return true if channel_ids.empty? && category_ids.empty?
      return true if channel_ids.include?(@message.chat_channel_id)

      channel = @message.chat_channel
      channel&.category_channel? && category_ids.include?(channel.chatable_id)
    end

    def target_eligible?(target)
      return false if target.id <= 0 || !target.active? || target.suspended? || target.staged?
      return false if target.anonymous? || !target.user_option&.chat_enabled

      true
    end

    def target_allowed?(target)
      target.in_any_groups?(SiteSetting.chat_slap_target_groups_map)
    end

    def self_slap_denied?(target)
      actor == target && !SiteSetting.chat_slap_allow_self
    end

    def global_target?
      GLOBAL_TARGETS.include?(@command.target_username.downcase)
    end

    def result_too_long?(target)
      rendered =
        Configuration.template % {
          target: "@#{target.username}",
          object: Configuration.object,
        }
      rendered.length > Configuration.max_action_length
    end
  end
end
