# frozen_string_literal: true

module RecordingStudioShareable
  module VisualShare
    # JPEG preview with loading, error, and retry states.
    module Preview
      private

      def preview
        format = @session.format
        content_tag(:div, class: "overflow-hidden rounded-lg", **preview_data) do
          safe_join([preview_status, preview_image(format), preview_retry])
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

      def preview_status
        content_tag(
          :p,
          "Preparing image…",
          class: "text-sm",
          data: { recording_studio_shareable__share_target: "previewStatus" }
        )
      end

      def preview_image(format)
        tag.img(**preview_image_attributes(format))
      end

      def preview_image_attributes(format)
        {
          src: helpers.shareable_image_path(@session),
          alt: "#{@session.share_label} #{format.label} image",
          class: "mx-auto h-auto max-h-96 w-auto max-w-full",
          width: format.width,
          height: format.height,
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
    end
  end
end
