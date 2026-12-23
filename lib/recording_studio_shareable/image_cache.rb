# frozen_string_literal: true

require "digest"

module RecordingStudioShareable
  # On-demand JPEG cache. Keys include record version, share, format, and context.
  class ImageCache
    def self.fetch(session, html:, renderer: ImageRenderer.new)
      new(session, html: html, renderer: renderer).fetch
    end

    def initialize(session, html:, renderer:)
      @session = session
      @html = html
      @renderer = renderer
    end

    def fetch
      Rails.cache.fetch(cache_key, expires_in: configuration.image_cache_ttl) do
        renderer.render(html: html, format: session.format)
      end
    end

    def cache_key
      identity_key + content_key
    end

    def identity_key
      payload = session.token_payload
      ["shareable-jpeg", payload["recordable_type"], payload["recordable_id"], record_version]
    end

    def content_key
      [session.share_key, session.format.key, context_digest, template_digest, configuration.jpeg_quality]
    end

    private

    attr_reader :session, :html, :renderer

    def record_version
      record = session.recordable
      stamp = record.try(:updated_at) || record.try(:created_at)
      stamp.respond_to?(:utc) ? stamp.utc.iso8601(6) : stamp.to_s
    end

    def context_digest
      Digest::SHA256.hexdigest(session.captured_context_references.to_json)
    end

    def template_digest
      Digest::SHA256.hexdigest(html.to_s)
    end

    def configuration
      RecordingStudioShareable.configuration
    end
  end
end
