# frozen_string_literal: true

require "digest"
require_relative "artwork_source_digest"

module RecordingStudioShareable
  module ArtworkCacheKey
    module_function

    def identity(session)
      payload = session.token_payload
      [payload["recordable_type"], payload["recordable_id"], record_version(session.recordable)]
    end

    def record_version(record)
      versioned = record.try(:cache_key_with_version).presence
      return versioned if versioned

      stamp = record.try(:updated_at) || record.try(:created_at)
      stamp.respond_to?(:utc) ? stamp.utc.iso8601(6) : stamp.to_s
    end

    def context_digest(session)
      Digest::SHA256.hexdigest(session.captured_context_references.to_json)
    end

    def template_digest(session, html: nil)
      return Digest::SHA256.hexdigest(html.to_s) unless html.nil?

      ArtworkSourceDigest.for(session.component)
    end
  end
end
