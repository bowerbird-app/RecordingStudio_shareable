# frozen_string_literal: true

require "erb"

module RecordingStudioShareable
  # Full HTML document for the renderer. Artwork HTML is host-supplied and
  # already approved. The wrapper only sets the viewport.
  module ArtworkDocument
    PREVIEW_WRAPPER_VERSION = 1
    PREVIEW_READY_MESSAGE = "recording-studio-shareable:preview-ready"
    PREVIEW_READY_JS = <<~JS.freeze
      (function () {
        try {
          if (window.parent && window.parent !== window) {
            window.parent.postMessage("#{PREVIEW_READY_MESSAGE}", "*")
          }
        } catch (error) {}
        var settled = false
        function ready () {
          if (settled) return
          settled = true
          try {
            if (typeof window.__shareableReady === "function") {
              Promise.resolve(window.__shareableReady()).catch(function () {})
            }
          } catch (error) {}
        }
        var timeout = setTimeout(ready, 8000)
        var fonts = (document.fonts && document.fonts.ready) ? document.fonts.ready : Promise.resolve()
        var images = Promise.all(Array.prototype.map.call(document.images, function (image) {
          if (image.complete) return Promise.resolve()
          return new Promise(function (resolve) {
            image.addEventListener("load", resolve)
            image.addEventListener("error", resolve)
          })
        }))
        Promise.all([fonts, images]).then(function () {
          clearTimeout(timeout)
          ready()
        }).catch(function () {
          clearTimeout(timeout)
          ready()
        })
      })()
    JS

    module_function

    def wrap(html, format:, preview: false)
      <<~HTML
        <!DOCTYPE html>
        <html>
          <head>
            <meta charset="utf-8">
            <style>#{viewport_css(format)}</style>
          </head>
          <body>#{html}#{preview_ready_tag(preview)}</body>
        </html>
      HTML
    end

    def viewport_css(format)
      "html, body { margin: 0; padding: 0; width: #{format.width}px; " \
        "height: #{format.height}px; overflow: hidden; background: #111; }"
    end

    def preview_ready_tag(preview)
      return "" unless preview

      "<script>#{PREVIEW_READY_JS}</script>"
    end
  end
end
