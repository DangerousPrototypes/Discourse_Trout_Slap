# frozen_string_literal: true

# Copyright (c) 2026 Bus Pirate

module DiscourseChatSlap
  module ChatMessageExtension
    SLAP_PATTERN = %r{\A/slap[ \t]+@?([\p{L}\p{N}_.-]+)[ \t]*\z}

    def self.prepended(base)
      base.singleton_class.prepend(ClassMethods)
    end

    def action?
      super || (SiteSetting.chat_slap_enabled && self.class.slap_command?(message))
    end

    module ClassMethods
      def cook(message, opts = {})
        if SiteSetting.chat_slap_enabled
          match = message&.match(SLAP_PATTERN)
          if match
            object = SiteSetting.chat_slap_object.presence || "a large trout"
            message = "/me slaps @#{match[1]} around a bit with #{object}"
          end
        end

        super(message, opts)
      end

      def slap_command?(message)
        SLAP_PATTERN.match?(message.to_s)
      end
    end
  end
end
