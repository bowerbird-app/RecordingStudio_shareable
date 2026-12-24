# frozen_string_literal: true

require "test_helper"
require "ferrum"
require "net/http"
require "socket"
require "uri"

class VisualSharePreviewBrowserTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  setup do
    skip "Chromium is not available" unless chromium_available?

    CoverageShareDemo.ensure!
    admin = User.find_or_create_by!(email: "admin@admin.com")
    admin.update!(password: "Password", password_confirmation: "Password")
    @port = unused_port
    @server_pid = spawn_server
    wait_for_server
    @browser = Ferrum::Browser.new(
      browser_path: RecordingStudioShareable.configuration.browser_path,
      timeout: 20,
      headless: true,
      window_size: [1280, 900]
    )
    @page = @browser.create_page
    @requests = []
    @page.on(:request) { |request| @requests << request.url }
  end

  teardown do
    @browser&.quit
    stop_server
  end

  test "opening and switching formats loads html preview and skips jpeg until download" do
    sign_in
    @page.go_to(app_url("/coverage"))
    @page.at_css("[data-shareable-sheet-url]").click
    wait_for("iframe[data-recording-studio-shareable--share-target='previewFrame']")
    wait_until { preview_request_count >= 1 }
    wait_until { preview_frame_visible? }

    sandbox = @page.evaluate(<<~JS)
      return document.querySelector("iframe[data-recording-studio-shareable--share-target='previewFrame']")?.getAttribute("sandbox")
    JS
    assert_equal "allow-scripts", sandbox
    refute_includes sandbox.to_s, "allow-same-origin"
    assert_nil @page.at_css("[data-recording-studio-shareable--share-target='previewImage']")
    assert_nil @page.at_css("[data-recording-studio-shareable--share-target='previewSkeleton']")
    assert_equal 1, preview_request_count
    refute @requests.any? { |url| url.include?("/recording_studio_shareable/images") }

    wait_for_preview_fit
    story_box = preview_box
    assert_operator story_box["width"].to_f, :>, 0
    assert_in_delta story_box["width"].to_f / story_box["height"].to_f, 1080.0 / 1920.0, 0.05

    @requests.clear
    square = @page.at_css("a[aria-label='Square'], button[aria-label='Square']")
    square.click
    wait_for("iframe[width='1080'][height='1080']")
    wait_until { preview_request_count >= 1 }
    wait_until { preview_frame_visible? }
    wait_for_preview_fit
    square_box = preview_box
    assert_in_delta square_box["width"].to_f / square_box["height"].to_f, 1.0, 0.05
    assert_equal 1, preview_request_count
    refute @requests.any? { |url| url.include?("/recording_studio_shareable/images") }

    delay_image_fetch
    @page.at_css("[aria-label='Download image']").click
    wait_for("[data-recording-studio-shareable--share-target='downloadLoading']:not([hidden])")
    loading = @page.at_css("[data-recording-studio-shareable--share-target='downloadLoading']")
    assert_equal "true", loading.attribute("aria-busy")
    assert loading.at_css(".fp-spinner")
    wait_until { @requests.any? { |url| url.include?("/recording_studio_shareable/images/download") } }
    assert_equal 1, @requests.count { |url| url.include?("/recording_studio_shareable/images/download") }
    wait_until { @page.at_css("[aria-label='Download image']") }

    @page.at_css("[aria-label='Copy image']").click
    wait_for("[data-recording-studio-shareable--share-target='copyLoading']:not([hidden])")
    copy_loading = @page.at_css("[data-recording-studio-shareable--share-target='copyLoading']")
    assert_equal "true", copy_loading.attribute("aria-busy")
    assert copy_loading.at_css(".fp-spinner")
  end

  test "header copy link copies the public url" do
    sign_in
    @browser.command(
      "Browser.grantPermissions",
      origin: "http://127.0.0.1:#{@port}",
      permissions: [ "clipboardReadWrite", "clipboardSanitizedWrite" ]
    )
    @page.go_to(app_url("/coverage"))
    @page.at_css("[data-shareable-sheet-url]").click
    wait_for(".fp-modal__header-actions [aria-label='Copy link']")
    labelledby = @page.at_css("[role='dialog']").attribute("aria-labelledby")
    assert_equal "Share", @page.at_css("##{labelledby}").text.strip
    refute @page.at_css(".flat-pack-modal__body [aria-label='Copy link']")

    expected = @page.evaluate(<<~JS)
      return document.querySelector(".fp-modal__header-actions [data-flat-pack--clipboard-text-value]")
        ?.getAttribute("data-flat-pack--clipboard-text-value")
    JS
    @page.execute(<<~JS)
      window.__copiedShareUrl = null
      navigator.clipboard.writeText = async (text) => { window.__copiedShareUrl = text }
    JS
    @page.at_css(".fp-modal__header-actions [aria-label='Copy link']").click
    wait_until { @page.at_css(".fp-modal__header-actions [data-fp-clipboard-state='copied']") }
    assert_equal expected, @page.evaluate("return window.__copiedShareUrl")
  end

  test "clicking a social switcher button selects that share" do
    sign_in
    @page.go_to(app_url("/coverage"))
    @page.at_css("[data-shareable-sheet-url]").click
    wait_for("a[aria-label='Pinterest'][aria-current='page']")
    wait_for("iframe[data-recording-studio-shareable--share-target='previewFrame']")

    instagram = @page.at_css("a[aria-label='Instagram']")
    assert instagram
    instagram.click
    wait_for("a[aria-label='Instagram'][aria-current='page']")
    wait_until { preview_frame_visible? }

    current = @page.at_css("a[aria-label='Instagram']")
    assert_equal "page", current.attribute("aria-current")
    pinterest = @page.at_css("a[aria-label='Pinterest']")
    refute_equal "page", pinterest.attribute("aria-current")
    assert_equal "Instagram", current.attribute("title")
    refute_includes current.text.to_s, "Instagram"
  end

  test "share click opens the modal skeleton before the sheet arrives" do

    sign_in
    @page.go_to(app_url("/coverage"))
    hold_sheet_fetch
    @page.at_css("[data-shareable-sheet-url]").click

    wait_until { modal_open? }
    skeleton = @page.at_css("[data-recording-studio-shareable--share-target='sheetSkeleton']")
    assert skeleton
    refute_equal "true", skeleton.attribute("hidden")
    assert_nil @page.at_css("iframe[data-recording-studio-shareable--share-target='previewFrame']")

    release_sheet_fetch
    wait_for("iframe[data-recording-studio-shareable--share-target='previewFrame']")
    wait_until { modal_open? }
    assert_nil @page.at_css("[data-recording-studio-shareable--share-target='sheetSkeleton']")
  end

  test "sheet failure replaces the skeleton with retry" do
    sign_in
    @page.go_to(app_url("/coverage"))
    fail_sheet_fetch
    @page.at_css("[data-shareable-sheet-url]").click

    wait_until { modal_open? }
    wait_for("[data-recording-studio-shareable--share-target='previewStatus']:not([hidden])")
    status = @page.at_css("[data-recording-studio-shareable--share-target='previewStatus']")
    retry_button = @page.at_css("[data-recording-studio-shareable--share-target='previewRetry']:not([hidden])")
    skeleton = @page.at_css("[data-recording-studio-shareable--share-target='sheetSkeleton']")
    assert_equal "This image could not be loaded.", status.text
    assert retry_button
    assert_equal "Try again", retry_button.text.strip
    assert skeleton
    assert skeleton.attribute("hidden")
  end

  test "preview 403 and 503 show the retry error without a second preview fetch" do
    sign_in
    @preview_fail_status = 403
    fail_requests_matching("/recording_studio_shareable/preview") { @preview_fail_status }
    [403, 503].each do |status|
      @preview_fail_status = status
      @requests.clear
      @page.go_to(app_url("/coverage"))
      @page.at_css("[data-shareable-sheet-url]").click
      wait_until(timeout: 8) { preview_error_visible? }
      message = @page.at_css("[data-recording-studio-shareable--share-target='previewStatus']")
      retry_button = @page.at_css("[data-recording-studio-shareable--share-target='previewRetry']:not([hidden])")
      assert_equal "This image could not be loaded.", message.text
      assert_equal "Try again", retry_button.text.strip
      assert_equal 1, preview_request_count
    end
  end

  private

  def sign_in
    @page.go_to(app_url("/users/sign_in"))
    @page.at_css("button[type='submit'], input[type='submit']").click
    wait_until { @page.url.exclude?("/users/sign_in") }
  end

  def preview_request_count
    @requests.count { |url| url.include?("/recording_studio_shareable/preview") }
  end

  def preview_frame_visible?
    @page.evaluate(<<~JS)
      const frame = document.querySelector("iframe[data-recording-studio-shareable--share-target='previewFrame']")
      return Boolean(frame && !frame.hidden)
    JS
  end

  def preview_error_visible?
    @page.evaluate(<<~JS)
      const status = document.querySelector("[data-recording-studio-shareable--share-target='previewStatus']")
      const retry = document.querySelector("[data-recording-studio-shareable--share-target='previewRetry']")
      return Boolean(status && retry && !status.hidden && !retry.hidden)
    JS
  end

  def modal_open?
    @page.evaluate(<<~JS)
      const modal = document.getElementById("shareable-sheet")
      return Boolean(modal && modal.classList.contains("flex") && modal.getAttribute("aria-hidden") === "false")
    JS
  end

  def hold_sheet_fetch
    @page.evaluate(<<~JS)
      const original = window.fetch.bind(window)
      window.fetch = (input, init) => {
        const url = String(input)
        if (url.includes("/recording_studio_shareable/sheet")) {
          return new Promise((resolve) => {
            window.__releaseShareableSheet = () => resolve(original(input, init))
          })
        }
        return original(input, init)
      }
    JS
  end

  def release_sheet_fetch
    @page.evaluate("window.__releaseShareableSheet && window.__releaseShareableSheet()")
  end

  def fail_sheet_fetch
    @page.evaluate(<<~JS)
      const original = window.fetch.bind(window)
      window.fetch = (input, init) => {
        const url = String(input)
        if (url.includes("/recording_studio_shareable/sheet")) {
          return Promise.resolve(new Response("", { status: 500 }))
        }
        return original(input, init)
      }
    JS
  end

  def fail_requests_matching(fragment, status: nil, &status_block)
    @page.network.intercept
    @page.on(:request) do |request|
      code = status || status_block&.call
      if code && request.url.include?(fragment)
        request.respond(responseCode: code, body: "")
      else
        request.continue
      end
    end
  end

  def delay_image_fetch
    @page.evaluate(<<~JS)
      const original = window.fetch.bind(window)
      window.fetch = (input, init) => {
        const url = String(input)
        if (url.includes("/recording_studio_shareable/images")) {
          return new Promise((resolve) => setTimeout(() => resolve(original(input, init)), 1200))
        }
        return original(input, init)
      }
    JS
  end

  def wait_for_preview_fit
    wait_until do
      box = preview_box
      box["width"].to_f.positive? && box["height"].to_f.positive? &&
        box["scroll_width"].to_f <= box["client_width"].to_f + 1
    end
  end

  def preview_box
    @page.evaluate(<<~JS)
      const stage = document.querySelector("[data-recording-studio-shareable--share-target='previewStage']")
      const rect = stage.getBoundingClientRect()
      return {
        width: rect.width,
        height: rect.height,
        client_width: stage.clientWidth,
        scroll_width: stage.scrollWidth
      }
    JS
  end

  def wait_for(selector)
    wait_until { @page.at_css(selector) }
  end

  def wait_until(timeout: 15)
    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + timeout
    loop do
      begin
        result = yield
        return result if result
      rescue Ferrum::NodeNotFoundError
        result = nil
      end
      raise "timed out waiting for browser condition" if Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline

      sleep 0.1
    end
  end

  def spawn_server
    spawn(
      dummy_bundle_env,
      "bundle", "exec", "rails", "server", "-e", "test", "-p", @port.to_s, "-b", "127.0.0.1",
      chdir: Rails.root.to_s,
      out: File::NULL,
      err: File::NULL
    )
  end

  def wait_for_server
    wait_until(timeout: 30) do
      TCPSocket.new("127.0.0.1", @port).close
      true
    rescue Errno::ECONNREFUSED, Errno::EHOSTUNREACH
      false
    end
    wait_until(timeout: 30) do
      response = Net::HTTP.get_response(URI(app_url("/up")))
      response.is_a?(Net::HTTPSuccess)
    rescue Errno::ECONNREFUSED, Errno::EHOSTUNREACH
      false
    end
  end

  def stop_server
    return unless @server_pid

    Process.kill("TERM", @server_pid)
    Process.wait(@server_pid)
  rescue Errno::ESRCH, Errno::ECHILD
    nil
  end

  def unused_port
    server = TCPServer.new("127.0.0.1", 0)
    port = server.addr[1]
    server.close
    port
  end

  def dummy_bundle_env
    {
      "BUNDLE_GEMFILE" => Rails.root.join("Gemfile").to_s,
      "RAILS_ENV" => "test"
    }
  end

  def app_url(path)
    "http://127.0.0.1:#{@port}#{path}"
  end

  def chromium_available?
    path = RecordingStudioShareable.configuration.browser_path
    File.executable?(path.to_s) || system("which google-chrome >/dev/null 2>&1")
  end
end
