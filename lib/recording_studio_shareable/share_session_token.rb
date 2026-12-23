# frozen_string_literal: true

module RecordingStudioShareable
  # Signed token payload and download name for ShareSession.
  module ShareSessionToken
    def captured_context_references
      @captured_context_references ||= begin
        ShareContext.capture(resolved_context)
      rescue ShareContext::Rejected
        {}
      end
    end

    def token_payload
      {
        "recordable_type" => recordable_type,
        "recordable_id" => recordable.id.to_s,
        "recording_id" => recording? ? subject.id.to_s : nil,
        "share" => share_key.to_s,
        "shares" => requested_share_keys,
        "format" => current_format&.key&.to_s,
        "context" => captured_context_references
      }
    end

    def download_filename
      stem = recordable.try(:title).presence || recordable.try(:name).presence || "share"
      current_format.filename(stem.to_s.parameterize.presence || "share")
    end
  end
end
