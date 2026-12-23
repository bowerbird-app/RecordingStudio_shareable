# frozen_string_literal: true

module RecordingStudioShareable
  # Process-wide warm Chromium. Fork-safe: a child discards the inherited handle.
  class FerrumBrowser
    class << self
      attr_accessor :factory

      def mutex
        @mutex ||= Mutex.new
      end

      def owner_pid
        @pid
      end

      def current
        mutex.synchronize { @browser }
      end

      def shutdown!
        mutex.synchronize { quit_unlocked }
      end

      def reset!
        shutdown!
        mutex.synchronize do
          @pid = nil
          @key = nil
        end
      end

      def checkout(browser_path:, timeout:, factory: nil)
        mutex.synchronize do
          discard_inherited_unlocked
          key = [browser_path.to_s, timeout.to_i, factory.object_id]
          quit_unlocked if @browser && @key != key
          @browser ||= start_unlocked(browser_path, timeout, factory)
          @key = key
          @pid = Process.pid
          @browser
        end
      end

      def restart!(browser_path:, timeout:, factory: nil)
        mutex.synchronize do
          quit_unlocked
          @browser = start_unlocked(browser_path, timeout, factory)
          @key = [browser_path.to_s, timeout.to_i, factory.object_id]
          @pid = Process.pid
          @browser
        end
      end

      def options_for(browser_path, timeout)
        options = {
          timeout: timeout,
          process_timeout: [timeout, 30].max,
          headless: true,
          window_size: [1200, 1920],
          browser_options: { "no-sandbox": nil, "disable-gpu": nil }
        }
        path = browser_path.presence || configuration_browser_path
        options[:browser_path] = path if path.present?
        options
      end

      private

      def discard_inherited_unlocked
        return if @pid.nil? || @pid == Process.pid

        @browser = nil
        @key = nil
        @pid = Process.pid
      end

      def start_unlocked(browser_path, timeout, factory)
        factory ||= self.factory
        return factory.call(browser_path, timeout) if factory

        require "ferrum"
        Ferrum::Browser.new(**options_for(browser_path, timeout))
      end

      def quit_unlocked
        browser = @browser
        @browser = nil
        @key = nil
        browser&.quit
      rescue StandardError
        nil
      end

      def configuration_browser_path
        RecordingStudioShareable.configuration.browser_path
      rescue StandardError
        nil
      end
    end

    at_exit { shutdown! if owner_pid.nil? || owner_pid == Process.pid }
  end
end
