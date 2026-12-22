# frozen_string_literal: true

module RecordingStudioShareable
  # Loads the signed recordable or recording. Unsigned params never choose the class.
  module SubjectLookup
    module_function

    def find(payload)
      data = payload.to_h.stringify_keys
      recording = find_recording(data["recording_id"])
      return recording if recording

      find_recordable(data["recordable_type"], data["recordable_id"])
    end

    def find_recording(recording_id)
      return if recording_id.blank?
      return unless defined?(RecordingStudio::Recording)

      RecordingStudio::Recording.kept.find_by(id: recording_id)
    rescue StandardError
      nil
    end

    def find_recordable(type_name, id)
      return if type_name.blank? || id.blank?
      return unless allowed_type?(type_name)

      type_name.constantize.find_by(id: id)
    rescue StandardError
      nil
    end

    def allowed_type?(type_name)
      return false unless type_name.to_s.match?(/\A[A-Z][A-Za-z0-9_:]*\z/)

      Array(RecordingStudio.configuration.recordable_types).map(&:to_s).include?(type_name.to_s)
    rescue StandardError
      false
    end
  end
end
