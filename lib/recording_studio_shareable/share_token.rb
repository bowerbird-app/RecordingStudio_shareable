# frozen_string_literal: true

require "json"

module RecordingStudioShareable
  # Signed share references. The browser only carries this token.
  class ShareToken
    PURPOSE = "recording_studio_shareable"
    MAX_AGE = 12 * 60 * 60

    class Invalid < StandardError; end

    def self.generate(payload)
      new.generate(payload)
    end

    def self.verify(token)
      new.verify(token)
    end

    def generate(payload)
      verifier.generate(payload.deep_stringify_keys, purpose: PURPOSE, expires_in: MAX_AGE)
    end

    def verify(token)
      raise Invalid, "share token is missing" if token.to_s.strip.empty?

      payload = verifier.verify(token.to_s, purpose: PURPOSE)
      raise Invalid, "share token is invalid" unless payload.is_a?(Hash)

      payload.deep_stringify_keys
    rescue ActiveSupport::MessageVerifier::InvalidSignature, ActiveSupport::MessageEncryptor::InvalidMessage
      raise Invalid, "share token is invalid"
    end

    private

    def verifier
      if defined?(Rails) && Rails.application
        Rails.application.message_verifier(PURPOSE)
      else
        ActiveSupport::MessageVerifier.new("recording_studio_shareable_test", serializer: JSON)
      end
    end
  end
end
