# frozen_string_literal: true

require_relative "ferrum_browser"
require_relative "ferrum_asset_wait"

module RecordingStudioShareable
  class FerrumRenderer
    BLOCKED_SCHEMES = %w[file ftp].freeze

    class << self
      def browser_factory
        FerrumBrowser.factory
      end

      def browser_factory=(factory)
        FerrumBrowser.factory = factory
      end

      def current_browser
        FerrumBrowser.current
      end

      def shutdown!
        FerrumBrowser.shutdown!
      end

      def reset!
        FerrumBrowser.reset!
      end
    end

    def initialize(browser_path: nil, timeout: 15, browser_factory: nil)
      @browser_path = browser_path
      @timeout = timeout
      @browser_factory = browser_factory
    end

    def render(html:, width:, height:, quality:)
      capture_with_browser(html, width, height, quality)
    rescue StandardError => e
      raise unless dead_browser?(e)

      FerrumBrowser.restart!(browser_path: resolved_browser_path, timeout: @timeout, factory: factory)
      capture_with_browser(html, width, height, quality)
    end

    private

    def capture_with_browser(html, width, height, quality)
      page = open_page(width, height)
      page.content = html
      FerrumAssetWait.new(timeout: @timeout).call(page)
      page.screenshot(format: "jpeg", quality: quality, full: false, encoding: :binary)
    ensure
      close_page(page)
    end

    def open_page(width, height)
      browser = FerrumBrowser.checkout(
        browser_path: resolved_browser_path,
        timeout: @timeout,
        factory: factory
      )
      page = browser.create_page
      restrict_network(page)
      page.set_viewport(width: width, height: height)
      page
    end

    def factory
      @browser_factory || FerrumBrowser.factory
    end

    def close_page(page)
      page&.close
    rescue StandardError
      nil
    end

    def dead_browser?(error)
      return true if error.class.name.to_s.include?("DeadBrowser")
      return true if defined?(Ferrum::DeadBrowserError) && error.is_a?(Ferrum::DeadBrowserError)
      return true if error.is_a?(Errno::EPIPE) || error.is_a?(Errno::ECONNRESET)

      error.message.to_s.match?(/browser.*(closed|crash|disconnect)|connection.*(closed|reset)/i)
    end

    def resolved_browser_path
      @browser_path.presence || RecordingStudioShareable.configuration.browser_path
    rescue StandardError
      @browser_path
    end

    def browser_options(_width, _height)
      FerrumBrowser.options_for(resolved_browser_path, @timeout)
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
  end
end
