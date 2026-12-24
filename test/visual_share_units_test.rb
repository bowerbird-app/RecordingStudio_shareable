# frozen_string_literal: true

require "test_helper"
require "recording_studio_shareable/ferrum_renderer"
require_relative "support/capability_snapshot"

class VisualShareUnitsTest < Minitest::Test
  include CapabilitySnapshot

  class PressKit
    attr_reader :id, :updated_at

    def initialize(id: "kit-1", updated_at: Time.utc(2026, 12, 1))
      @id = id
      @updated_at = updated_at
    end

    def self.find_by(id:)
      id.to_s == "kit-1" ? new : nil
    end
  end

  class Coverage
    attr_accessor :id, :title, :updated_at

    def initialize
      @id = "cov-1"
      @title = "Night session"
      @updated_at = Time.utc(2026, 12, 2)
    end
  end

  class Artwork
    def initialize(**); end
  end

  def setup
    snapshot_shareable_state!
    RecordingStudioShareable.configuration.image_renderer = :fake
    @coverage = Coverage.new
    Coverage.include(
      RecordingStudio::Capabilities::Shareable.to(
        default_share: :card,
        shares: {
          card: {
            label: "Card",
            component: { story: Artwork, square: Artwork },
            formats: %i[story square],
            caption: ->(coverage, _context) { coverage.title },
            handles: [{ label: "Studio", value: "@studio" }]
          }
        }
      )
    )
  end

  def teardown
    restore_shareable_state!
  end

  def test_named_share_rejects_unknown_values
    error = assert_raises(ArgumentError) { RecordingStudioShareable::NamedShare.build(:card, "nope") }

    assert_includes error.message, "Hash or a ViewComponent"
  end

  def test_named_share_defaults_and_overrides_the_icon
    default_share = RecordingStudioShareable::NamedShare.new(:card, label: "Card")
    custom_share = RecordingStudioShareable::NamedShare.new(:card, label: "Card", icon: "megaphone")
    brand_share = RecordingStudioShareable::NamedShare.new(:card, label: "Card", icon: "instagram")

    assert_equal "share", default_share.icon
    assert_equal "megaphone", custom_share.icon
    assert_equal "instagram", brand_share.icon
  end

  def test_share_token_round_trip_and_rejects_garbage
    token = RecordingStudioShareable::ShareToken.generate("share" => "card")
    payload = RecordingStudioShareable::ShareToken.verify(token)

    assert_equal "card", payload["share"]
    assert_raises(RecordingStudioShareable::ShareToken::Invalid) do
      RecordingStudioShareable::ShareToken.verify("nope")
    end
    assert_raises(RecordingStudioShareable::ShareToken::Invalid) do
      RecordingStudioShareable::ShareToken.verify("")
    end
  end

  def test_share_context_captures_and_restores_allowed_records
    stub_recordable_types(["VisualShareUnitsTest::PressKit"]) do
      kit = PressKit.new
      references = RecordingStudioShareable::ShareContext.capture(press_kit: kit)
      restored = RecordingStudioShareable::ShareContext.restore(references)

      assert_equal "kit-1", restored[:press_kit].id
    end
  end

  def test_share_context_rejects_stale_or_unknown_records
    stub_recordable_types(["VisualShareUnitsTest::PressKit"]) do
      references = RecordingStudioShareable::ShareContext.capture(press_kit: PressKit.new)
      references["press_kit"]["version"] = "stale"

      assert_raises(RecordingStudioShareable::ShareContext::Rejected) do
        RecordingStudioShareable::ShareContext.restore(references)
      end
      assert_raises(RecordingStudioShareable::ShareContext::Rejected) do
        RecordingStudioShareable::ShareContext.restore("press_kit" => { "type" => "Kernel", "id" => "1" })
      end
    end
  end

  def test_session_uses_per_format_components_and_builds_a_token
    session = RecordingStudioShareable::ShareSession.for(@coverage, format: :square)

    assert_predicate session, :visual?
    assert_equal Artwork, session.component
    assert_equal :square, session.format.key
    assert_equal "Night session", session.caption
    assert_equal "Studio", session.handles.first[:label]
    assert_equal "night-session-square.jpg", session.download_filename
    payload = RecordingStudioShareable::ShareToken.verify(session.token)
    assert_equal "card", payload["share"]
    assert_equal "square", payload["format"]
  end

  def test_session_filters_requested_shares_and_reports_unavailable_artwork
    session = RecordingStudioShareable::ShareSession.for(@coverage, shares: [:missing])

    refute_predicate session, :available?
    assert_predicate session.unavailable_reason, :present?
  end

  def test_configuration_rejects_invalid_renderer_bounds
    config = RecordingStudioShareable::Configuration.new

    assert_raises(ArgumentError) { config.jpeg_quality = 0 }
    assert_raises(ArgumentError) { config.renderer_timeout = 0 }
    assert_raises(ArgumentError) { config.renderer_concurrency = 0 }
    config.jpeg_quality = 70
    config.renderer_timeout = 9
    config.renderer_concurrency = 3
    config.image_cache_ttl = 30
    assert_equal 70, config.jpeg_quality
    assert_equal 9, config.renderer_timeout
    assert_equal 3, config.renderer_concurrency
    assert_equal 30, config.image_cache_ttl
  end

  def test_image_renderer_rejects_a_bad_adapter_payload
    adapter = Object.new
    def adapter.render(**)
      "not-a-jpeg"
    end
    original = RecordingStudioShareable.configuration.image_renderer
    RecordingStudioShareable.configuration.image_renderer = adapter

    error = assert_raises(RecordingStudioShareable::ImageRenderer::Unavailable) do
      RecordingStudioShareable::ImageRenderer.render(
        html: "<p>x</p>",
        format: RecordingStudioShareable::Format.fetch(:landscape)
      )
    end
    assert_includes error.message, "JPEG"
  ensure
    RecordingStudioShareable.configuration.image_renderer = original
  end

  def test_image_cache_reuses_bytes_for_the_same_session
    RecordingStudioShareable.configuration.browser_path = "/no/such/chrome"
    session = RecordingStudioShareable::ShareSession.for(@coverage, format: :story)
    store = {}
    cache = Object.new
    cache.define_singleton_method(:fetch) do |key, **_options, &block|
      store[key] ||= block.call
    end
    renderer = RecordingStudioShareable::ImageRenderer.new
    Rails.stub(:cache, cache) do
      first = RecordingStudioShareable::ImageCache.fetch(session, html: "<p>card</p>", renderer: renderer)
      second = RecordingStudioShareable::ImageCache.fetch(session, html: "<p>card</p>", renderer: renderer)

      assert_equal first, second
      assert_equal 1, store.size
      assert_equal({ width: 1080, height: 1920 }, RecordingStudioShareable::JpegInfo.dimensions(first))

      @coverage.updated_at = Time.utc(2026, 12, 3)
      changed = RecordingStudioShareable::ShareSession.for(@coverage, format: :story)
      RecordingStudioShareable::ImageCache.fetch(changed, html: "<p>card</p>", renderer: renderer)
      assert_equal 2, store.size
    end
  end

  def test_subject_lookup_rejects_unknown_types
    stub_recordable_types(["Page"]) do
      assert_nil RecordingStudioShareable::SubjectLookup.find("recordable_type" => "Kernel", "recordable_id" => "1")
      assert_nil RecordingStudioShareable::SubjectLookup.find_recording(nil)
    end
  end

  def test_session_exposes_switchers_destinations_and_context_resolver
    Coverage.include(
      RecordingStudio::Capabilities::Shareable.to(
        default_share: :story,
        shares: {
          story: {
            label: "Story",
            url: "https://press.example/c/1",
            component: Artwork,
            formats: %i[story square]
          },
          article: { label: "Article", url: "https://press.example/c/1" }
        }
      )
    )
    RecordingStudioShareable.configuration.context_resolver = lambda { |_record, context|
      context.merge(extra: true)
    }
    session = RecordingStudioShareable::ShareSession.for(@coverage, shares: %i[story article], format: :story)

    assert_predicate session, :switchable_shares?
    assert_predicate session, :switchable_formats?
    assert_equal 2, session.eligible_shares.size
    assert_equal "Story", session.share_label
    assert_equal :story, session.share_key
    assert_includes session.destinations, :copy
    assert session.destination_urls[:linkedin]
    assert_equal true, session.context[:extra]
    assert_equal "Night session", session.title
    assert_nil session.description
    assert_kind_of Hash, session.captured_context_references
  end

  def test_rejected_context_makes_the_session_unavailable
    session = RecordingStudioShareable::ShareSession.for(
      @coverage,
      context_references: { "press_kit" => { "type" => "Kernel", "id" => "1", "version" => "x" } }
    )

    refute_predicate session, :available?
    assert_equal "This share is no longer available.", session.unavailable_reason
  end

  def test_ferrum_renderer_gives_chromium_time_to_start
    options = RecordingStudioShareable::FerrumRenderer.new(timeout: 15).send(:browser_options, 1200, 630)

    assert_equal 30, options[:process_timeout]
    assert_equal 15, options[:timeout]
  end

  def test_artwork_document_keeps_ferrum_html_free_of_the_preview_ready_script
    format = RecordingStudioShareable::Format.fetch(:square)
    html = RecordingStudioShareable::ArtworkDocument.wrap("<p>card</p>", format: format)

    assert_includes html, "<p>card</p>"
    assert_includes html, "width: 1080px"
    refute_includes html, "<script>"
    refute_includes html, "window.__shareableReady"
  end

  def test_artwork_document_preview_waits_for_fonts_images_and_the_ready_hook
    format = RecordingStudioShareable::Format.fetch(:story)
    html = RecordingStudioShareable::ArtworkDocument.wrap("<p>card</p>", format: format, preview: true)

    assert_includes html, "<p>card</p>"
    assert_includes html, "width: 1080px"
    assert_includes html, "height: 1920px"
    assert_includes html, "document.fonts"
    assert_includes html, "document.images"
    assert_includes html, "window.__shareableReady"
    assert_includes html, "window.parent.postMessage"
    assert_includes html, RecordingStudioShareable::ArtworkDocument::PREVIEW_READY_MESSAGE
  end

  def test_ferrum_renderer_blocks_file_urls
    renderer = RecordingStudioShareable::FerrumRenderer.new

    assert renderer.send(:blocked?, "file:///etc/passwd")
    refute renderer.send(:blocked?, "https://cdn.example/card.png")
    assert renderer.send(:blocked?, "http://[bad")
  end

  def test_ferrum_renderer_captures_a_jpeg_when_chromium_is_available
    skip "Chromium is not available" unless chromium_available?

    format = RecordingStudioShareable::Format.fetch(:landscape)
    html = RecordingStudioShareable::ArtworkDocument.wrap("<p>card</p>", format: format)
    bytes = RecordingStudioShareable::FerrumRenderer.new.render(
      html: html,
      width: format.width,
      height: format.height,
      quality: 85
    )

    assert bytes.start_with?("\xFF\xD8".b)
    assert_equal({ width: 1200, height: 630 }, RecordingStudioShareable::JpegInfo.dimensions(bytes))
  ensure
    RecordingStudioShareable::FerrumRenderer.shutdown!
  end

  def test_image_renderer_uses_ferrum_when_configured
    skip "Chromium is not available" unless chromium_available?

    RecordingStudioShareable.configuration.image_renderer = :ferrum
    format = RecordingStudioShareable::Format.fetch(:square)
    bytes = RecordingStudioShareable::ImageRenderer.render(html: "<p>card</p>", format: format)

    assert_equal({ width: 1080, height: 1080 }, RecordingStudioShareable::JpegInfo.dimensions(bytes))
  ensure
    RecordingStudioShareable::FerrumRenderer.shutdown!
  end

  def test_image_renderer_raises_when_busy
    original_slots = RecordingStudioShareable.configuration.renderer_concurrency
    original_renderer = RecordingStudioShareable.configuration.image_renderer
    RecordingStudioShareable.configuration.renderer_concurrency = 1
    semaphore = RecordingStudioShareable::ImageRenderer.semaphore_for(1)
    semaphore.try_acquire

    error = assert_raises(RecordingStudioShareable::ImageRenderer::Busy) do
      RecordingStudioShareable.configuration.image_renderer = :fake
      RecordingStudioShareable::ImageRenderer.render(
        html: "<p>x</p>",
        format: RecordingStudioShareable::Format.fetch(:square)
      )
    end
    assert_includes error.message, "busy"
  ensure
    semaphore.release
    RecordingStudioShareable.configuration.renderer_concurrency = original_slots
    RecordingStudioShareable.configuration.image_renderer = original_renderer
  end

  def test_format_helpers
    format = RecordingStudioShareable::Format.fetch(:portrait)

    assert_equal "1080 / 1350", format.aspect_ratio
    assert_equal "card-portrait.jpg", format.filename("card")
    assert_equal 4, RecordingStudioShareable::Format.all.size
  end

  private

  def chromium_available?
    path = RecordingStudioShareable.configuration.browser_path
    File.executable?(path.to_s) || system("which google-chrome >/dev/null 2>&1") ||
      system("which google-chrome-stable >/dev/null 2>&1") ||
      system("which chromium >/dev/null 2>&1")
  end

  def stub_recordable_types(types)
    configuration = RecordingStudio.configuration
    original = configuration.recordable_types
    configuration.recordable_types = types
    yield
  ensure
    configuration.recordable_types = original
  end
end
