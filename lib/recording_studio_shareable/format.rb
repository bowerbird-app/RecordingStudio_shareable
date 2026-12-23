# frozen_string_literal: true

module RecordingStudioShareable
  # Fixed JPEG sizes. Hosts pick a preset. They cannot invent pixel dimensions.
  class Format
    PRESETS = {
      story: { width: 1080, height: 1920, label: "Story", icon: "aspect-tall" },
      portrait: { width: 1080, height: 1350, label: "Portrait", icon: "aspect-portrait" },
      square: { width: 1080, height: 1080, label: "Square", icon: "aspect-square" },
      landscape: { width: 1200, height: 630, label: "Landscape", icon: "aspect-landscape" }
    }.freeze

    attr_reader :key, :width, :height, :label, :icon

    def self.all
      PRESETS.keys.map { |key| new(key) }
    end

    def self.fetch(key)
      new(key)
    end

    def self.normalize_list(value)
      keys = Array(value).map { |item| item.to_s.strip.downcase.to_sym }
      unknown = keys - PRESETS.keys
      raise ArgumentError, "unknown share formats: #{unknown.join(', ')}" if unknown.any?

      keys.uniq
    end

    def initialize(key)
      @key = key.to_s.strip.downcase.to_sym
      preset = PRESETS[@key]
      raise ArgumentError, "unknown share format: #{key}" unless preset

      @width = preset[:width]
      @height = preset[:height]
      @label = preset[:label]
      @icon = preset[:icon]
    end

    def aspect_ratio
      "#{width} / #{height}"
    end

    def filename(stem)
      "#{stem}-#{key}.jpg"
    end
  end
end
