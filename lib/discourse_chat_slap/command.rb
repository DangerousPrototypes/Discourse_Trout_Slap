# frozen_string_literal: true

module DiscourseChatSlap
  class Command
    attr_reader :alias_name, :target_username, :error

    def self.parse(message)
      new(message).parse
    end

    def initialize(message)
      @message = message.to_s
    end

    def parse
      @trimmed = @message.gsub(/\A[ \t]+/, "").sub(/[ \t]+\z/, "")
      @alias_name = Configuration.aliases.find { |item| alias_boundary?(item) }
      return self if !@alias_name

      @recognized = true
      remainder = @trimmed.delete_prefix(@alias_name)

      if remainder.blank?
        @error = :missing_target
        return self
      end

      match = /\A[ \t]+([^ \t\r\n]+)\z/.match(remainder)
      if !match
        @error = :invalid_syntax
        return self
      end

      @target_username = match[1].delete_prefix("@")
      @error = :missing_target if @target_username.blank?
      self
    end

    def recognized?
      !!@recognized
    end

    def valid?
      recognized? && !error
    end

    private

    def alias_boundary?(alias_name)
      @trimmed == alias_name ||
        @trimmed.start_with?("#{alias_name} ") ||
        @trimmed.start_with?("#{alias_name}\t") ||
        @trimmed.start_with?("#{alias_name}\r") ||
        @trimmed.start_with?("#{alias_name}\n")
    end
  end
end
