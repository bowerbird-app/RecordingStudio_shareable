# frozen_string_literal: true

module RecordingStudioShareable
  # Waits for fonts, images, and an optional host artwork-ready hook.
  class FerrumAssetWait
    IMAGES_READY_JS = <<~JS
      Promise.all(Array.from(document.images).map((image) => {
        if (image.complete) return Promise.resolve()
        return new Promise((resolve) => { image.onload = image.onerror = resolve })
      }))
    JS

    HOOK_PRESENT_JS = 'typeof window.__shareableReady === "function"'

    HOOK_READY_JS = <<~JS
      Promise.resolve()
        .then(() => window.__shareableReady())
        .then(() => new Promise((resolve) => {
          requestAnimationFrame(() => requestAnimationFrame(resolve))
        }))
        .catch(() => null)
    JS

    def initialize(timeout:)
      @timeout = timeout
    end

    def call(page)
      deadline = monotonic_now + @timeout.to_f
      wait_idle(page, deadline)
      evaluate(page, "document.fonts && document.fonts.ready", deadline)
      evaluate(page, IMAGES_READY_JS, deadline)
      wait_for_hook(page, deadline)
    rescue StandardError
      nil
    end

    private

    def wait_idle(page, deadline)
      timeout = remaining(deadline)
      page.network.wait_idle(timeout: timeout) if timeout.positive?
    end

    def wait_for_hook(page, deadline)
      return unless remaining(deadline).positive?
      return unless evaluate(page, HOOK_PRESENT_JS, deadline)

      evaluate(page, HOOK_READY_JS, deadline)
    rescue StandardError
      nil
    end

    def evaluate(page, script, deadline)
      timeout = remaining(deadline)
      return if timeout <= 0

      page.evaluate(script, timeout: timeout)
    end

    def remaining(deadline)
      deadline - monotonic_now
    end

    def monotonic_now
      Process.clock_gettime(Process::CLOCK_MONOTONIC)
    end
  end
end
