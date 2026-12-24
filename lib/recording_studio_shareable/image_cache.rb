# frozen_string_literal: true

require "digest"
require_relative "artwork_cache_key"

module RecordingStudioShareable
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
      ["shareable-jpeg", RecordingStudioShareable::VERSION, *ArtworkCacheKey.identity(session)]
    end

    def content_key
      [session.share_key, session.format.key, ArtworkCacheKey.context_digest(session), template_digest,
       configuration.jpeg_quality]
    end

    private

    attr_reader :session, :html, :renderer, :html_source

    def resolved_html
      return html unless html.nil?
      raise ArgumentError, "html is required" unless html_source

      html_source.call
    end

    def template_digest
      ArtworkCacheKey.template_digest(session, html: html)
    end

    def configuration
      RecordingStudioShareable.configuration
    end
  end
end
