# frozen_string_literal: true

module RecordingStudioShareable
  module VisualShare
    # JPEG preview with loading, error, and retry states.
    module Preview
      private

      def preview_aside
        content_tag(:div, class: "flex h-full min-h-0 flex-col gap-4") do
          safe_join([format_switcher, preview_stage, aside_actions].compact)
        end
      end

      def preview_stage
        content_tag(:div, class: "flex min-h-0 flex-1 flex-col items-center justify-center") do
          preview
        end
      end

      def preview
        format = @session.format
        content_tag(:div, class: "flex w-full flex-col items-center justify-center gap-3", **preview_data) do
          safe_join(
            [preview_skeleton(format), tag.img(**preview_image_attributes(format)), preview_status, preview_retry]
          )
        end
      end

      def preview_data
        {
          data: {
            recording_studio_shareable__share_target: "preview",
            recording_studio_shareable__share_image_url_value: helpers.shareable_image_path(@session)
          }
        }
      end

      def preview_skeleton(format)
        max_height = "var(--shareable-preview-max-height)"
        render FlatPack::Skeleton::Component.new(
          variant: :rectangle, shimmer: true,
          class: "mx-auto max-h-[32vh] max-w-full shadow-md md:max-h-[62vh] " \
                 "[--shareable-preview-max-height:32vh] md:[--shareable-preview-max-height:62vh]",
          style: "aspect-ratio: #{format.aspect_ratio}; " \
                 "width: min(100%, calc(#{max_height} * #{format.width} / #{format.height})); " \
                 "height: auto; max-width: 100%; max-height: #{max_height}",
          data: { recording_studio_shareable__share_target: "previewSkeleton" }
        )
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

      def preview_image_attributes(format)
        {
          src: helpers.shareable_image_path(@session),
          alt: "#{@session.share_label} #{format.label} image",
          class: "mx-auto h-auto max-h-[32vh] w-auto max-w-full rounded-xl object-contain shadow-md md:max-h-[62vh]",
          width: format.width,
          height: format.height,
          hidden: true,
          data: preview_image_data
        }
      end

      def preview_image_data
        {
          recording_studio_shareable__share_target: "previewImage",
          action: "load->recording-studio-shareable--share#previewLoaded " \
                  "error->recording-studio-shareable--share#previewFailed"
        }
      end

      def preview_retry
        content_tag(:div, hidden: true, data: { recording_studio_shareable__share_target: "previewRetry" }) do
          render FlatPack::Button::Component.new(
            text: "Try again",
            style: :secondary,
            data: { action: "click->recording-studio-shareable--share#retryPreview" }
          )
        end
      end

      def aside_actions
        content_tag(:div, class: "mt-auto flex flex-wrap items-center justify-center gap-2") do
          safe_join([download_action, copy_image_action])
        end
      end

      def download_action
        render FlatPack::Button::Component.new(
          text: "Download image",
          icon: "arrow-down-tray",
          style: :primary,
          size: :md,
          href: helpers.shareable_image_path(@session, download: true),
          aria: { label: "Download image" }
        )
      end

      def copy_image_action
        render FlatPack::Button::Component.new(
          text: "Copy image",
          icon: "clipboard-document",
          style: :secondary,
          size: :md,
          aria: { label: "Copy image" },
          data: { action: "click->recording-studio-shareable--share#copyImage" }
        )
      end
    end
  end
end
