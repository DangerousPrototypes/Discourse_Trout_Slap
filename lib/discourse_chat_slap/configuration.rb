# frozen_string_literal: true

module DiscourseChatSlap
  module Configuration
    DEFAULT_ALIAS = "/slap"
    DEFAULT_TEMPLATE = "slaps %{target} around a bit with %{object}"
    DEFAULT_OBJECT = "a large trout"
    DEFAULT_MAX_ACTION_LENGTH = 500

    module_function

    def aliases
      values = SiteSetting.chat_slap_aliases.to_s.split("|").map(&:strip).reject(&:empty?)
      if values.empty? || values.any? { |value| !valid_alias?(value) }
        Rails.logger.warn("discourse-chat-slap: invalid aliases; using the default")
        return [DEFAULT_ALIAS]
      end

      values.uniq
    end

    def primary_alias
      aliases.first
    end

    def template
      value = SiteSetting.chat_slap_template.to_s
      return value if TemplateSettingValidator.valid_template?(value)

      Rails.logger.warn("discourse-chat-slap: invalid action template; using the default")
      DEFAULT_TEMPLATE
    end

    def object
      value = SiteSetting.chat_slap_object.to_s
      return DEFAULT_OBJECT if value.blank?
      return value if ObjectSettingValidator.new(max: 100).valid_value?(value)

      Rails.logger.warn("discourse-chat-slap: invalid action object; using the default")
      DEFAULT_OBJECT
    end

    def max_action_length
      SiteSetting.chat_slap_max_action_length.to_i.presence || DEFAULT_MAX_ACTION_LENGTH
    end

    def allowed_channels
      integer_list(SiteSetting.chat_slap_allowed_channels)
    end

    def allowed_categories
      integer_list(SiteSetting.chat_slap_allowed_categories)
    end

    def integer_list(value)
      value.to_s.split("|").filter_map do |item|
        id = Integer(item, exception: false)
        id if id&.positive?
      end.uniq
    end

    def valid_alias?(value)
      value.match?(%r{\A/[[:alnum:]_-]+\z})
    end
  end
end
