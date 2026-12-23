# frozen_string_literal: true

module RecordingStudioShareable
  class ImagesController < ApplicationController
    def show
      send_jpeg(disposition: "inline")
    end

    def download
      send_jpeg(disposition: "attachment")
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
      bytes = ImageCache.fetch(session, html: render_artwork(session))
      send_data bytes,
                type: "image/jpeg",
                disposition: disposition,
                filename: session.download_filename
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
