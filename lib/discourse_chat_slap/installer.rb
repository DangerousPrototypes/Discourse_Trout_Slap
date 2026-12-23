# frozen_string_literal: true

module DiscourseChatSlap
  module Installer
    CALLBACK_STATE = :@discourse_chat_slap_callbacks_installed
    EVALUATION_STATE = :@discourse_chat_slap_evaluation

    module_function

    def install(plugin)
      compatible!
      return false if Chat::Message.instance_variable_get(CALLBACK_STATE)

      Chat::Message.instance_variable_set(CALLBACK_STATE, true)

      plugin.add_model_callback(Chat::Message, :before_validation) do
        evaluation = nil
        if new_record? || will_save_change_to_message?
          evaluation = Policy.evaluate(self)
          if evaluation.error
            errors.add(
              :message,
              DiscourseChatSlap::Installer.error_for(evaluation.error),
            )
          end
        end
        instance_variable_set(DiscourseChatSlap::Installer::EVALUATION_STATE, evaluation)
      end

      plugin.add_model_callback(Chat::Message, :before_save) do
        evaluation =
          instance_variable_get(DiscourseChatSlap::Installer::EVALUATION_STATE)
        next if !evaluation&.action?

        if !DiscourseChatSlap.consume_rate_limit(evaluation, self)
          errors.add(:message, I18n.t("discourse_chat_slap.errors.rate_limited"))
          throw(:abort)
        end

        self.cooked =
          Renderer.cook(
            evaluation,
            DiscourseChatSlap.message_cooking_options(self),
          )
      end

      plugin.on(:chat_message_processed) do |document, message|
        evaluation = Policy.evaluate(message)
        next if !evaluation.action?

        fragment =
          Loofah.html5_fragment(
            Renderer.cook(
              evaluation,
              DiscourseChatSlap.message_cooking_options(message),
            ),
          )
        document.children.each(&:remove)
        fragment.children.each { |child| document.add_child(child) }
      end

      plugin.add_to_serializer(Chat::Message, :is_action, respect_plugin_enabled: false) do
        object.action? ||
          (SiteSetting.chat_slap_enabled && Policy.evaluate(object).action?)
      end

      true
    end

    def compatible!
      missing = []
      missing << "Chat::Message" if !defined?(Chat::Message)
      if defined?(Chat::Message)
        missing << "Chat::Message.cook" if !Chat::Message.respond_to?(:cook)
        missing << "Chat::Message#cook" if !Chat::Message.method_defined?(:cook)
        missing << "Chat::Message#action?" if !Chat::Message.method_defined?(:action?)
      end
      missing << "Chat::MessageSerializer" if !defined?(Chat::MessageSerializer)
      missing << "RateLimiter" if !defined?(RateLimiter)

      return if missing.empty?

      raise "discourse-chat-slap is incompatible with this Discourse Chat API: #{missing.join(", ")} unavailable"
    end

    def error_for(error)
      I18n.t("discourse_chat_slap.errors.#{error}")
    end

    def cooking_options(message)
      {
        user_id: message.last_editor_id,
        hashtag_user_ids: message.hashtag_user_ids,
        author_username: message.user&.username,
      }
    end
  end
end
