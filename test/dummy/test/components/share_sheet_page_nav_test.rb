# frozen_string_literal: true

require "test_helper"

class ShareSheetPageNavTest < ActiveSupport::TestCase
  include ViewComponent::TestHelpers

  setup do
    @user = User.find_or_create_by!(email: "share-sheet-nav@example.com") do |user|
      user.password = "Password123!"
      user.password_confirmation = "Password123!"
    end
    Current.actor = @user
    CoverageShareDemo.ensure!
    @coverage = CoverageShareDemo.featured
    @press_kit = CoverageShareDemo.press_kit
  end

  test "copy link registers in the share modal bucket and leaves the default bucket alone" do
    session = visual_session(:announcement)
    vc_test_controller.helpers.register_page_nav "Keep me", "/keep", role: :primary

    html = render_inline(
      RecordingStudioShareable::ShareSheet::Component.new(session: session, modal_id: "shareable-sheet")
    ).to_html
    fragment = Nokogiri::HTML.fragment(html)

    copy = fragment.at_css(".fp-modal__header-actions [aria-label='Copy link']")
    assert copy
    assert_equal "ghost", copy["data-fp-style"]
    assert_includes copy["class"], "fp-control-size-md"
    assert_equal session.url, fragment.at_css(".fp-modal__header-actions [data-flat-pack--clipboard-text-value]")["data-flat-pack--clipboard-text-value"]

    labelledby = fragment.at_css("[role='dialog']")["aria-labelledby"]
    assert_equal "shareable-sheet-title", labelledby
    assert_equal "Share", fragment.at_css("##{labelledby}").text.strip

    default_items = vc_test_controller.helpers.page_nav_items
    assert_equal ["Keep me"], default_items.map(&:label)
    share_items = vc_test_controller.helpers.page_nav_items(from: :share_modal)
    assert_equal 1, share_items.size
    assert_equal :secondary, share_items.first.role
    assert share_items.first.component?
  end

  test "artwork-only share registers nothing and omits header actions" do
    session = visual_session(:coverage)
    assert_nil session.url

    html = render_inline(
      RecordingStudioShareable::ShareSheet::Component.new(session: session, modal_id: "shareable-sheet")
    ).to_html
    fragment = Nokogiri::HTML.fragment(html)

    assert_nil fragment.at_css(".fp-modal__header-actions")
    assert_nil fragment.at_css("[aria-label='Copy link']")
    assert_equal "Share", fragment.at_css("#shareable-sheet-title").text.strip
    assert_empty vc_test_controller.helpers.page_nav_items(from: :share_modal)
    assert_empty vc_test_controller.helpers.page_nav_items
  end

  test "blank caption with a public url renders no caption block and no body copy link" do
    session = visual_session(:announcement)
    session.define_singleton_method(:caption) { nil }
    html = render_inline(RecordingStudioShareable::VisualShare::Component.new(session: session)).to_html
    fragment = Nokogiri::HTML.fragment(html)

    assert_nil fragment.at_css("textarea#shareable-caption")
    refute_includes fragment.text, "Caption"
    assert_nil fragment.at_css("[aria-label='Copy link']")
    assert_nil fragment.at_css("[aria-label='Copy caption']")
  end

  private

  def visual_session(share)
    RecordingStudioShareable::ShareSession.for(
      @coverage,
      share: share,
      format: :story,
      context: { press_kit: @press_kit }
    )
  end
end
