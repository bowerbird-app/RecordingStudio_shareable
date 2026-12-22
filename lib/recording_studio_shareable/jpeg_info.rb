# frozen_string_literal: true

module RecordingStudioShareable
  # Reads width and height from a JPEG SOF marker.
  module JpegInfo
    SOF_MARKERS = [0xC0, 0xC1, 0xC2].freeze
    STANDALONE_MARKERS = [0xD8, 0xD9, *(0xD0..0xD7)].freeze

    module_function

    def dimensions(bytes)
      data = bytes.to_s.b
      return unless data.start_with?("\xFF\xD8".b)

      scan_markers(data)
    end

    def scan_markers(data)
      index = 2
      while index < data.bytesize - 8
        size = marker_size(data, index)
        return size if size.is_a?(Hash)
        return if size.nil?

        index += size
      end
      nil
    end

    def marker_size(data, index)
      return unless data.getbyte(index) == 0xFF

      marker = data.getbyte(index + 1)
      return 2 if STANDALONE_MARKERS.include?(marker)

      length = data.byteslice(index + 2, 2)&.unpack1("n")
      return if length.nil? || length < 2
      return sof_size(data, index) if SOF_MARKERS.include?(marker)

      2 + length
    end

    def sof_size(data, index)
      {
        height: data.byteslice(index + 5, 2).unpack1("n"),
        width: data.byteslice(index + 7, 2).unpack1("n")
      }
    end

    def sof_marker?(marker)
      SOF_MARKERS.include?(marker)
    end
  end
end
