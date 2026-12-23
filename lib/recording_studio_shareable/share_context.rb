# frozen_string_literal: true

module RecordingStudioShareable
  # Rebuilds host context from signed record references. Browser params never
  # supply class names, attributes, or permission flags.
  class ShareContext
    class Rejected < StandardError; end

    Reference = Struct.new(:name, :type, :id, :version, keyword_init: true)

    def self.capture(context)
      new.capture(context)
    end

    def self.restore(references)
      new.restore(references)
    end

    def capture(context)
      hash = normalize_hash(context)
      hash.each_with_object({}) do |(name, record), memo|
        memo[name.to_s] = reference_for(name, record)
      end
    end

    def restore(references)
      hash = normalize_hash(references)
      hash.each_with_object({}) do |(name, raw), memo|
        memo[name.to_sym] = load_record(name, raw)
      end
    end

    private

    def normalize_hash(value)
      return {} if value.nil?
      raise Rejected, "share context must be a Hash" unless value.respond_to?(:to_h)

      value.to_h
    end

    def reference_for(name, record)
      raise Rejected, "share context #{name} is missing" if record.nil?
      raise Rejected, "share context #{name} has no id" unless record.respond_to?(:id) && record.id.present?

      {
        "type" => record.class.name,
        "id" => record.id.to_s,
        "version" => version_for(record)
      }
    end

    def load_record(name, raw)
      data = reference_data(name, raw)
      record = find_record(data["type"], data["id"])
      raise Rejected, "share context #{name} is no longer available" if record.nil?
      raise Rejected, "share context #{name} has changed" unless version_for(record) == data["version"].to_s

      record
    end

    def reference_data(name, raw)
      data = raw.respond_to?(:to_h) ? raw.to_h.stringify_keys : {}
      type_name = data["type"].to_s
      id = data["id"].to_s
      raise Rejected, "share context #{name} is incomplete" if type_name.blank? || id.blank?
      raise Rejected, "share context #{name} is not an allowed type" unless allowed_type?(type_name)

      data
    end

    def allowed_type?(type_name)
      return false unless type_name.match?(/\A[A-Z][A-Za-z0-9_:]*\z/)
      return true unless defined?(RecordingStudio)

      Array(RecordingStudio.configuration.recordable_types).map(&:to_s).include?(type_name)
    rescue StandardError
      false
    end

    def find_record(type_name, id)
      type_name.constantize.find_by(id: id)
    rescue StandardError
      nil
    end

    def version_for(record)
      stamp = record.try(:updated_at) || record.try(:created_at)
      stamp.respond_to?(:utc) ? stamp.utc.iso8601(6) : stamp.to_s
    end
  end
end
