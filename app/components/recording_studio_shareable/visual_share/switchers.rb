# frozen_string_literal: true

module RecordingStudioShareable
  module VisualShare
    module Switchers
      private

      def share_switcher
        return unless @session.switchable_shares?

        render FlatPack::OverflowRow::Component.new(gap: :sm) do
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
        FlatPack::SegmentedButtons::Component.new(indicator: :slide, size: :md).tap do |group|
          @session.formats.each do |format|
            group.button(**format_segment(format))
          end
        end
      end

      def format_segment(format)
        path = helpers.shareable_sheet_path(@session, share: @session.share_key, format: format.key)
        format_segment_options(format, path)
      end

      def format_segment_options(format, path)
        {
          text: format.label, icon: format.icon, icon_only: true, title: format.label,
          selected: format.key == @session.format.key, href: path,
          data: format_preview_data(format, path)
        }
      end

      def format_preview_data(format, path)
        {
          shareable_sheet_url: path,
          shareable_preview_width: format.width,
          shareable_preview_height: format.height,
          shareable_aspect_ratio: format.aspect_ratio
        }
      end

      def share_switcher_control(share)
        selected = share.key == @session.share_key
        render FlatPack::Button::Component.new(**share_switcher_button(share, selected))
      end

      def share_switcher_button(share, selected)
        path = helpers.shareable_sheet_path(@session, share: share.key, format: @session.format.key)
        share_switcher_options(share, selected, path)
      end

      def share_switcher_options(share, selected, path)
        {
          text: share.label, icon: share.icon, style: selected ? :primary : :secondary,
          size: :md, current: selected, href: path,
          class: "shrink-0 whitespace-nowrap",
          aria: { label: share.label }, data: { shareable_sheet_url: path }
        }
      end
    end
  end
end
