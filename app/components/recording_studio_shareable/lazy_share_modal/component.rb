# frozen_string_literal: true

module RecordingStudioShareable
  module LazyShareModal
    class Component < ViewComponent::Base
      def initialize(modal_id:)
        super()
        @modal_id = modal_id
      end

      def call
        content_tag(:div, data: { controller: "recording-studio-shareable--share", shareable_loader: true }) do
          render modal
        end
      end

      private

      def modal
        FlatPack::Modal::Component.new(
          id: @modal_id,
          title: "Share",
          size: :md
        ).tap do |sheet|
          sheet.body { pending_body }
        end
      end

      def pending_body
        safe_join([sheet_skeleton, preview_status, preview_retry])
      end

      def sheet_skeleton
        content_tag(:div, safe_join(skeleton_shapes), **skeleton_attributes)
      end

      def skeleton_attributes
        { class: "flex flex-col gap-3", aria: { busy: true },
          data: { recording_studio_shareable__share_target: "sheetSkeleton" } }
      end

      def skeleton_shapes
        [
          render(FlatPack::Skeleton::Component.new(variant: :title)),
          render(FlatPack::Skeleton::Component.new(variant: :text)),
          render(FlatPack::Skeleton::Component.new(variant: :text, width: "80%")),
          render(FlatPack::Skeleton::Component.new(variant: :rectangle))
        ]
      end

      def preview_status
        content_tag(
          :p,
          "This image could not be loaded.",
          class: "text-sm",
          hidden: true,
          data: { recording_studio_shareable__share_target: "previewStatus" }
        )
      end

      def preview_retry
        content_tag(:div, hidden: true, data: { recording_studio_shareable__share_target: "previewRetry" }) do
          render FlatPack::Button::Component.new(
            text: "Try again", style: :secondary,
            data: { action: "click->recording-studio-shareable--share#retryPreview" }
          )
        end
      end
    end
  end
end
