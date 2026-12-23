# frozen_string_literal: true

module DiscourseChatSlap
  class TemplateSettingValidator
    ALLOWED_VARIABLES = %w[target object].freeze

    def initialize(opts = {})
      @max = opts[:max].to_i if opts[:max]
    end

    def valid_value?(value)
      template = value.to_s
      (@max.nil? || template.length <= @max) &&
        self.class.valid_template?(template)
    end

    def error_message
      I18n.t("discourse_chat_slap.settings.errors.template")
    end

    def self.valid_template?(template)
      variables = template.scan(/%\{([^}]+)\}/).flatten
      return false if variables.count("target") != 1
      return false if variables.any? { |variable| ALLOWED_VARIABLES.exclude?(variable) }
      remaining = template.gsub(/%\{(?:target|object)\}/, "").gsub("%%", "")
      return false if remaining.include?("%")

      rendered = template % { target: "@example", object: "an object" }
      rendered.present? && !rendered.match?(/[\r\n\0]/)
    rescue ArgumentError, KeyError
      false
    end
  end

  class ObjectSettingValidator
    def initialize(opts = {})
      @max = opts[:max].to_i if opts[:max]
    end

    def valid_value?(value)
      object = value.to_s
      (@max.nil? || object.length <= @max) && !object.match?(/[\r\n\0]/)
    end

    def error_message
      I18n.t("discourse_chat_slap.settings.errors.object")
    end
  end

  class AliasListSettingValidator
    def initialize(_opts = {})
    end

    def valid_value?(value)
      aliases = value.to_s.split("|").map(&:strip)
      aliases.present? &&
        aliases.length <= 20 &&
        aliases.all? { |item| Configuration.valid_alias?(item) } &&
        aliases.uniq.length == aliases.length
    end

    def error_message
      I18n.t("discourse_chat_slap.settings.errors.aliases")
    end
  end

  class ChannelListSettingValidator
    def initialize(_opts = {})
    end

    def valid_value?(value)
      return true if value.blank?

      values = value.to_s.split("|")
      values.all? do |item|
        id = Integer(item, exception: false)
        id&.positive?
      end
    end

    def error_message
      I18n.t("discourse_chat_slap.settings.errors.channels")
    end
  end
end
