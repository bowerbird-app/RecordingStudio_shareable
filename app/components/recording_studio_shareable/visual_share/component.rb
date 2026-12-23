# frozen_string_literal: true

require_relative "preview"
require_relative "switchers"
require_relative "caption"
require_relative "share_row"

module RecordingStudioShareable
  module VisualShare
    class Component < ViewComponent::Base
      include Preview
      include Switchers
      include Caption
      include ShareRow

      def initialize(session:, part: :body)
        super()
        @session = session
        @part = part.to_sym
      end

      def call
        return preview_aside if @part == :aside

        content_tag(:div, class: "flex h-full min-h-0 flex-col gap-5") do
          safe_join(sheet_parts)
        end
      end

      private

      def sheet_parts
        [
          share_switcher,
          caption_card,
          copy_handles,
          share_directly,
          native_share
        ].compact
      end
    end
  end
end
