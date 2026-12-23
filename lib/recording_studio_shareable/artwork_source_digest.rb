# frozen_string_literal: true

require "digest"

module RecordingStudioShareable
  # Cheap artwork identity for JPEG cache keys. Does not render HTML.
  module ArtworkSourceDigest
    module_function

    def for(component)
      classes = component_classes(component)
      return "none" if classes.empty?

      Digest::SHA256.hexdigest(classes.map { |klass| fingerprint(klass) }.join("|"))
    end

    def component_classes(component)
      case component
      when Hash
        component.values.grep(Class).uniq
      when Class
        [component]
      else
        []
      end
    end

    def fingerprint(klass)
      parts = [klass.name.to_s]
      source_files(klass).each { |path| parts << file_stamp(path) }
      parts.join(":")
    rescue StandardError
      klass.name.to_s
    end

    def source_files(klass)
      paths = []
      location = klass.instance_method(:initialize).source_location
      path = location&.first
      paths << path if usable_source?(path)
      paths.concat(sidecar_templates(path))
      paths.uniq
    rescue StandardError
      []
    end

    def sidecar_templates(path)
      return [] unless usable_source?(path)

      directory = File.dirname(path)
      basename = File.basename(path, ".*")
      Dir.glob(File.join(directory, "#{basename}.html.*"))
    rescue StandardError
      []
    end

    def usable_source?(path)
      path.present? && !path.start_with?("(") && File.file?(path)
    end

    def file_stamp(path)
      "#{path}:#{File.mtime(path).utc.iso8601(6)}:#{Digest::SHA256.file(path).hexdigest}"
    end
  end
end
