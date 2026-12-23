# frozen_string_literal: true

module RecordingStudioShareable
  # Optional headless Chromium adapter. Link-only hosts never load this file's gem.
  class FerrumRenderer
    BLOCKED_SCHEMES = %w[file ftp].freeze

    def initialize(browser_path: nil, timeout: 15)
      @browser_path = browser_path
      @timeout = timeout
    end

    def render(html:, width:, height:, quality:)
      require "ferrum"
      browser = Ferrum::Browser.new(**browser_options(width, height))
      page = browser.create_page
      restrict_network(page)
      page.set_viewport(width: width, height: height)
      page.content = html
      wait_for_assets(page)
      page.screenshot(format: "jpeg", quality: quality, full: false, encoding: :binary)
    ensure
      browser&.quit
    end

    private

    def browser_options(width, height)
      options = {
        timeout: @timeout,
        process_timeout: [@timeout, 30].max,
        headless: true,
        window_size: [width, height],
        browser_options: { "no-sandbox": nil, "disable-gpu": nil }
      }
      path = @browser_path.presence || configuration_browser_path
      options[:browser_path] = path if path.present?
      options
    end

    def configuration_browser_path
      RecordingStudioShareable.configuration.browser_path
    rescue StandardError
      nil
    end

    def restrict_network(page)
      page.network.intercept
      page.on(:request) do |request|
        if blocked?(request.url)
          request.abort
        else
          request.continue
        end
      end
    end

    def blocked?(url)
      uri = URI.parse(url.to_s)
      BLOCKED_SCHEMES.include?(uri.scheme.to_s.downcase)
    rescue URI::InvalidURIError
      true
    end

    def wait_for_assets(page)
      page.network.wait_idle(timeout: @timeout)
      page.evaluate("document.fonts && document.fonts.ready")
      page.evaluate(<<~JS)
        Promise.all(Array.from(document.images).map((image) => {
          if (image.complete) return Promise.resolve()
          return new Promise((resolve) => { image.onload = image.onerror = resolve })
        }))
      JS
    rescue Ferrum::TimeoutError, Ferrum::ScriptTimeoutError
      nil
    end
  end
end
