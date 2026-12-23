# frozen_string_literal: true

module RecordingStudioShareable
  module VisualShare
    # Share switcher is icon-only with tooltips. Format switcher is a segmented control.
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

        content_tag(:div, class: "flex justify-center") do
          render format_segments
        end
      end

      def format_segments
        FlatPack::SegmentedButtons::Component.new(indicator: :slide, size: :sm).tap do |group|
          @session.formats.each do |format|
            group.button(**format_segment(format))
          end
        end
      end

      def format_segment(format)
        path = helpers.shareable_sheet_path(@session, share: @session.share_key, format: format.key)
        {
          text: format.label,
          selected: format.key == @session.format.key,
          href: path,
          data: { shareable_sheet_url: path }
        }
      end

      def share_switcher_control(share)
        selected = share.key == @session.share_key
        render FlatPack::Tooltip::Component.new(text: share.label, placement: :bottom) do
          render FlatPack::Button::Component.new(**share_switcher_button(share, selected))
        end
      end

      def share_switcher_button(share, selected)
        path = helpers.shareable_sheet_path(@session, share: share.key, format: @session.format.key)
        share_switcher_options(share, selected, path)
      end

      def share_switcher_options(share, selected, path)
        {
          text: share.label, icon: share.icon, style: selected ? :primary : :secondary,
          size: :sm, current: selected, icon_only: true, href: path,
          aria: { label: share.label }, data: { shareable_sheet_url: path }
        }
      end
    end
  end
end
