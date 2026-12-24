# frozen_string_literal: true

require "recording_studio"
require "recording_studio_shareable/version"
require "recording_studio_shareable/configuration"
require "recording_studio_shareable/url_safety"
require "recording_studio_shareable/destination_urls"
require "recording_studio_shareable/compose_intent"
require "recording_studio_shareable/share_payload"
require "recording_studio_shareable/format"
require "recording_studio_shareable/named_share"
require "recording_studio_shareable/share_context"
require "recording_studio_shareable/share_token"
require "recording_studio_shareable/share_session_catalog"
require "recording_studio_shareable/share_session_context"
require "recording_studio_shareable/share_session_token"
require "recording_studio_shareable/share_session"
require "recording_studio_shareable/subject_lookup"
require "recording_studio_shareable/jpeg_info"
require "recording_studio_shareable/jpeg_canvas"
require "recording_studio_shareable/fake_renderer"
require "recording_studio_shareable/artwork_document"
require "recording_studio_shareable/image_renderer"
require "recording_studio_shareable/artwork_source_digest"
require "recording_studio_shareable/artwork_cache_key"
require "recording_studio_shareable/image_cache"
require "recording_studio_shareable/preview_cache"
require "recording_studio_shareable/head_tags"
require "recording_studio/capabilities/shareable"
require "recording_studio_shareable/engine"

module RecordingStudioShareable
  class << self
    def configuration
      @configuration ||= Configuration.new
    end

    def configure
      yield(configuration) if block_given?
    end
  end
end
