# frozen_string_literal: true

# Copyright (c) 2026 Bus Pirate

require_relative "setting_validators"
require_relative "configuration"
require_relative "command"
require_relative "policy"
require_relative "renderer"
require_relative "installer"

module DiscourseChatSlap
  def self.consume_rate_limit(evaluation, message)
    return true if !evaluation.action?
    return true if SiteSetting.chat_slap_rate_limit.zero?

    actor = User.find_by(id: message.last_editor_id) || message.user
    return false if !actor

    RateLimiter
      .new(
        actor,
        "discourse_chat_slap",
        SiteSetting.chat_slap_rate_limit,
        SiteSetting.chat_slap_rate_limit_window_minutes.minutes,
        apply_limit_to_staff: true,
      )
      .performed!(raise_error: false)
  end

  def self.message_cooking_options(message)
    Installer.cooking_options(message)
  end
end
