# frozen_string_literal: true

module RecordingStudioShareable
  module VisualShare
    module Caption
      CAPTION_FIELD_ID = "shareable-caption"

      private

      def caption_section
        return if @session.caption.blank? && @session.url.blank?

        content_tag(:div, class: "flex flex-col gap-3") do
          safe_join([caption_header, caption_field, url_copy_row].compact)
        end
      end

      def caption_header
        return if @session.caption.blank?

        content_tag(:div, class: "flex items-center justify-between gap-3") do
          safe_join([
                      content_tag(:p, "Caption", class: "text-sm font-medium"),
                      copy_caption
                    ])
        end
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

      def copy_caption
        render FlatPack::CopyButton::Component.new(
          target: CAPTION_FIELD_ID,
          label: "Copy caption",
          style: :secondary,
          size: :md
        )
      end

      def url_copy_row
        return if @session.url.blank?

        content_tag(:div, class: "flex items-center justify-between gap-3") do
          safe_join([
                      content_tag(:p, display_url, class: "min-w-0 truncate text-sm"),
                      copy_url_button
                    ])
        end
      end

      def copy_url_button
        render FlatPack::CopyButton::Component.new(
          text: @session.url,
          label: "Copy link",
          style: :secondary,
          size: :md,
          class: "shrink-0 whitespace-nowrap"
        )
      end

      def display_url
        uri = URI.parse(@session.url.to_s)
        path = uri.path.presence || "/"
        "#{uri.host}#{path}"
      rescue URI::InvalidURIError
        @session.url.to_s
      end

      def copy_handles
        return if @session.handles.blank?

        content_tag(:div, class: "flex flex-wrap gap-2") do
          safe_join(@session.handles.map { |handle| copy_handle(handle) })
        end
      end

      def copy_handle(handle)
        render FlatPack::CopyButton::Component.new(
          text: handle[:value],
          label: "Copy #{handle[:label]}",
          style: :secondary,
          size: :md
        )
      end
    end
  end
end
