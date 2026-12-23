# frozen_string_literal: true

module RecordingStudioShareable
  # Catalog, format, and eligibility lookup for ShareSession.
  module ShareSessionCatalog
    private

    def current_share_available?
      return false if context_rejected?
      return false if current_named_share.nil?

      share_available?(current_named_share)
    end

    def share_available?(share)
      return false unless capability_enabled?
      return false unless eligible?(share)

      share.artwork? ? artwork_ready?(share) : build_payload(share).available?
    end

    def artwork_ready?(share)
      share.component_for(format_for(share).key).present?
    end

    def eligible?(share)
      value = share.eligible
      return true if value.nil?

      invoke(value) != false
    rescue StandardError
      false
    end

    def current_named_share
      return @current_named_share if defined?(@current_named_share)

      shares = named_shares
      @current_named_share = requested_named_share(shares)
    end

    def requested_named_share(shares)
      return shares.find { |share| share.key == requested_share } if requested_share

      shares.find { |share| share.key == default_share_key } || shares.first
    end

    def named_shares
      @named_shares ||= filtered_shares
    end

    def filtered_shares
      shares = catalog_shares
      keys = requested_share_keys
      return shares if keys.empty?

      shares.select { |share| keys.include?(share.key) }
    end

    def requested_share_keys
      Array(requested_shares).map { |key| key.to_s.strip.downcase.to_sym }
    end

    def catalog_shares
      options = capability_options
      shares = options[:shares]
      return [NamedShare.legacy(options)] if shares.blank?

      shares.to_h.map { |key, value| NamedShare.build(key, value) }
    end

    def default_share_key
      key = capability_options[:default_share]
      key.present? ? key.to_sym : catalog_shares.first.key
    end

    def current_format
      return unless current_named_share&.artwork?

      format_for(current_named_share)
    end

    def format_for(share)
      keys = share.format_keys
      requested = requested_format&.to_sym
      Format.fetch(keys.include?(requested) ? requested : keys.first)
    end

    def build_payload(share)
      SharePayload.for(subject, **payload_overrides(share))
    end

    def payload_overrides(share)
      return {} unless share

      overrides = {}
      overrides[:public_url] = share.url if share.url_explicit?
      overrides[:destinations] = share.destinations unless share.destinations.nil?
      overrides
    end
  end
end
