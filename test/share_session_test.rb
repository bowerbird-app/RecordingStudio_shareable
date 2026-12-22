# frozen_string_literal: true

require "test_helper"
require_relative "support/capability_snapshot"

class ShareSessionTest < Minitest::Test
  include CapabilitySnapshot

  class Artwork
    def initialize(**); end
  end

  module Probe
    class Coverage
      attr_accessor :id, :title, :updated_at, :printable

      def initialize(id: "cov-1", title: "Night session", printable: true)
        @id = id
        @title = title
        @printable = printable
        @updated_at = Time.utc(2026, 12, 1, 12, 0, 0)
      end

      def printable?
        printable
      end
    end

    class Page
      attr_accessor :id, :title, :published_url

      def initialize
        @id = "page-1"
        @title = "Public page"
      end
    end
  end

  def setup
    snapshot_shareable_state!
    @coverage = Probe::Coverage.new
    Probe::Coverage.include(
      RecordingStudio::Capabilities::Shareable.to(
        default_share: :announcement,
        shares: {
          article: { label: "Article", url: "https://press.example/coverage/1" },
          announcement: {
            label: "Announcement",
            url: nil,
            component: Artwork,
            formats: %i[story square],
            caption: "Print this",
            handles: ["@bowerbirdstudio"],
            eligible: ->(coverage, _context) { coverage.printable? },
            unavailable_reason: "This coverage is not ready to print."
          }
        }
      )
    )
    Probe::Page.include(
      RecordingStudio::Capabilities::Shareable.to(public_url: "https://press.example/pages/1")
    )
    RecordingStudioShareable.configuration.public_base_url = "https://press.example"
  end

  def teardown
    restore_shareable_state!
  end

  def test_legacy_page_share_stays_link_only
    session = RecordingStudioShareable::ShareSession.for(Probe::Page.new)

    assert_predicate session, :available?
    refute_predicate session, :visual?
    assert_equal "https://press.example/pages/1", session.url
  end

  def test_artwork_only_share_is_available_without_a_url
    session = RecordingStudioShareable::ShareSession.for(@coverage, share: :announcement, format: :story)

    assert_predicate session, :available?
    assert_predicate session, :visual?
    assert_nil session.url
    assert_equal :story, session.format.key
    assert_equal "Print this", session.caption
    assert_equal(["@bowerbirdstudio"], session.handles.map { |handle| handle[:value] })
  end

  def test_named_link_share_keeps_the_simple_sheet
    session = RecordingStudioShareable::ShareSession.for(@coverage, share: :article)

    assert_predicate session, :available?
    refute_predicate session, :visual?
    assert_equal "https://press.example/coverage/1", session.url
  end

  def test_ineligible_artwork_share_is_unavailable
    @coverage.printable = false
    session = RecordingStudioShareable::ShareSession.for(@coverage, share: :announcement)

    refute_predicate session, :available?
    assert_equal "This coverage is not ready to print.", session.unavailable_reason
  end

  def test_publishable_still_blocks_url_fallback_on_a_named_link_share
    page = Probe::Page.new
    page.published_url = nil
    original = RecordingStudio.method(:capability_enabled?)
    RecordingStudio.stub(:capability_enabled?, lambda { |name, **kwargs|
      return true if name.to_sym == :publishable

      original.call(name, **kwargs)
    }) do
      session = RecordingStudioShareable::ShareSession.for(page)

      refute_predicate session, :available?
      assert_nil session.url
    end
  end
end
