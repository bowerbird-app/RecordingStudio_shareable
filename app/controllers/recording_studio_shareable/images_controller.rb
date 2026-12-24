# frozen_string_literal: true

module RecordingStudioShareable
  class ImagesController < ApplicationController
    def show
      send_jpeg(disposition: "inline")
    end

    def download
      send_jpeg(disposition: "attachment")
    end

    def preview
      session = load_session_from_token
      return head :forbidden unless session.visual?

      render_preview(session)
    rescue ShareToken::Invalid, ShareContext::Rejected
      head :forbidden
    rescue ImageRenderer::Unavailable
      head :service_unavailable
    end

    private

    def send_jpeg(disposition:)
      session = load_session_from_token
      return head :forbidden unless session.visual?

      stream_jpeg(session, disposition)
    rescue ShareToken::Invalid, ShareContext::Rejected
      head :forbidden
    rescue ImageRenderer::Unavailable, ImageRenderer::Busy
      head :service_unavailable
    end

    def stream_jpeg(session, disposition)
      cache = ImageCache.new(session)
      return if fresh_jpeg?(cache)

      bytes = cache.fetch { render_artwork(session) }
      send_data bytes,
                type: "image/jpeg",
                disposition: disposition,
                filename: session.download_filename
    end

    def render_preview(session)
      cache = PreviewCache.new(session)
      return if fresh_cache?(cache)

      html = cache.fetch do
        ArtworkDocument.wrap(render_artwork(session), format: session.format, preview: true)
      end
      render body: html, content_type: "text/html"
    end

    def fresh_jpeg?(cache)
      fresh_cache?(cache)
    end

    def fresh_cache?(cache)
      expires_in cache_ttl, public: false
      response.headers["ETag"] = %("#{cache.etag}")
      return false unless request.fresh?(response)

      head :not_modified
      true
    end

    def cache_ttl
      RecordingStudioShareable.configuration.image_cache_ttl.to_i
    end

    def render_artwork(session)
      component = session.component
      raise ImageRenderer::Unavailable, "share artwork is missing" if component.nil?

      render_to_string(
        component.new(
          recordable: session.recordable,
          format: session.format,
          context: session.context
        ),
        layout: false
      )
    end
  end
end
