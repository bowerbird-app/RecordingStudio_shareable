# frozen_string_literal: true

require_relative "jpeg_canvas"

module RecordingStudioShareable
  # Fast stand-in for unit tests. Writes a real JPEG at the requested size.
  class FakeRenderer
    def render(html:, width:, height:, quality:)
      _ = html
      _ = quality
      JpegCanvas.jpeg(width: width, height: height)
    end
  end
end
