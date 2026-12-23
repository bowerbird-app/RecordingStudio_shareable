# frozen_string_literal: true

require_relative "preview"
require_relative "switchers"
require_relative "caption"

module RecordingStudioShareable
  module VisualShare
    class Component < ViewComponent::Base
      include Preview
      include Switchers
      include Caption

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
          caption_section,
          copy_handles,
          native_share
        ].compact
      end

      def native_share
        content_tag(:div, hidden: true, data: { recording_studio_shareable__share_target: "native" }) do
          render FlatPack::Button::Component.new(
            text: "Share",
            style: :secondary,
            class: "w-full",
            aria: { label: "Share" },
            data: { action: "click->recording-studio-shareable--share#native" }
          )
        end
      end
    end
  end
end
