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

        render FlatPack::TextArea::Component.new(**caption_field_options)
      end

      def caption_field_options
        {
          name: "caption", id: CAPTION_FIELD_ID, value: @session.caption, rows: 4,
          aria: { label: "Caption" },
          data: {
            recording_studio_shareable__share_target: "caption",
            action: "input->recording-studio-shareable--share#syncCompose"
          }
        }
      end

      def copy_actions
        buttons = [copy_url_button, copy_caption, compose_button].compact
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

      def compose_button
        intent = @session.compose_intent
        return unless intent

        render FlatPack::Button::Component.new(**compose_button_options(intent))
      end

      def compose_button_options(intent)
        options = compose_button_attributes(intent)
        options[:target] = "_blank" if intent.external?
        options
      end

      def compose_button_attributes(intent)
        {
          text: intent.label, icon: intent.icon, href: intent.href,
          style: :primary, size: :md, class: "shrink-0 whitespace-nowrap",
          aria: { label: intent.label },
          data: {
            recording_studio_shareable__share_target: "compose",
            compose_network: intent.network,
            compose_url: @session.url.to_s
          }
        }
      end
    end
  end
end
