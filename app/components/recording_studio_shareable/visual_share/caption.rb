# frozen_string_literal: true

module RecordingStudioShareable
  module VisualShare
    module Caption
      private

      def caption_card
        return if @session.caption.blank? && @session.url.blank?

        card = FlatPack::Card::Component.new(padding: :sm, shadow: :none)
        card.header(divider: true, padding: :sm) { caption_header }
        card.body(padding: :sm) { caption_body }
        render card
      end

      def caption_header
        content_tag(:div, class: "flex items-center justify-between gap-3") do
          safe_join([
            content_tag(:p, "Caption", class: "text-sm font-medium"),
            copy_caption
          ].compact)
        end
      end

      def caption_body
        safe_join([caption_text, url_row].compact)
      end

      def caption_text
        return if @session.caption.blank?

        content_tag(:p, @session.caption, class: "text-sm leading-6")
      end

      def copy_caption
        return if @session.caption.blank?

        render FlatPack::CopyButton::Component.new(
          text: @session.caption,
          label: "Copy caption",
          style: :secondary,
          size: :sm
        )
      end

      def url_row
        return if @session.url.blank?

        safe_join([render(url_divider), url_copy_row])
      end

      def url_divider
        FlatPack::Divider::Component.new(class: "my-3")
      end

      def url_copy_row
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
          size: :sm,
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
          size: :sm
        )
      end
    end
  end
end
