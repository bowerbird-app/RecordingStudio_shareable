# frozen_string_literal: true

require "test_helper"
require "devise/test/integration_helpers"

class ImageHttpCacheTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    Thread.current[:artwork_calls] = 0
    @user = User.find_or_create_by!(email: "image-cache@example.com") do |user|
      user.password = "Password123!"
      user.password_confirmation = "Password123!"
    end
    sign_in @user
    CoverageShareDemo.ensure!
    @coverage = CoverageShareDemo.featured
    @press_kit = CoverageShareDemo.press_kit
    @original_cache = Rails.cache
    Rails.cache = ActiveSupport::Cache::MemoryStore.new
    RecordingStudioShareable.configuration.image_renderer = :fake
    @session = RecordingStudioShareable::ShareSession.for(
      @coverage,
      share: :announcement,
      format: :square,
      context: { press_kit: @press_kit }
    )
  end

  teardown do
    Rails.cache = @original_cache
  end

  test "inline jpeg responses stay private and honor conditional get" do
    get recording_studio_shareable.image_path(token: @session.token)

    assert_response :success
    assert_private_cache
    etag = response.headers["ETag"]
    assert_match(/\A"[0-9a-f]{64}"\z/, etag)

    get recording_studio_shareable.image_path(token: @session.token), headers: { "If-None-Match" => etag }

    assert_response :not_modified
    assert_private_cache
  end

  test "download jpeg responses stay private and keep the attachment filename" do
    get recording_studio_shareable.download_image_path(token: @session.token)

    assert_response :success
    assert_private_cache
    assert_includes response.headers["Content-Disposition"].to_s, "attachment"
    assert_includes response.headers["Content-Disposition"].to_s, @session.download_filename
  end

  test "cache hits skip artwork rendering" do
    probe_artwork_renders!

    get recording_studio_shareable.image_path(token: @session.token)
    assert_response :success
    first = Thread.current[:artwork_calls].to_i
    assert_operator first, :>=, 1

    get recording_studio_shareable.image_path(token: @session.token)
    assert_response :success
    assert_equal first, Thread.current[:artwork_calls].to_i
  end

  test "preview html stays private, honors conditional get, and skips artwork on a cache hit" do
    probe_artwork_renders!

    get recording_studio_shareable.preview_path(token: @session.token)
    assert_response :success
    assert_equal "text/html", response.media_type
    assert_private_cache
    first = Thread.current[:artwork_calls].to_i
    assert_operator first, :>=, 1
    etag = response.headers["ETag"]

    get recording_studio_shareable.preview_path(token: @session.token)
    assert_response :success
    assert_equal first, Thread.current[:artwork_calls].to_i
    assert_equal etag, response.headers["ETag"]

    get recording_studio_shareable.preview_path(token: @session.token), headers: { "If-None-Match" => etag }
    assert_response :not_modified
    assert_private_cache
    assert_equal first, Thread.current[:artwork_calls].to_i
  end

  test "preview etag ignores jpeg quality and changes with format" do
    original_quality = RecordingStudioShareable.configuration.jpeg_quality
    get recording_studio_shareable.preview_path(token: @session.token)
    preview_etag = response.headers["ETag"]

    RecordingStudioShareable.configuration.jpeg_quality = 70
    get recording_studio_shareable.preview_path(token: @session.token)
    assert_equal preview_etag, response.headers["ETag"]

    story = RecordingStudioShareable::ShareSession.for(
      @coverage,
      share: :announcement,
      format: :story,
      context: { press_kit: @press_kit }
    )
    get recording_studio_shareable.preview_path(token: story.token)
    refute_equal preview_etag, response.headers["ETag"]
  ensure
    RecordingStudioShareable.configuration.jpeg_quality = original_quality
  end

  test "etag changes when the format changes" do
    get recording_studio_shareable.image_path(token: @session.token)
    square_etag = response.headers["ETag"]

    story = RecordingStudioShareable::ShareSession.for(
      @coverage,
      share: :announcement,
      format: :story,
      context: { press_kit: @press_kit }
    )
    get recording_studio_shareable.image_path(token: story.token)

    refute_equal square_etag, response.headers["ETag"]
  end

  private

  def assert_private_cache
    cache_control = response.headers["Cache-Control"].to_s
    assert_includes cache_control, "private"
    assert_includes cache_control, "max-age=#{RecordingStudioShareable.configuration.image_cache_ttl.to_i}"
    refute_match(/(?:^|,\s*)public(?:$|,)/, cache_control)
    assert_match(/\A"[0-9a-f]{64}"\z/, response.headers["ETag"].to_s)
  end

  def probe_artwork_renders!
    controller = RecordingStudioShareable::ImagesController
    return if controller.private_method_defined?(:render_artwork_without_cache_probe)

    controller.class_eval do
      alias_method :render_artwork_without_cache_probe, :render_artwork
      define_method(:render_artwork) do |session|
        Thread.current[:artwork_calls] = Thread.current[:artwork_calls].to_i + 1
        render_artwork_without_cache_probe(session)
      end
      private :render_artwork
    end
  end
end
