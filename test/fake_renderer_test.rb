# frozen_string_literal: true

require "test_helper"

class FakeRendererTest < Minitest::Test
  def test_fake_renderer_returns_a_jpeg_at_the_requested_size
    bytes = RecordingStudioShareable::FakeRenderer.new.render(
      html: "<p>card</p>",
      width: 1200,
      height: 630,
      quality: 85
    )

    assert bytes.start_with?("\xFF\xD8".b)
    assert_equal({ width: 1200, height: 630 }, RecordingStudioShareable::JpegInfo.dimensions(bytes))
  end

  def test_image_renderer_accepts_the_fake_adapter
    original = RecordingStudioShareable.configuration.image_renderer
    RecordingStudioShareable.configuration.image_renderer = :fake
    format = RecordingStudioShareable::Format.fetch(:square)

    bytes = RecordingStudioShareable::ImageRenderer.render(html: "<p>card</p>", format: format)

    assert_equal({ width: 1080, height: 1080 }, RecordingStudioShareable::JpegInfo.dimensions(bytes))
  ensure
    RecordingStudioShareable.configuration.image_renderer = original
  end
end
