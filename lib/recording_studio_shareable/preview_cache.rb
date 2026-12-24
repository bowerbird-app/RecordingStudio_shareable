# frozen_string_literal: true

require "digest"
require_relative "artwork_cache_key"
require_relative "artwork_document"

module RecordingStudioShareable
  class PreviewCache
    def initialize(session)
      @session = session
    end

    def fetch(&)
      Rails.cache.fetch(cache_key, expires_in: configuration.image_cache_ttl, &)
    end

    def cache_key
      ["shareable-preview-html", ArtworkDocument::PREVIEW_WRAPPER_VERSION, *ArtworkCacheKey.identity(session),
       session.share_key, session.format.key, ArtworkCacheKey.context_digest(session),
       ArtworkCacheKey.template_digest(session)]
    end

    def etag
      Digest::SHA256.hexdigest(cache_key.flatten.join("\u001F"))
    end

    private

    attr_reader :session

    def configuration
      RecordingStudioShareable.configuration
    end
  end
end
