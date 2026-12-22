# frozen_string_literal: true

require "erb"

module RecordingStudioShareable
  # Full HTML document for the renderer. Artwork HTML is host-supplied and
  # already approved. The wrapper only sets the viewport.
  module ArtworkDocument
    module_function

    def wrap(html, format:)
      <<~HTML
        <!DOCTYPE html>
        <html>
          <head>
            <meta charset="utf-8">
            <style>#{viewport_css(format)}</style>
          </head>
          <body>#{html}</body>
        </html>
      HTML
    end

    def viewport_css(format)
      "html, body { margin: 0; padding: 0; width: #{format.width}px; " \
        "height: #{format.height}px; overflow: hidden; background: #111; }"
    end
  end
end
