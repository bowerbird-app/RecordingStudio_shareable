# frozen_string_literal: true

require "test_helper"
require "devise/test/integration_helpers"

class VisualShareTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers

  setup do
    @user = User.find_or_create_by!(email: "visual-share@example.com") do |user|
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
  end

  teardown do
    Rails.cache = @original_cache
  end

  test "coverage page keeps a lazy shared modal and visual share controls" do
    get coverage_path

    assert_response :success
    assert_select "[data-shareable-sheet-url]"
    assert_select "#shareable-sheet[data-controller~='flat-pack--modal']"
    refute_select "#shareable-sheet turbo-frame"
    refute_select "#shareable-sheet .fp-modal--split"
    assert_includes response.body, "@hotwired/turbo-rails"
    refute_select "#shareable-sheet img[alt*='Story']"
    refute_includes response.body, "Preparing share"
    assert_select "#shareable-sheet [data-recording-studio-shareable--share-target='sheetSkeleton'][aria-busy='true']"
    assert_select "#shareable-sheet [data-recording-studio-shareable--share-target='sheetSkeleton'] [role='status']",
                  minimum: 4
    assert_select "#shareable-sheet [data-recording-studio-shareable--share-target='previewStatus'][hidden]",
                  text: "This image could not be loaded."
    assert_select "#shareable-sheet [data-recording-studio-shareable--share-target='previewRetry'][hidden] button",
                  text: "Try again"
  end

  test "coverage list shares one lazy modal across rows" do
    get coverage_index_path

    assert_response :success
    assert_select "[data-shareable-sheet-url]", count: 2
    assert_select "#shareable-sheet", count: 1
  end

  test "sheet for an artwork share renders download caption and copy actions" do
    session = RecordingStudioShareable::ShareSession.for(
      @coverage,
      share: :announcement,
      format: :story,
      context: { press_kit: @press_kit }
    )

    get recording_studio_shareable.sheet_path(token: session.token)

    assert_response :success
    assert_select "[aria-label='Download image']"
    assert_select "[aria-label='Copy image']"
    assert_select "[aria-label='Copy caption']"
    assert_select ".fp-modal__header-actions [aria-label='Copy link']"
    refute_select ".flat-pack-modal__body [aria-label='Copy link']"
    refute_select "[aria-label='Copy @bowerbirdstudio']"
    refute_select ".flat-pack-modal__body p", text: /press\.example/
    assert_select ".fp-modal--split[data-aside-position='right'][data-aside-width='half']"
    refute_select ".flat-pack-modal__aside img"
    assert_visual_preview_loading_state(format: :story)
    assert_select ".flat-pack-modal__aside button[aria-busy='true'][hidden]", minimum: 2
    assert_select ".flat-pack-modal__aside .fp-spinner", minimum: 2
    refute_select ".flat-pack-modal__aside", text: /1080 × 1920/
    refute_select ".flat-pack-modal__aside", text: "Preparing image…"
    assert_select ".flat-pack-modal__aside [aria-label='Download image'][data-turbo='false']"
    assert_select ".flat-pack-modal__aside [aria-label='Copy image']"
    refute_select ".flat-pack-modal__aside [aria-label='Download image'].w-full"
    refute_select ".flat-pack-modal__aside [aria-label='Copy image'].w-full"
    assert_select ".flat-pack-modal__aside .justify-center [aria-label='Download image']"
    assert_select ".flat-pack-modal__aside .justify-center [aria-label='Copy image']"
    assert_below_md_icon_only_action(
      ".flat-pack-modal__aside [aria-label='Download image']",
      label: "Download image"
    )
    assert_below_md_icon_only_action(
      ".flat-pack-modal__aside [aria-label='Copy image']",
      label: "Copy image"
    )
    assert_below_md_icon_only_action(
      ".flat-pack-modal__aside [data-recording-studio-shareable--share-target='downloadLoading']",
      label: "Loading"
    )
    assert_below_md_icon_only_action(
      ".flat-pack-modal__aside [data-recording-studio-shareable--share-target='copyLoading']",
      label: "Loading"
    )
    assert_select ".flat-pack-modal__aside [aria-pressed='true'][aria-label='Story']"
    assert_icon_only_format_switcher(%i[story square])
    assert_select ".flat-pack-modal__body [aria-label='Download image']", count: 0
    assert_select ".flat-pack-modal__body [aria-label='Copy image']", count: 0
    assert_select ".flat-pack-modal__body [data-controller='flat-pack--toasts-region']"
    assert_select ".flat-pack-modal__body textarea#shareable-caption"
    assert_select ".flat-pack-modal__body [aria-label='Copy caption']"
    assert_select ".flat-pack-modal__body [aria-label='Pin on Pinterest']"
    assert_select "a.fp-button-current[aria-current='page'][aria-label='Pinterest']"
    assert_select "[data-controller='flat-pack--overflow-row']"
    assert_select "a[data-shareable-sheet-url]", minimum: 6
    assert_select "a[data-shareable-preview-width='1080'][data-shareable-preview-height='1920'][aria-label='Story']"
    assert_select "a[data-shareable-preview-width='1080'][data-shareable-preview-height='1080'][aria-label='Square']"
    refute_select "a[data-fp-nav='replace']"
    assert_icon_only_share_switcher(
      "LinkedIn" => "#0A66C2",
      "Instagram" => "linearGradient",
      "X" => "currentColor",
      "Facebook" => "#0866FF",
      "Pinterest" => "#E60023"
    )
    assert_select "[aria-label='Pin on Pinterest'][target='_blank'][rel='noopener noreferrer']"
    assert_select "[aria-label='Pin on Pinterest'].fp-control-size-md"
    assert_select "[aria-label='Copy caption'].fp-control-size-md"
    assert_select ".fp-modal__header-actions [aria-label='Copy link'][data-fp-style='ghost'].fp-control-size-md"
    assert_select ".fp-modal__header-actions .fp-button-group--outlined"
    assert_select ".fp-modal__header-actions .fp-button-group-menu[data-collapse-at='768']"
    assert_select ".fp-modal__header-actions .fp-button-group-menu__panel button.fp-menu-row.fp-copy-button[aria-label='Copy link']"
    refute_select ".fp-control-size-sm"
    refute_select "[role='tooltip']"
    refute_select "[data-flat-pack--tooltip-placement-value]"
    assert_select "a[aria-label='Story'][title='Story']"
    assert_select "a[aria-label='Square'][title='Square']"
    assert_select "p", text: "Caption"
    assert_select "textarea#shareable-caption[name='caption']", text: session.caption
    refute_select "textarea#shareable-caption[readonly]"
    assert_select "[data-flat-pack--clipboard-target-value='shareable-caption'] [aria-label='Copy caption']"
    assert_select "[aria-label='Copy link']", count: 2
    labelledby = css_select("[role='dialog']").first["aria-labelledby"]
    assert_equal "shareable-sheet-title", labelledby
    assert_equal "Share", css_select("##{labelledby}").first.text.strip
    assert_operator response.body.index('aria-label="Copy link"'), :<, response.body.index('id="shareable-caption"')
    assert_operator response.body.index('aria-label="Copy caption"'), :<, response.body.index('aria-label="Pin on Pinterest"')
    refute_select ".flat-pack-modal__body [aria-label='Copy link']"
    refute_select "p", text: "Share directly"
    refute_select "[aria-label='Share on LinkedIn']"
    refute_select "[aria-label='Share on X']"
    refute_select "[aria-label='Post on X']"
    refute_select "[aria-label='Download JPEG']"
  end

  test "instagram artwork sheet omits link destinations when no public url exists" do
    session = RecordingStudioShareable::ShareSession.for(
      @coverage,
      share: :coverage,
      format: :story,
      context: { press_kit: @press_kit }
    )

    get recording_studio_shareable.sheet_path(token: session.token)

    assert_response :success
    assert_nil session.url
    assert_select ".fp-modal--split[data-aside-position='right'][data-aside-width='half']"
    assert_select ".flat-pack-modal__aside [data-recording-studio-shareable--share-target='preview']"
    assert_select ".flat-pack-modal__body p", text: "Caption"
    assert_select ".flat-pack-modal__body textarea#shareable-caption[name='caption']", text: session.caption
    assert_select ".flat-pack-modal__body [aria-label='Copy caption'].fp-control-size-md"
    refute_select ".flat-pack-modal__body [aria-label='Copy link']"
    refute_select ".flat-pack-modal__body [aria-label='Post on X']"
    refute_select ".flat-pack-modal__body [aria-label='Pin on Pinterest']"
    assert_operator response.body.index('id="shareable-caption"'), :<, response.body.index('aria-label="Copy caption"')
    refute_select "p", text: "Share directly"
    refute_select "[aria-label='Share on LinkedIn']"
    refute_select "[aria-label='Copy link']"
    refute_select ".fp-modal__header-actions"
    refute_select "[aria-label='Copy @bowerbirdstudio']"
    refute_select "[aria-label='Copy @nightowlpress']"
    refute_select "[aria-label='Post on X']"
    refute_select "[aria-label='Pin on Pinterest']"
    refute_select "[aria-label='Share on LinkedIn']"
    refute_select "[aria-label='Share on Facebook']"
    refute_select "[aria-label='Share by email']"
  end

  test "x artwork sheet shows Post on X with the current caption and public url" do
    session = RecordingStudioShareable::ShareSession.for(
      @coverage,
      share: :x,
      format: :story,
      context: { press_kit: @press_kit }
    )

    get recording_studio_shareable.sheet_path(token: session.token)

    assert_response :success
    assert_select "a.fp-button-current[aria-current='page'][aria-label='X']"
    assert_select ".fp-modal__header-actions [aria-label='Copy link']"
    refute_select ".flat-pack-modal__body [aria-label='Copy link']"
    assert_select "[aria-label='Copy caption']"
    assert_select "[aria-label='Post on X'][target='_blank'][rel='noopener noreferrer']" do |buttons|
      href = buttons.first["href"]
      assert_includes href, "https://x.com/intent/tweet?"
      assert_includes href, "text=#{URI.encode_www_form_component(session.caption)}"
      assert_includes href, "url=#{URI.encode_www_form_component(session.url)}"
    end
    assert_select "textarea#shareable-caption[data-action*='syncCompose']"
    assert_operator response.body.index('aria-label="Copy caption"'), :<, response.body.index('aria-label="Post on X"')
  end

  test "clicking a named share switcher loads that share as current" do
    session = RecordingStudioShareable::ShareSession.for(
      @coverage,
      share: :announcement,
      format: :story,
      context: { press_kit: @press_kit }
    )

    get recording_studio_shareable.sheet_path(token: session.token)

    assert_response :success
    instagram = css_select("a[aria-label='Instagram'][data-shareable-sheet-url]").first
    assert instagram
    refute_equal "page", instagram["aria-current"]

    get instagram["href"]

    assert_response :success
    assert_select "a.fp-button-current[aria-current='page'][aria-label='Instagram']"
    refute_select "a.fp-button-current[aria-current='page'][aria-label='Pinterest']"
    assert_select "[aria-label='Download image']"
    assert_select "textarea#shareable-caption"
  end

  test "instagram format switcher is icon-only with aspect icons labels and titles" do
    session = RecordingStudioShareable::ShareSession.for(
      @coverage,
      share: :coverage,
      format: :story,
      context: { press_kit: @press_kit }
    )

    get recording_studio_shareable.sheet_path(token: session.token)

    assert_response :success
    assert_icon_only_format_switcher(%i[story portrait square landscape])
    refute_select "[role='tooltip']"
    refute_select "[data-flat-pack--tooltip-placement-value]"
  end

  test "visual preview iframe matches each format and keeps error retry separate" do
    {
      story: "1080 / 1920",
      portrait: "1080 / 1350",
      square: "1080 / 1080",
      landscape: "1200 / 630"
    }.each do |format, aspect_ratio|
      session = RecordingStudioShareable::ShareSession.for(
        @coverage,
        share: :coverage,
        format: format,
        context: { press_kit: @press_kit }
      )

      get recording_studio_shareable.sheet_path(token: session.token)

      assert_response :success
      assert_visual_preview_loading_state(format: format, aspect_ratio: aspect_ratio)
    end
  end

  test "article sheet keeps the simple link share ui" do
    session = RecordingStudioShareable::ShareSession.for(@coverage, share: :article)

    get recording_studio_shareable.sheet_path(token: session.token)

    assert_response :success
    assert_select "button[aria-label='Copy link']"
    refute_select ".fp-modal__header-actions"
    assert_select "[aria-label='Share on LinkedIn'] svg"
    refute_select ".fp-modal--split"
    refute_select ".flat-pack-modal__aside"
    refute_select "[aria-label='Download image']"
    refute_select "[aria-label='Download JPEG']"
    refute_select "[data-recording-studio-shareable--share-target='previewSkeleton']"
    refute_select "[data-recording-studio-shareable--share-target='previewImage']"
    refute_select "[data-recording-studio-shareable--share-target='previewFrame']"
    refute_select "iframe"
  end

  test "preview endpoint returns private artwork html and skips jpeg rendering" do
    session = RecordingStudioShareable::ShareSession.for(
      @coverage,
      share: :announcement,
      format: :story,
      context: { press_kit: @press_kit }
    )
    original_renderer = RecordingStudioShareable.configuration.image_renderer
    RecordingStudioShareable.configuration.image_renderer = lambda do |**|
      raise "JPEG renderer should not run for HTML preview"
    end

    get recording_studio_shareable.preview_path(token: session.token)

    assert_response :success
    assert_equal "text/html", response.media_type
    assert_includes response.body, "<!DOCTYPE html>"
    assert_includes response.body, @coverage.title
    assert_includes response.body, "width: 1080px"
    assert_includes response.body, "window.__shareableReady"
    refute_equal "image/jpeg", response.media_type
    cache_control = response.headers["Cache-Control"].to_s
    assert_includes cache_control, "private"
    assert_includes cache_control, "max-age=#{RecordingStudioShareable.configuration.image_cache_ttl.to_i}"
    refute_includes cache_control, "public"
    assert_match(/\A"[0-9a-f]{64}"\z/, response.headers["ETag"].to_s)
    assert_equal "SAMEORIGIN", response.headers["X-Frame-Options"]
  ensure
    RecordingStudioShareable.configuration.image_renderer = original_renderer
  end

  test "preview endpoint redirects a signed-out visitor" do
    session = RecordingStudioShareable::ShareSession.for(
      @coverage,
      share: :announcement,
      format: :story,
      context: { press_kit: @press_kit }
    )
    sign_out @user

    get recording_studio_shareable.preview_path(token: session.token)

    assert_redirected_to "/users/sign_in"
  end

  test "preview endpoint rejects a tampered token, a link share, and revoked context" do
    visual = RecordingStudioShareable::ShareSession.for(
      @coverage,
      share: :announcement,
      format: :story,
      context: { press_kit: @press_kit }
    )
    article = RecordingStudioShareable::ShareSession.for(@coverage, share: :article)

    get recording_studio_shareable.preview_path(token: "not-a-token")
    assert_response :forbidden

    get recording_studio_shareable.preview_path(token: article.token)
    assert_response :forbidden

    payload = visual.token_payload
    payload["context"]["press_kit"]["version"] = "stale"
    get recording_studio_shareable.preview_path(token: RecordingStudioShareable::ShareToken.generate(payload))
    assert_response :forbidden
  end

  test "jpeg endpoint returns a cached image and rejects a tampered token" do
    session = RecordingStudioShareable::ShareSession.for(
      @coverage,
      share: :announcement,
      format: :square,
      context: { press_kit: @press_kit }
    )

    get recording_studio_shareable.image_path(token: session.token)

    assert_response :success
    assert_equal "image/jpeg", response.media_type
    size = RecordingStudioShareable::JpegInfo.dimensions(response.body)
    assert_equal({ width: 1080, height: 1080 }, size)
    assert_private_jpeg_cache_headers

    get recording_studio_shareable.image_path(token: session.token)
    assert_response :success

    get recording_studio_shareable.image_path(token: "not-a-token")
    assert_response :forbidden
  end

  test "revoked context is rejected" do
    session = RecordingStudioShareable::ShareSession.for(
      @coverage,
      share: :announcement,
      format: :story,
      context: { press_kit: @press_kit }
    )
    payload = session.token_payload
    payload["context"]["press_kit"]["version"] = "stale"
    token = RecordingStudioShareable::ShareToken.generate(payload)

    get recording_studio_shareable.image_path(token: token)

    assert_response :forbidden
  end

  test "legacy press page still renders the simple share modal" do
    PageShareDemo.ensure!
    get press_path

    assert_response :success
    assert_select "#share-page[role='dialog'], #share-page [role='dialog']"
    assert_select "button[aria-label='Copy link']"
    refute_select "[aria-label='Download image']"
    refute_select "[aria-label='Download JPEG']"
    refute_select "[data-recording-studio-shareable--share-target='previewSkeleton']"
    refute_select "[data-recording-studio-shareable--share-target='previewFrame']"
  end

  private

  def assert_visual_preview_loading_state(format:, aspect_ratio: nil)
    preset = RecordingStudioShareable::Format.fetch(format)
    aspect_ratio ||= preset.aspect_ratio
    preview = ".flat-pack-modal__aside [data-recording-studio-shareable--share-target='preview']"
    stage = ".flat-pack-modal__aside [data-recording-studio-shareable--share-target='previewStage']"
    frame = ".flat-pack-modal__aside iframe[data-recording-studio-shareable--share-target='previewFrame']"
    status = ".flat-pack-modal__aside [data-recording-studio-shareable--share-target='previewStatus']"
    retry_button = ".flat-pack-modal__aside [data-recording-studio-shareable--share-target='previewRetry']"

    assert_select "#{preview}[aria-busy='true']"
    refute_select "[data-recording-studio-shareable--share-target='previewSkeleton']"
    refute_select "[data-recording-studio-shareable--share-target='previewImage']"
    refute_select ".flat-pack-modal__aside img"
    assert_select stage
    assert_select stage do |nodes|
      class_list = nodes.first["class"].to_s.split
      style = nodes.first["style"].to_s
      assert_includes class_list, "max-h-[32vh]"
      assert_includes class_list, "md:max-h-[62vh]"
      assert_includes class_list, "max-w-full"
      assert_includes class_list, "overflow-hidden"
      assert_includes class_list, "rounded-xl"
      assert_includes class_list, "shadow-md"
      assert_includes style, "aspect-ratio: #{aspect_ratio}"
      assert_includes style, "height: auto"
      assert_includes style, "width: min(100%, calc(var(--shareable-preview-max-height) * #{preset.width} / #{preset.height}))"
      assert_includes style, "max-height: var(--shareable-preview-max-height)"
    end
    assert_select frame do |nodes|
      iframe = nodes.first
      sandbox = iframe["sandbox"].to_s
      assert_equal "allow-scripts", sandbox
      refute_includes sandbox, "allow-same-origin"
      assert_equal preset.width.to_s, iframe["width"]
      assert_equal preset.height.to_s, iframe["height"]
      assert_equal "-1", iframe["tabindex"]
      assert_nil iframe["src"]
      assert_includes iframe["data-preview-src"].to_s, "/recording_studio_shareable/preview"
      assert_includes iframe["title"].to_s, preset.label
      assert_includes iframe["style"].to_s, "transform-origin: top left"
      assert iframe.key?("hidden")
    end
    assert_select "#{status}[hidden]", text: "This image could not be loaded."
    assert_select "#{retry_button}[hidden]"
    assert_select "#{retry_button} button", text: "Try again"
    refute_select ".flat-pack-modal__aside", text: "Preparing image…"
  end

  def assert_icon_only_share_switcher(color_marks)
    color_marks.each do |label, mark|
      selector = "a[aria-label='#{label}'][title='#{label}'][data-shareable-sheet-url]"

      assert_select selector do |nodes|
        node = nodes.first
        classes = node["class"].to_s.split
        assert_includes classes, "p-[var(--button-icon-only-padding-md)]"
        assert_includes classes, "fp-hit-target"
        refute_includes node.text, label
        svg = node.at_css("svg")
        assert svg, "expected #{label} to render a color brand icon"
        assert_equal "none", svg["fill"]
        assert_includes svg.to_html, mark
      end
    end
  end

  def assert_icon_only_format_switcher(format_keys)
    format_keys.each do |key|
      format = RecordingStudioShareable::Format.fetch(key)
      selector = ".flat-pack-modal__aside a[aria-label='#{format.label}'][title='#{format.label}']"

      assert_select selector do |nodes|
        node = nodes.first
        classes = node["class"].to_s.split
        assert_includes classes, "p-[var(--button-icon-only-padding-md)]"
        assert_includes classes, "fp-hit-target"
        refute_includes node.text, format.label
        svg = node.at_css("svg")
        assert svg, "expected #{format.label} to render an icon"
        icon_path = FlatPack::CustomIcons.fetch("outline", format.icon)[/\sd="([^"]+)"/, 1]
        assert_includes svg.at_css("path")["d"], icon_path
      end
    end
  end

  def assert_below_md_icon_only_action(selector, label:)
    assert_select selector do |nodes|
      node = nodes.first
      classes = node["class"].to_s.split
      assert_includes classes, "max-md:p-[var(--button-icon-only-padding-md)]"
      assert_includes classes, "max-md:min-h-[var(--hit-target-min)]"
      assert_includes classes, "max-md:min-w-[var(--hit-target-min)]"
      assert_includes classes, "md:px-[var(--control-padding-x-md)]"
      assert_includes classes, "md:py-[var(--control-padding-y-md)]"
      assert_includes classes, "md:fp-control-size-md"
      refute_includes classes, "px-[var(--control-padding-x-md)]"
      refute_includes classes, "p-[var(--button-icon-only-padding-md)]"
      refute_includes classes, "fp-hit-target"

      label_span = node.css("span").find { |span| span.text.strip == label }
      assert label_span, "expected #{selector} to keep the #{label.inspect} label"
      assert_includes label_span["class"].to_s.split, "max-md:sr-only"
    end
  end

  def assert_private_jpeg_cache_headers
    cache_control = response.headers["Cache-Control"].to_s
    assert_includes cache_control, "private"
    assert_includes cache_control, "max-age=#{RecordingStudioShareable.configuration.image_cache_ttl.to_i}"
    refute_includes cache_control, "public"
    assert_match(/\A"[0-9a-f]{64}"\z/, response.headers["ETag"].to_s)
  end
end
