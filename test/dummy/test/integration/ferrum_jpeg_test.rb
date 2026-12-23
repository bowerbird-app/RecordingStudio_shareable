# frozen_string_literal: true

require "test_helper"
require "devise/test/integration_helpers"

class FerrumJpegTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @user = User.find_or_create_by!(email: "ferrum-jpeg@example.com") do |user|
      user.password = "Password123!"
      user.password_confirmation = "Password123!"
    end
    sign_in @user
    CoverageShareDemo.ensure!
    @original_renderer = RecordingStudioShareable.configuration.image_renderer
    RecordingStudioShareable.configuration.image_renderer = :ferrum
    @original_cache = Rails.cache
    Rails.cache = ActiveSupport::Cache::MemoryStore.new
  end

  teardown do
    RecordingStudioShareable.configuration.image_renderer = @original_renderer
    Rails.cache = @original_cache
    if defined?(RecordingStudioShareable::FerrumRenderer)
      RecordingStudioShareable::FerrumRenderer.shutdown!
    end
  end

  test "chromium renderer returns a jpeg at the story preset size" do
    skip "Chromium is not available" unless chromium_available?

    session = RecordingStudioShareable::ShareSession.for(
      CoverageShareDemo.featured,
      share: :announcement,
      format: :story,
      context: { press_kit: CoverageShareDemo.press_kit }
    )

    get recording_studio_shareable.image_path(token: session.token)

    assert_response :success
    assert_equal "image/jpeg", response.media_type
    assert response.body.start_with?("\xFF\xD8".b)
    assert_equal({ width: 1080, height: 1920 }, RecordingStudioShareable::JpegInfo.dimensions(response.body))
  end

  private

  def chromium_available?
    path = RecordingStudioShareable.configuration.browser_path
    File.executable?(path.to_s) || system("which google-chrome >/dev/null 2>&1")
  end
end
