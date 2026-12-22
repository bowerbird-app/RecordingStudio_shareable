# frozen_string_literal: true

require_relative "preview"

module RecordingStudioShareable
  module VisualShare
    # Artwork sheet: switchers, JPEG preview, download, caption, and handles.
    class Component < ViewComponent::Base
      include Preview

      def initialize(session:)
        super()
        @session = session
      end

      def call
        content_tag(:div, class: "flex flex-col gap-5", **controller_attributes) do
          safe_join(sheet_parts)
        end
      end

      private

      def sheet_parts
        [
          share_switcher, format_switcher, preview, download_action,
          native_share, copy_actions, toast_region
        ].compact
      end

      def controller_attributes
        {
          data: {
            controller: "recording-studio-shareable--share",
            recording_studio_shareable__share_url_value: @session.url.to_s,
            recording_studio_shareable__share_title_value: @session.title.to_s,
            recording_studio_shareable__share_text_value: @session.caption.to_s,
            recording_studio_shareable__share_image_url_value: helpers.shareable_image_path(@session),
            recording_studio_shareable__share_filename_value: @session.download_filename
          }
        }
      end

      def share_switcher
        return unless @session.switchable_shares?

        segmented_switcher(@session.eligible_shares) do |share|
          switcher_button(share.label, share.key == @session.share_key, share.key, @session.format.key)
        end
      end

      def format_switcher
        return unless @session.switchable_formats?

        segmented_switcher(@session.formats) do |format|
          switcher_button(format.label, format.key == @session.format.key, @session.share_key, format.key)
        end
      end

      def segmented_switcher(items, &)
        render FlatPack::SegmentedButtons::Component.new(size: :sm) do |group|
          items.each { |item| group.button(**yield(item)) }
        end
      end

      def switcher_button(text, selected, share, format)
        {
          text: text,
          selected: selected,
          href: helpers.shareable_sheet_path(@session, share: share, format: format),
          data: { fp_nav: "replace" }
        }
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

      def toast_region
        helpers.render(partial: "recording_studio_shareable/toasts")
      end
    end
  end
end
