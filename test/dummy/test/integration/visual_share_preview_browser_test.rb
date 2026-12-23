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

    iframe = @page.at_css("iframe[data-recording-studio-shareable--share-target='previewFrame']")
    assert_equal "allow-scripts", iframe.attribute("sandbox")
    refute_includes iframe.attribute("sandbox").to_s, "allow-same-origin"
    assert_nil @page.at_css("[data-recording-studio-shareable--share-target='previewImage']")
    assert_nil @page.at_css("[data-recording-studio-shareable--share-target='previewSkeleton']")
    assert @requests.any? { |url| url.include?("/recording_studio_shareable/preview") }
    refute @requests.any? { |url| url.include?("/recording_studio_shareable/images") }

    wait_for_preview_fit
    story_box = preview_box
    assert_operator story_box["width"].to_f, :>, 0
    assert_in_delta story_box["width"].to_f / story_box["height"].to_f, 1080.0 / 1920.0, 0.05

    @requests.clear
    square = @page.at_css("a[aria-label='Square'], button[aria-label='Square']")
    square.click
    wait_for("iframe[width='1080'][height='1080']")
    wait_for_preview_fit
    square_box = preview_box
    assert_in_delta square_box["width"].to_f / square_box["height"].to_f, 1.0, 0.05
    assert @requests.any? { |url| url.include?("/recording_studio_shareable/preview") }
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

  private

  def sign_in
    @page.go_to(app_url("/users/sign_in"))
    @page.at_css("button[type='submit'], input[type='submit']").click
    wait_until { @page.url.exclude?("/users/sign_in") }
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
      result = yield
      return result if result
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
