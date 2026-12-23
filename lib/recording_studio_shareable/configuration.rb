# frozen_string_literal: true

module RecordingStudioShareable
  class Configuration
    DEFAULT_DESTINATIONS = %i[copy native linkedin x facebook email].freeze

    attr_accessor :image_cache_ttl, :public_url, :title, :description, :image, :context_resolver,
                  :image_renderer, :browser_path, :authenticate_request
    attr_reader :destinations, :hooks, :public_base_url, :jpeg_quality, :renderer_timeout,
                :renderer_concurrency

    def initialize
      assign_defaults
    end

    def jpeg_quality=(value)
      quality = Integer(value)
      raise ArgumentError, "jpeg_quality must be between 1 and 100" unless quality.between?(1, 100)

      @jpeg_quality = quality
    end

    def renderer_timeout=(value)
      timeout = Integer(value)
      raise ArgumentError, "renderer_timeout must be positive" unless timeout.positive?

      @renderer_timeout = timeout
    end

    def renderer_concurrency=(value)
      slots = Integer(value)
      raise ArgumentError, "renderer_concurrency must be positive" unless slots.positive?

      @renderer_concurrency = slots
    end

    def public_base_url=(value)
      @public_base_url = value.to_s.strip.sub(%r{/+\z}, "").presence
    end

    def destinations=(value)
      @destinations = self.class.normalize_destinations(value)
    end

    def self.normalize_destinations(value)
      names = Array(value).map { |name| name.to_s.strip.downcase.to_sym }
      unknown = names - DEFAULT_DESTINATIONS
      raise ArgumentError, "unknown share destinations: #{unknown.join(', ')}" if unknown.any?

      names.uniq
    end

    def to_h
      {
        public_base_url: public_base_url,
        destinations: destinations,
        jpeg_quality: jpeg_quality,
        renderer_timeout: renderer_timeout,
        renderer_concurrency: renderer_concurrency,
        hooks_registered: hook_counts
      }
    end

    def merge!(hash)
      return unless hash.respond_to?(:each)

      hash.each { |key, value| assign_setting(key, value) }
    end

    private

    def assign_defaults
      assign_share_defaults
      assign_renderer_defaults
    end

    def assign_share_defaults
      @public_base_url = nil
      @public_url = nil
      @title = nil
      @description = nil
      @image = nil
      @destinations = DEFAULT_DESTINATIONS.dup
      @hooks = RecordingStudio::Hooks.new
      @context_resolver = nil
      @authenticate_request = nil
    end

    def assign_renderer_defaults
      @image_renderer = nil
      @browser_path = nil
      @jpeg_quality = 85
      @renderer_timeout = 15
      @renderer_concurrency = 2
      @image_cache_ttl = 1.hour
    end

    def assign_setting(key, value)
      setter = "#{key}="
      public_send(setter, value) if respond_to?(setter)
    end

    def hook_counts
      hooks.instance_variable_get(:@registry).transform_values(&:size)
    end
  end
end
