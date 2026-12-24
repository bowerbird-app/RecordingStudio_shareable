# frozen_string_literal: true

require "test_helper"
require_relative "support/capability_snapshot"

class ImageCacheTest < Minitest::Test
  include CapabilitySnapshot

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

  class OtherArtwork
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
            formats: %i[story square]
          },
          poster: {
            label: "Poster",
            component: OtherArtwork,
            formats: %i[story square]
          }
        }
      )
    )
    @store = {}
    @cache = memory_cache(@store)
  end

  def teardown
    restore_shareable_state!
  end

  def test_html_argument_stays_backwards_compatible
    session = RecordingStudioShareable::ShareSession.for(@coverage, format: :story)
    renderer = RecordingStudioShareable::ImageRenderer.new

    Rails.stub(:cache, @cache) do
      first = RecordingStudioShareable::ImageCache.fetch(session, html: "<p>card</p>", renderer: renderer)
      second = RecordingStudioShareable::ImageCache.fetch(session, html: "<p>card</p>", renderer: renderer)

      assert_equal first, second
      assert_equal 1, @store.size
    end
  end

  def test_block_is_skipped_on_hit_and_called_on_miss
    session = RecordingStudioShareable::ShareSession.for(@coverage, format: :story)
    renderer = RecordingStudioShareable::ImageRenderer.new
    renders = 0

    Rails.stub(:cache, @cache) do
      cache = RecordingStudioShareable::ImageCache.new(session, renderer: renderer)
      first = cache.fetch do
        renders += 1
        "<p>card</p>"
      end
      second = RecordingStudioShareable::ImageCache.new(session, renderer: renderer).fetch do
        renders += 1
        "<p>card</p>"
      end

      assert_equal first, second
      assert_equal 1, renders
    end
  end

  def test_cache_key_changes_with_record_share_format_context_and_artwork
    original_quality = RecordingStudioShareable.configuration.jpeg_quality
    story = RecordingStudioShareable::ShareSession.for(@coverage, share: :card, format: :story)
    square = RecordingStudioShareable::ShareSession.for(@coverage, share: :card, format: :square)
    poster = RecordingStudioShareable::ShareSession.for(@coverage, share: :poster, format: :story)
    story_key = RecordingStudioShareable::ImageCache.new(story).cache_key

    refute_equal story_key, RecordingStudioShareable::ImageCache.new(square).cache_key
    refute_equal story_key, RecordingStudioShareable::ImageCache.new(poster).cache_key

    @coverage.updated_at = Time.utc(2026, 12, 3)
    changed = RecordingStudioShareable::ShareSession.for(@coverage, share: :card, format: :story)
    changed_key = RecordingStudioShareable::ImageCache.new(changed).cache_key
    refute_equal story_key, changed_key

    RecordingStudioShareable.configuration.jpeg_quality = 70
    refute_equal changed_key, RecordingStudioShareable::ImageCache.new(changed).cache_key
  ensure
    RecordingStudioShareable.configuration.jpeg_quality = original_quality
  end

  def test_etag_is_a_stable_digest_of_the_cache_key
    session = RecordingStudioShareable::ShareSession.for(@coverage, format: :story)
    cache = RecordingStudioShareable::ImageCache.new(session)

    assert_equal cache.etag, RecordingStudioShareable::ImageCache.new(session).etag
    assert_match(/\A[0-9a-f]{64}\z/, cache.etag)
  end

  def test_preview_cache_key_ignores_jpeg_quality_and_changes_with_format
    original_quality = RecordingStudioShareable.configuration.jpeg_quality
    story = RecordingStudioShareable::ShareSession.for(@coverage, share: :card, format: :story)
    square = RecordingStudioShareable::ShareSession.for(@coverage, share: :card, format: :square)
    story_key = RecordingStudioShareable::PreviewCache.new(story).cache_key
    jpeg_key = RecordingStudioShareable::ImageCache.new(story).cache_key

    refute_equal story_key, RecordingStudioShareable::PreviewCache.new(square).cache_key
    refute_equal story_key, jpeg_key

    RecordingStudioShareable.configuration.jpeg_quality = 70
    assert_equal story_key, RecordingStudioShareable::PreviewCache.new(story).cache_key
    refute_equal jpeg_key, RecordingStudioShareable::ImageCache.new(story).cache_key
  ensure
    RecordingStudioShareable.configuration.jpeg_quality = original_quality
  end

  def test_preview_cache_skips_the_block_on_hit
    session = RecordingStudioShareable::ShareSession.for(@coverage, format: :story)
    renders = 0

    Rails.stub(:cache, @cache) do
      cache = RecordingStudioShareable::PreviewCache.new(session)
      first = cache.fetch do
        renders += 1
        "<html>preview</html>"
      end
      second = RecordingStudioShareable::PreviewCache.new(session).fetch do
        renders += 1
        "<html>preview</html>"
      end

      assert_equal first, second
      assert_equal 1, renders
    end
  end

  def test_artwork_source_digest_falls_back_when_source_is_missing
    klass = Class.new
    digest = RecordingStudioShareable::ArtworkSourceDigest.for(klass)

    assert_equal Digest::SHA256.hexdigest(klass.name.to_s), digest
  end

  private

  def memory_cache(store)
    cache = Object.new
    cache.define_singleton_method(:fetch) do |key, **_options, &block|
      store[key] ||= block.call
    end
    cache
  end
end
