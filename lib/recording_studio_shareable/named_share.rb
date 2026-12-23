# frozen_string_literal: true

module RecordingStudioShareable
  # One named way to share a recordable. Artwork is optional. A URL is optional
  # when artwork is present. `icon:` is any FlatPack icon name, including brand marks.
  class NamedShare
    DEFAULT_KEY = :link
    DEFAULT_FORMATS = %i[story portrait square landscape].freeze

    DEFAULT_ICON = "share"

    attr_reader :key, :label, :icon, :url, :component, :formats, :caption, :handles,
                :destinations, :eligible, :unavailable_reason

    def self.legacy(options = {})
      new(DEFAULT_KEY, options.merge(label: options[:label] || "Share"))
    end

    def self.build(key, value)
      return new(key, component: value) if component_class?(value)
      return new(key, value) if value.is_a?(Hash)

      raise ArgumentError, "share #{key} must be a Hash or a ViewComponent class"
    end

    def self.component_class?(value)
      value.is_a?(Class)
    end

    def initialize(key, options = {})
      options = options.to_h.symbolize_keys
      assign_identity(key, options)
      assign_artwork(options)
      assign_copy(options)
    end

    def artwork?
      !component.nil?
    end

    def url_explicit?
      @url_explicit
    end

    def component_for(format)
      mapping = component
      return mapping unless mapping.is_a?(Hash)

      mapping[format.to_sym] || mapping[format.to_s] || mapping[:default]
    end

    def format_keys
      artwork? ? formats : []
    end

    private

    def assign_identity(key, options)
      @key = key.to_s.strip.downcase.to_sym
      @label = options[:label].presence || @key.to_s.tr("_", " ").capitalize
      @icon = options[:icon].presence || DEFAULT_ICON
      @url = options[:url]
      @url_explicit = options.key?(:url)
      @eligible = options[:eligible]
      @unavailable_reason = options[:unavailable_reason]
    end

    def assign_artwork(options)
      @component = options[:component]
      @formats = resolve_formats(options[:formats])
    end

    def assign_copy(options)
      @caption = options[:caption]
      @handles = options[:handles]
      @destinations = options[:destinations]
    end

    def resolve_formats(value)
      return DEFAULT_FORMATS.dup if value.nil?

      Format.normalize_list(value)
    end
  end
end
