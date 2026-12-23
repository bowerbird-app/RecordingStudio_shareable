# frozen_string_literal: true

require_relative "preview"
require_relative "switchers"

module RecordingStudioShareable
  module VisualShare
    # Artwork sheet: switchers, download, caption, and handles. Preview lives in the modal aside.
    class Component < ViewComponent::Base
      include Preview
      include Switchers

      def initialize(session:, part: :body)
        super()
        @session = session
        @part = part.to_sym
      end

      def call
        return preview_aside if @part == :aside

        content_tag(:div, class: "flex flex-col gap-5") do
          safe_join(sheet_parts)
        end
      end

      private

      def sheet_parts
        [
          share_switcher, format_switcher, download_action,
          native_share, copy_actions
        ].compact
      end

      def download_action
        render FlatPack::Button::Component.new(
          text: "Download JPEG",
          style: :primary,
          size: :md,
          class: "w-full",
          href: helpers.shareable_image_path(@session, download: true),
          aria: { label: "Download JPEG" }
        )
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

      def copy_actions
        content_tag(:div, class: "flex flex-col gap-2") do
          safe_join([copy_link, copy_caption, *copy_handles].compact)
        end
      end

      def copy_link
        return if @session.url.blank?

        render CopyLink::Component.new(url: @session.url)
      end

      def copy_caption
        return if @session.caption.blank?

        render CopyValue::Component.new(text: @session.caption, label: "Copy caption")
      end

      def copy_handles
        @session.handles.map do |handle|
          render CopyValue::Component.new(text: handle[:value], label: "Copy #{handle[:label]}")
        end
      end
    end
  end
end
