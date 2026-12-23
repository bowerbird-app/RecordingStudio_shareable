# frozen_string_literal: true

module RecordingStudioShareable
  module VisualShare
    # Share switcher is icon-only with tooltips. Format switcher keeps labels.
    module Switchers
      private

      def share_switcher
        return unless @session.switchable_shares?

        content_tag(:div, class: "flex flex-wrap gap-2") do
          safe_join(@session.eligible_shares.map { |share| share_switcher_control(share) })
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

      def share_switcher_control(share)
        selected = share.key == @session.share_key
        render FlatPack::Tooltip::Component.new(text: share.label, placement: :bottom) do
          render FlatPack::Button::Component.new(**share_switcher_button(share, selected))
        end
      end

      def share_switcher_button(share, selected)
        switcher_button(
          text: share.label,
          icon: share.icon,
          selected: selected,
          share: share.key,
          format: @session.format.key
        ).merge(icon_only: true, aria: { label: share.label })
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
          data: { shareable_sheet_url: helpers.shareable_sheet_path(@session, share: share, format: format) }
        }
      end
    end
  end
end
