# frozen_string_literal: true

require "test_helper"

class ComposeIntentTest < Minitest::Test
  URL = "https://public.example/coverage/1"
  CAPTION = "Night session & photos"

  def test_x_intent_accepts_caption_url_or_both
    both = intent(share_key: :x, url: URL, caption: CAPTION)
    caption_only = intent(share_key: :note, icon: "x", caption: CAPTION)
    url_only = intent(share_key: :x, url: URL)

    assert_equal "Post on X", both.label
    assert_includes both.href, "https://x.com/intent/tweet?"
    assert_includes both.href, "text=#{encoded(CAPTION)}"
    assert_includes both.href, "url=#{encoded(URL)}"
    assert_includes caption_only.href, "text=#{encoded(CAPTION)}"
    refute_includes caption_only.href, "url="
    assert_includes url_only.href, "url=#{encoded(URL)}"
    refute_includes url_only.href, "text="
  end

  def test_url_networks_hide_without_a_public_url
    assert_nil intent(share_key: :linkedin, caption: CAPTION)
    assert_nil intent(share_key: :facebook, caption: CAPTION)
    assert_nil intent(share_key: :announcement, icon: "pinterest", caption: CAPTION)
    assert_nil intent(share_key: :coverage, icon: "instagram", url: URL, caption: CAPTION)
  end

  def test_pinterest_and_email_use_the_caption
    pin = intent(share_key: :announcement, icon: "pinterest", url: URL, caption: CAPTION)
    email = intent(share_key: :mail, icon: "envelope", url: URL, caption: CAPTION)

    assert_equal "Pin on Pinterest", pin.label
    assert_includes pin.href, "https://pinterest.com/pin/create/button/?"
    assert_includes pin.href, "description=#{encoded(CAPTION)}"
    assert_equal "Share by email", email.label
    refute_predicate email, :external?
    assert_includes email.href, "mailto:?"
    assert_includes email.href, "subject=#{encoded(CAPTION)}"
  end

  private

  def intent(share_key:, icon: nil, url: nil, caption: nil)
    RecordingStudioShareable::ComposeIntent.for(
      share_key: share_key,
      icon: icon,
      url: url,
      caption: caption
    )
  end

  def encoded(value)
    URI.encode_www_form_component(value)
  end
end
