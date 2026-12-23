# frozen_string_literal: true

require "test_helper"
require "recording_studio_shareable/ferrum_renderer"

class FerrumRendererTest < Minitest::Test
  class FakeRequest
    attr_reader :url, :aborted, :continued

    def initialize(url)
      @url = url
    end

    def abort
      @aborted = true
    end

    def continue
      @continued = true
    end
  end

  class FakeNetwork
    attr_reader :intercepted, :waited
    attr_accessor :idle_delay

    def intercept
      @intercepted = true
    end

    def wait_idle(timeout:)
      @waited = timeout
      sleep idle_delay.to_f if idle_delay.to_f.positive?
    end
  end

  class FakePage
    attr_reader :closed, :viewport, :html, :requests, :network, :evaluations, :hook_ran_before_screenshot

    def initialize(jpeg, hook: :absent, hook_error: nil)
      @jpeg = jpeg
      @hook = hook
      @hook_error = hook_error
      @network = FakeNetwork.new
      @requests = []
      @handlers = []
      @evaluations = []
      @closed = false
      @hook_ran_before_screenshot = false
    end

    def on(_event, &block)
      @handlers << block
    end

    def set_viewport(width:, height:)
      @viewport = [width, height]
    end

    def content=(html)
      @html = html
      [
        FakeRequest.new("https://cdn.example/card.png"),
        FakeRequest.new("file:///etc/passwd")
      ].each do |request|
        @requests << request
        @handlers.each { |handler| handler.call(request) }
      end
    end

    def evaluate(script, timeout: nil)
      @evaluations << { script: script.to_s, timeout: timeout }
      return hook_present? if script.to_s.include?('typeof window.__shareableReady === "function"')
      return run_hook if script.to_s.include?("window.__shareableReady()")

      "ok"
    end

    def screenshot(**)
      @hook_ran_before_screenshot = @evaluations.any? { |item| item[:script].include?("window.__shareableReady()") }
      @jpeg
    end

    def hook_present?
      @hook != :absent
    end

    def run_hook
      raise Ferrum::TimeoutError, "hook timed out" if @hook == :timeout
      raise Ferrum::ScriptTimeoutError if @hook == :script_timeout
      raise @hook_error if @hook_error

      @hook_ran = true
    end

    def close
      @closed = true
    end
  end

  class FakeBrowser
    attr_reader :pages, :quit_count, :dead

    def initialize(jpeg, hook: :absent, hook_error: nil, idle_delay: 0)
      @jpeg = jpeg
      @hook = hook
      @hook_error = hook_error
      @idle_delay = idle_delay
      @pages = []
      @quit_count = 0
      @dead = false
    end

    def create_page
      raise Ferrum::DeadBrowserError if @dead

      page = FakePage.new(@jpeg, hook: @hook, hook_error: @hook_error)
      page.network.idle_delay = @idle_delay
      @pages << page
      page
    end

    def crash!
      @dead = true
    end

    def quit
      @quit_count += 1
    end
  end

  def setup
    require "ferrum"
    @jpeg = RecordingStudioShareable::JpegCanvas.jpeg(width: 1200, height: 630)
    @browsers = []
    RecordingStudioShareable::FerrumRenderer.reset!
    RecordingStudioShareable::FerrumRenderer.browser_factory = lambda { |_path, _timeout|
      browser = FakeBrowser.new(@jpeg)
      @browsers << browser
      browser
    }
  end

  def teardown
    RecordingStudioShareable::FerrumRenderer.browser_factory = nil
    RecordingStudioShareable::FerrumRenderer.reset!
  end

  def test_reuses_one_browser_across_sequential_renders
    renderer = ferrum_renderer
    2.times { renderer.render(html: "<p>card</p>", width: 1200, height: 630, quality: 85) }

    assert_equal 1, @browsers.size
    assert_equal 2, @browsers.first.pages.size
    assert(@browsers.first.pages.all?(&:closed))
    assert_equal 0, @browsers.first.quit_count
  end

  def test_restarts_once_after_a_dead_browser
    renderer = ferrum_renderer
    renderer.render(html: "<p>card</p>", width: 1200, height: 630, quality: 85)
    @browsers.first.crash!

    bytes = renderer.render(html: "<p>card</p>", width: 1200, height: 630, quality: 85)

    assert_equal @jpeg, bytes
    assert_equal 2, @browsers.size
    assert_equal 1, @browsers.first.quit_count
    assert @browsers.last.pages.first.closed
  end

  def test_discards_inherited_browser_after_pid_change
    renderer = ferrum_renderer
    renderer.render(html: "<p>card</p>", width: 1200, height: 630, quality: 85)
    first = @browsers.first

    Process.stub(:pid, Process.pid + 1) do
      renderer.render(html: "<p>card</p>", width: 1200, height: 630, quality: 85)
    end

    assert_equal 2, @browsers.size
    assert_equal 0, first.quit_count
  end

  def test_closes_the_page_when_screenshot_fails
    exploding = Class.new(FakeBrowser) do
      def create_page
        page = super
        page.define_singleton_method(:screenshot) { |**| raise "boom" }
        page
      end
    end
    RecordingStudioShareable::FerrumRenderer.browser_factory = lambda { |_path, _timeout|
      browser = exploding.new(@jpeg)
      @browsers << browser
      browser
    }

    error = assert_raises(RuntimeError) do
      ferrum_renderer.render(html: "<p>card</p>", width: 1200, height: 630, quality: 85)
    end
    assert_equal "boom", error.message
    assert @browsers.first.pages.first.closed
  end

  def test_restricts_file_requests_on_the_warm_page
    ferrum_renderer.render(html: "<p>card</p>", width: 1200, height: 630, quality: 85)
    page = @browsers.first.pages.first
    https_request, file_request = page.requests

    assert page.network.intercepted
    assert https_request.continued
    assert file_request.aborted
  end

  def test_artwork_ready_hook_runs_after_fonts_and_images_and_before_screenshot
    use_hook_browser(:present)
    ferrum_renderer.render(html: "<script>window.__shareableReady=function(){}</script>", width: 1200, height: 630,
                           quality: 85)
    page = @browsers.first.pages.first
    scripts = page.evaluations.map { |item| item[:script] }
    fonts_at = scripts.index { |script| script.include?("document.fonts") }
    images_at = scripts.index { |script| script.include?("document.images") }
    hook_at = scripts.index { |script| script.include?("window.__shareableReady()") }

    assert_operator fonts_at, :<, images_at
    assert_operator images_at, :<, hook_at
    assert page.hook_ran_before_screenshot
  end

  def test_artwork_ready_hook_is_skipped_when_absent
    ferrum_renderer.render(html: "<p>card</p>", width: 1200, height: 630, quality: 85)
    page = @browsers.first.pages.first
    scripts = page.evaluations.map { |item| item[:script] }

    assert(scripts.any? { |script| script.include?('typeof window.__shareableReady === "function"') })
    refute(scripts.any? { |script| script.include?("window.__shareableReady()") })
    refute page.hook_ran_before_screenshot
  end

  def test_artwork_ready_hook_uses_remaining_timeout
    use_hook_browser(:present, idle_delay: 0.2)
    RecordingStudioShareable::FerrumRenderer.new(timeout: 2).render(
      html: "<p>card</p>", width: 1200, height: 630, quality: 85
    )
    hook = @browsers.first.pages.first.evaluations.find { |item| item[:script].include?("window.__shareableReady()") }

    assert hook
    assert_operator hook[:timeout], :<, 2
    assert_operator hook[:timeout], :>, 0
  end

  def test_artwork_ready_hook_timeout_still_screenshots
    use_hook_browser(:timeout)
    bytes = ferrum_renderer.render(html: "<p>card</p>", width: 1200, height: 630, quality: 85)

    assert_equal @jpeg, bytes
    assert @browsers.first.pages.first.closed
  end

  def test_artwork_ready_hook_error_still_screenshots
    use_hook_browser(:present, hook_error: RuntimeError.new("hook failed"))
    bytes = ferrum_renderer.render(html: "<p>card</p>", width: 1200, height: 630, quality: 85)

    assert_equal @jpeg, bytes
    assert @browsers.first.pages.first.closed
  end

  def test_real_chromium_runs_the_artwork_ready_hook
    skip "Chromium is not available" unless chromium_available?

    RecordingStudioShareable::FerrumRenderer.browser_factory = nil
    RecordingStudioShareable::FerrumRenderer.reset!
    format = RecordingStudioShareable::Format.fetch(:landscape)
    html = RecordingStudioShareable::ArtworkDocument.wrap(<<~HTML, format: format)
      <p id="card">card</p>
      <script>
        window.__shareableReady = function() {
          document.getElementById("card").textContent = "ready"
        }
      </script>
    HTML
    bytes = RecordingStudioShareable::FerrumRenderer.new(timeout: 15).render(
      html: html, width: format.width, height: format.height, quality: 85
    )

    assert bytes.start_with?("\xFF\xD8".b)
  ensure
    RecordingStudioShareable::FerrumRenderer.shutdown!
  end

  def test_real_chromium_reuses_the_warm_browser
    skip "Chromium is not available" unless chromium_available?

    RecordingStudioShareable::FerrumRenderer.browser_factory = nil
    RecordingStudioShareable::FerrumRenderer.reset!
    format = RecordingStudioShareable::Format.fetch(:landscape)
    html = RecordingStudioShareable::ArtworkDocument.wrap("<p>card</p>", format: format)
    renderer = RecordingStudioShareable::FerrumRenderer.new(
      browser_path: RecordingStudioShareable.configuration.browser_path,
      timeout: 15
    )

    first = renderer.render(html: html, width: format.width, height: format.height, quality: 85)
    browser = RecordingStudioShareable::FerrumRenderer.current_browser
    second = renderer.render(html: html, width: format.width, height: format.height, quality: 85)

    assert_equal browser, RecordingStudioShareable::FerrumRenderer.current_browser
    assert first.start_with?("\xFF\xD8".b)
    assert second.start_with?("\xFF\xD8".b)
  ensure
    RecordingStudioShareable::FerrumRenderer.shutdown!
  end

  private

  def ferrum_renderer
    RecordingStudioShareable::FerrumRenderer.new(timeout: 15)
  end

  def use_hook_browser(hook, hook_error: nil, idle_delay: 0)
    RecordingStudioShareable::FerrumRenderer.reset!
    RecordingStudioShareable::FerrumRenderer.browser_factory = lambda { |_path, _timeout|
      browser = FakeBrowser.new(@jpeg, hook: hook, hook_error: hook_error, idle_delay: idle_delay)
      @browsers << browser
      browser
    }
  end

  def chromium_available?
    path = RecordingStudioShareable.configuration.browser_path
    File.executable?(path.to_s) || system("which google-chrome >/dev/null 2>&1") ||
      system("which google-chrome-stable >/dev/null 2>&1") ||
      system("which chromium >/dev/null 2>&1")
  end
end
