# frozen_string_literal: true

require_relative "jpeg_canvas"
require_relative "fake_renderer"
require_relative "artwork_document"
require_relative "jpeg_info"

module RecordingStudioShareable
  # Picks the configured adapter, bounds concurrency, and returns JPEG bytes.
  class ImageRenderer
    class Unavailable < StandardError; end
    class Busy < StandardError; end

    def self.render(html:, format:, quality: nil)
      new.render(html: html, format: format, quality: quality)
    end

    def render(html:, format:, quality: nil)
      quality ||= configuration.jpeg_quality
      document = ArtworkDocument.wrap(html, format: format)
      with_slot { capture_jpeg(document, format, quality) }
    end

    def capture_jpeg(document, format, quality)
      bytes = adapter.render(
        html: document,
        width: format.width,
        height: format.height,
        quality: quality
      )
      validate_jpeg!(bytes, format)
      bytes
    end

    def adapter
      configured = configuration.image_renderer
      return configured if configured.respond_to?(:render)
      return FakeRenderer.new if configured.to_s == "fake"
      return ferrum_renderer if ferrum_requested?(configured)

      raise Unavailable, "JPEG export needs Ferrum and Chromium, or a configured image renderer"
    end

    private

    def ferrum_requested?(configured)
      configured.nil? || configured.to_s == "ferrum"
    end

    def ferrum_renderer
      require "ferrum"
      require_relative "ferrum_renderer"
      FerrumRenderer.new(
        browser_path: configuration.browser_path,
        timeout: configuration.renderer_timeout
      )
    rescue LoadError
      raise Unavailable, "JPEG export needs the ferrum gem"
    end

    def with_slot
      slots = configuration.renderer_concurrency
      acquired = semaphore(slots).try_acquire
      raise Busy, "JPEG renderer is busy" unless acquired

      begin
        yield
      ensure
        semaphore(slots).release
      end
    end

    def semaphore(slots)
      self.class.semaphore_for(slots)
    end

    def validate_jpeg!(bytes, format)
      raise Unavailable, "renderer did not return a JPEG" unless bytes.to_s.start_with?("\xFF\xD8".b)

      size = JpegInfo.dimensions(bytes)
      return if size && size[:width] == format.width && size[:height] == format.height

      raise Unavailable, "renderer returned the wrong JPEG size"
    end

    def configuration
      RecordingStudioShareable.configuration
    end

    class << self
      def semaphore_for(slots)
        @semaphores ||= {}
        @semaphores[slots] ||= ConcurrentSemaphore.new(slots)
      end
    end

    # Tiny semaphore so the gem does not take a concurrent-ruby dependency.
    class ConcurrentSemaphore
      def initialize(slots)
        @slots = [Integer(slots), 1].max
        @used = 0
        @mutex = Mutex.new
      end

      def try_acquire
        @mutex.synchronize do
          return false if @used >= @slots

          @used += 1
          true
        end
      end

      def release
        @mutex.synchronize { @used -= 1 if @used.positive? }
      end
    end
  end
end
