# frozen_string_literal: true

require_relative "named_share"
require_relative "share_context"
require_relative "share_token"
require_relative "format"
require_relative "share_session_catalog"
require_relative "share_session_context"
require_relative "share_session_token"

module RecordingStudioShareable
  # Resolves named shares, artwork, captions, and handles for one request.
  # SharePayload stays the URL object. This session decides which sheet to show.
  class ShareSession
    include ShareSessionCatalog
    include ShareSessionContext
    include ShareSessionToken

    ARTWORK_UNAVAILABLE = "This image is not ready to share."
    CONTEXT_UNAVAILABLE = "This share is no longer available."

    def self.for(subject, **)
      new(subject, **)
    end

    def initialize(subject, share: nil, shares: nil, format: nil, context: nil, context_references: nil)
      @subject = subject
      @requested_share = share&.to_sym
      @requested_shares = shares
      @requested_format = format
      @raw_context = context
      @context_references = context_references
    end

    def available?
      current_share_available?
    end

    def visual?
      current_named_share&.artwork? == true && available?
    end

    def payload
      @payload ||= build_payload(current_named_share)
    end

    def url = payload.url
    def title = payload.title
    def description = payload.description
    def destinations = payload.destinations
    def destination_urls = payload.destination_urls
    def share_key = current_named_share&.key
    def share_label = current_named_share&.label
    def share_icon = current_named_share&.icon

    def compose_intent
      ComposeIntent.for(share_key: share_key, icon: share_icon, url: url, caption: caption)
    end

    def format = current_format
    def context = resolved_context
    def recordable = recording? ? subject.recordable : subject
    def token = ShareToken.generate(token_payload)

    def caption
      return @caption if defined?(@caption)

      @caption = resolve_caption
    end

    def handles
      @handles ||= resolve_handles
    end

    def unavailable_reason
      return if available?
      return CONTEXT_UNAVAILABLE if context_rejected?
      return current_named_share.unavailable_reason if current_named_share&.unavailable_reason.present?
      return payload.unavailable_reason unless current_named_share&.artwork?

      ARTWORK_UNAVAILABLE
    end

    def formats
      current_named_share&.format_keys.to_a.map { |key| Format.fetch(key) }
    end

    def eligible_shares
      named_shares.select { |share| share_available?(share) }
    end

    def switchable_shares?
      eligible_shares.size > 1
    end

    def switchable_formats?
      visual? && formats.size > 1
    end

    def component
      current_named_share&.component_for(current_format.key)
    end

    private

    attr_reader :subject, :requested_share, :requested_shares, :requested_format, :raw_context
  end
end
