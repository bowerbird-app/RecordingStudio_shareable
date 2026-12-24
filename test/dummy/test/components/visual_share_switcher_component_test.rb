# frozen_string_literal: true

require "test_helper"

class VisualShareSwitcherComponentTest < ActiveSupport::TestCase
  include ViewComponent::TestHelpers

  class Artwork
    def initialize(**); end
  end

  class Probe
    attr_accessor :id, :title, :updated_at

    def initialize
      @id = "probe-1"
      @title = "Night session"
      @updated_at = Time.utc(2026, 12, 2)
    end
  end

  setup do
    @user = User.find_or_create_by!(email: "visual-switcher@example.com") do |user|
      user.password = "Password123!"
      user.password_confirmation = "Password123!"
    end
    Current.actor = @user
    snapshot_shareable_registry!
    Probe.include(
      RecordingStudio::Capabilities::Shareable.to(
        default_share: :note,
        shares: {
          note: {
            label: "Note",
            icon: "megaphone",
            component: Artwork,
            formats: %i[story],
            caption: "Print this"
          },
          card: {
            label: "Card",
            component: Artwork,
            formats: %i[story],
            caption: "Print this"
          },
          social: {
            label: "LinkedIn",
            icon: "linkedin",
            component: Artwork,
            formats: %i[story],
            caption: "Print this"
          }
        }
      )
    )
    @probe = Probe.new
  end

  teardown do
    restore_shareable_registry!
  end

  test "non-brand share icons stay icon-only and skip color brand markup" do
    session = RecordingStudioShareable::ShareSession.for(
      @probe,
      share: :note,
      shares: %i[note card social],
      format: :story
    )

    html = render_inline(RecordingStudioShareable::VisualShare::Component.new(session: session)).to_html
    fragment = Nokogiri::HTML.fragment(html)

    %w[Note Card].each do |label|
      button = fragment.at_css("a[aria-label='#{label}'][title='#{label}']")
      assert button, "expected #{label} switcher"
      classes = button["class"].to_s.split
      assert_includes classes, "p-[var(--button-icon-only-padding-md)]"
      refute_includes button.text, label
      svg = button.at_css("svg")
      assert svg, "expected #{label} to render a monochrome icon"
      refute FlatPack::BrandIcons.color?(label == "Note" ? "megaphone" : "share")
      refute_includes svg.to_html, "#0A66C2"
      refute_includes svg.to_html, "linearGradient"
      markup = svg.to_html
      assert(markup.include?("currentColor") || svg["stroke"] == "currentColor" || svg["fill"] == "currentColor")
    end

    linkedin = fragment.at_css("a[aria-label='LinkedIn'][title='LinkedIn']")
    assert linkedin
    assert_includes linkedin.at_css("svg").to_html, "#0A66C2"
    refute_includes linkedin.text, "LinkedIn"
  end

  private

  def snapshot_shareable_registry!
    configuration = RecordingStudio.configuration
    @original_capabilities = configuration.instance_variable_get(:@capabilities).deep_dup
    @original_capability_options = configuration.instance_variable_get(:@capability_options).deep_dup
  end

  def restore_shareable_registry!
    RecordingStudio.configuration.instance_variable_set(:@capabilities, @original_capabilities)
    RecordingStudio.configuration.instance_variable_set(:@capability_options, @original_capability_options)
  end
end
