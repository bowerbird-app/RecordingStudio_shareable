# frozen_string_literal: true

module RecordingStudioShareable
  # Caption, handle, and signed-context resolution for ShareSession.
  module ShareSessionContext
    private

    def resolve_caption
      text = invoke(current_named_share&.caption).to_s.strip.presence
      text || payload.description.presence || payload.title
    end

    def resolve_handles
      Array(invoke(current_named_share&.handles)).filter_map { |item| normalize_handle(item) }
    end

    def normalize_handle(item)
      label, value = handle_parts(item)
      value = value.to_s.strip
      return if value.blank?

      { label: label.to_s.strip.presence || value, value: value }
    end

    def handle_parts(item)
      return [item, item] unless item.is_a?(Hash)

      label = item[:label] || item["label"]
      [label, item[:value] || item["value"] || label]
    end

    def resolved_context
      return @resolved_context if defined?(@resolved_context)

      @resolved_context = load_context
    rescue ShareContext::Rejected
      @context_rejected = true
      @resolved_context = {}
    end

    def load_context
      restored = @context_references ? ShareContext.restore(@context_references) : raw_context.to_h
      enrich_context(restored)
    end

    def enrich_context(restored)
      resolver = configuration.context_resolver
      return restored if resolver.nil?

      restored.merge(invoke_resolver(resolver, restored).to_h)
    end

    def invoke_resolver(resolver, restored)
      return {} unless resolver.respond_to?(:call)

      resolver.arity == 1 ? resolver.call(recordable) : resolver.call(recordable, restored)
    rescue StandardError
      raise ShareContext::Rejected, ShareSession::CONTEXT_UNAVAILABLE
    end

    def context_rejected?
      resolved_context
      @context_rejected == true
    end

    def invoke(value)
      return if value.nil?
      return value unless value.respond_to?(:call)
      return value.call if value.arity.zero?
      return value.call(recordable) if value.arity == 1

      value.call(recordable, resolved_context)
    rescue ShareContext::Rejected
      raise
    rescue StandardError
      nil
    end

    def capability_enabled?
      type_name = recordable_type
      return false if type_name.blank?

      RecordingStudio.capability_enabled?(:shareable, for: type_name)
    rescue StandardError
      false
    end

    def capability_options
      return {} if recordable_type.blank?

      RecordingStudio.capability_options(:shareable, for: recordable_type).to_h.symbolize_keys
    rescue StandardError
      {}
    end

    def configuration
      RecordingStudioShareable.configuration
    end

    def recording?
      defined?(RecordingStudio::Recording) && subject.is_a?(RecordingStudio::Recording)
    end

    def recordable_type
      return subject.recordable_type if recording?
      return if recordable.nil?

      recordable.class.name
    end
  end
end
