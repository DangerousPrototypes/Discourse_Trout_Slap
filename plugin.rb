# frozen_string_literal: true

# Copyright (c) 2026 Bus Pirate
# Plugin metadata follows.
# name: discourse-chat-slap
# about: Adds an IRC-style /slap command to Discourse Chat
# version: 2.0.0
# authors: Bus Pirate
# url: https://github.com/DangerousPrototypes/Discourse_Trout_Slap
# required_version: 2026.12.0

require_relative "lib/discourse_chat_slap/chat_message_extension"

enabled_site_setting :chat_slap_enabled

after_initialize do
  DiscourseChatSlap::Installer.install(self)
end
