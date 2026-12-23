# frozen_string_literal: true

module RecordingStudioShareable
  module VisualShare
    module ShareRow
      private

      def share_directly
        return if @session.url.blank?

        content_tag(:div, class: "mt-auto flex flex-col gap-2") do
          safe_join([share_directly_label, share_directly_row, share_directly_hint])
        end
      end

      def share_directly_label
        content_tag(:p, "Share directly", class: "text-sm font-medium")
      end

      def share_directly_hint
        content_tag(
          :p,
          "LinkedIn and X open in a new tab.",
          class: "text-sm text-[var(--surface-muted-content-color)]"
        )
      end

      def share_directly_row
        content_tag(:div, class: "grid grid-cols-1 gap-2 sm:grid-cols-3") do
          safe_join([linkedin_button, x_button, copy_link_button].compact)
        end
      end

      def linkedin_button
        destination_button(:linkedin, "LinkedIn", "linkedin", "Share on LinkedIn")
      end

      def x_button
        destination_button(:x, "X", "x", "Share on X")
      end

      def destination_button(name, text, icon, label)
        href = @session.destination_urls[name]
        return if href.blank?

        render FlatPack::Button::Component.new(**destination_button_options(href, text, icon, label))
      end

      def destination_button_options(href, text, icon, label)
        {
          text: text,
          icon: icon,
          href: href,
          target: "_blank",
          style: :secondary,
          size: :sm,
          class: "w-full",
          aria: { label: label }
        }
      end

      def copy_link_button
        content_tag(:div, class: "w-full [&>span]:w-full [&>span>button]:w-full") do
          render FlatPack::CopyButton::Component.new(
            text: @session.url,
            label: "Copy link",
            icon: "link",
            style: :secondary,
            size: :sm,
            class: "whitespace-nowrap"
          )
        end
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
