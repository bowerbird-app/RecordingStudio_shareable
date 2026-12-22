# frozen_string_literal: true

module RecordingStudioShareable
  module VisualShare
    # Share and format switchers as wrapping rows of FlatPack icon buttons.
    module Switchers
      private

      def share_switcher
        return unless @session.switchable_shares?

        button_row(@session.eligible_shares) do |share|
          switcher_button(
            text: share.label,
            icon: share.icon,
            selected: share.key == @session.share_key,
            share: share.key,
            format: @session.format.key
          )
        end
      end

      def format_switcher
        return unless @session.switchable_formats?

        button_row(@session.formats) do |format|
          switcher_button(
            text: format.label,
            icon: format.icon,
            selected: format.key == @session.format.key,
            share: @session.share_key,
            format: format.key
          )
        end
      end

      def button_row(items, &)
        content_tag(:div, class: "flex flex-wrap gap-2") do
          safe_join(items.map { |item| render FlatPack::Button::Component.new(**yield(item)) })
        end
      end

      def switcher_button(text:, icon:, selected:, share:, format:)
        {
          text: text,
          icon: icon,
          style: selected ? :primary : :secondary,
          size: :sm,
          current: selected,
          href: helpers.shareable_sheet_path(@session, share: share, format: format),
          data: { fp_nav: "replace" }
        }
      end
    end
  end
end
