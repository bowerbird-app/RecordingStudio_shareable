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
        path = helpers.shareable_sheet_path(@session, share: share.key, format: @session.format.key)
        button = FlatPack::Button::Component.new(**share_switcher_options(share, selected, path))
        attach_color_brand_icon(button, share.icon)
        render button
      end

      def attach_color_brand_icon(button, icon)
        return unless color_brand_icon?(icon)

        button.with_leading { color_brand_icon(icon) }
      end

      def color_brand_icon(icon)
        content_tag(:span, class: "inline-flex items-center justify-center") do
          render FlatPack::Shared::IconComponent.new(name: icon, size: :md, color: true)
        end
      end

      def share_switcher_options(share, selected, path)
        options = {
          text: share.label, icon_only: true, title: share.label,
          style: selected ? :primary : :secondary,
          size: :md, current: selected, href: path,
          class: "shrink-0 whitespace-nowrap",
          aria: { label: share.label }, data: { shareable_sheet_url: path }
        }
        options[:icon] = share.icon unless color_brand_icon?(share.icon)
        options
      end

      def color_brand_icon?(name)
        FlatPack::BrandIcons.color?(name)
      end
    end
  end
end
