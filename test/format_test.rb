# frozen_string_literal: true

require "test_helper"

class FormatTest < Minitest::Test
  def test_presets_have_the_fixed_pixel_sizes
    assert_equal [1080, 1920], size(:story)
    assert_equal [1080, 1350], size(:portrait)
    assert_equal [1080, 1080], size(:square)
    assert_equal [1200, 630], size(:landscape)
  end

  def test_presets_have_default_aspect_ratio_icon_names
    assert_equal "aspect-tall", RecordingStudioShareable::Format.fetch(:story).icon
    assert_equal "aspect-portrait", RecordingStudioShareable::Format.fetch(:portrait).icon
    assert_equal "aspect-square", RecordingStudioShareable::Format.fetch(:square).icon
    assert_equal "aspect-landscape", RecordingStudioShareable::Format.fetch(:landscape).icon
  end

  def test_unknown_format_is_rejected
    error = assert_raises(ArgumentError) { RecordingStudioShareable::Format.fetch(:billboard) }

    assert_includes error.message, "unknown share format"
  end

  def test_normalize_list_rejects_unknown_names
    error = assert_raises(ArgumentError) do
      RecordingStudioShareable::Format.normalize_list(%i[story poster])
    end

    assert_includes error.message, "poster"
  end

  private

  def size(key)
    format = RecordingStudioShareable::Format.fetch(key)
    [format.width, format.height]
  end
end
