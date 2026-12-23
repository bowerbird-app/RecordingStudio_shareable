# frozen_string_literal: true

require "digest"
require_relative "artwork_source_digest"

module RecordingStudioShareable
  # On-demand JPEG cache. Keys include record version, share, format, and context.
  # Pass html: for the original eager API, or a block that renders HTML on a miss.
  class ImageCache
    def self.fetch(session, html: nil, renderer: ImageRenderer.new, &html_source)
      new(session, html: html, renderer: renderer, html_source: html_source).fetch
    end

    def initialize(session, html: nil, renderer: ImageRenderer.new, html_source: nil)
      @session = session
      @html = html
      @renderer = renderer
      @html_source = html_source
    end

    def fetch(&html_source)
      @html_source ||= html_source
      Rails.cache.fetch(cache_key, expires_in: configuration.image_cache_ttl) do
        renderer.render(html: resolved_html, format: session.format)
      end
    end

    def cache_key
      identity_key + content_key
    end

    def etag
      Digest::SHA256.hexdigest(cache_key.flatten.join("\u001F"))
    end

    def identity_key
      payload = session.token_payload
      ["shareable-jpeg", RecordingStudioShareable::VERSION, payload["recordable_type"], payload["recordable_id"],
       record_version]
    end

    def content_key
      [session.share_key, session.format.key, context_digest, template_digest, configuration.jpeg_quality]
    end

    private

    attr_reader :session, :html, :renderer, :html_source

    def resolved_html
      return html unless html.nil?
      raise ArgumentError, "html is required" unless html_source

      html_source.call
    end

    def record_version
      record = session.recordable
      versioned = record.try(:cache_key_with_version).presence
      return versioned if versioned

      stamp = record.try(:updated_at) || record.try(:created_at)
      stamp.respond_to?(:utc) ? stamp.utc.iso8601(6) : stamp.to_s
    end

    def context_digest
      Digest::SHA256.hexdigest(session.captured_context_references.to_json)
    end

    def template_digest
      return Digest::SHA256.hexdigest(html.to_s) unless html.nil?

      ArtworkSourceDigest.for(session.component)
    end

    def configuration
      RecordingStudioShareable.configuration
    end
  end
end
