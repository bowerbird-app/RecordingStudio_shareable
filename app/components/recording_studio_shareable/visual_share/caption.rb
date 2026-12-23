# frozen_string_literal: true

module RecordingStudioShareable
  module VisualShare
    module Caption
      CAPTION_FIELD_ID = "shareable-caption"

      private

      def caption_section
        return if @session.caption.blank? && @session.url.blank?

        content_tag(:div, class: "flex flex-col gap-3") do
          safe_join([caption_label, caption_field, copy_actions].compact)
        end
      end

      def caption_label
        return if @session.caption.blank?

        content_tag(:p, "Caption", class: "text-sm font-medium")
      end

      def caption_field
        return if @session.caption.blank?

        render FlatPack::TextArea::Component.new(
          name: "caption",
          id: CAPTION_FIELD_ID,
          value: @session.caption,
          rows: 4,
          aria: { label: "Caption" }
        )
      end

      def copy_actions
        buttons = [copy_url_button, copy_caption].compact
        return if buttons.empty?

        content_tag(:div, class: "flex flex-wrap items-center justify-end gap-2") do
          safe_join(buttons)
        end
      end

      def copy_caption
        return if @session.caption.blank?

        render FlatPack::CopyButton::Component.new(
          target: CAPTION_FIELD_ID,
          label: "Copy caption",
          style: :secondary,
          size: :md
        )
      end

      def copy_url_button
        return if @session.url.blank?

        render FlatPack::CopyButton::Component.new(
          text: @session.url,
          label: "Copy link",
          style: :secondary,
          size: :md,
          class: "shrink-0 whitespace-nowrap"
        )
      end
    end
  end
end
