# frozen_string_literal: true

module RecordingStudioShareable
  module VisualShare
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
          safe_join([preview_frame(format), preview_status, preview_retry])
        end
      end

      def preview_data
        { aria: { busy: true },
          data: { recording_studio_shareable__share_target: "preview",
                  recording_studio_shareable__share_image_url_value: helpers.shareable_image_path(@session) } }
      end

      def preview_frame(format)
        content_tag(:div, class: preview_stage_class, style: preview_stage_style(format),
                          data: { recording_studio_shareable__share_target: "previewStage" }) do
          tag.iframe(**preview_iframe_attributes(format))
        end
      end

      def preview_stage_class
        "relative mx-auto max-h-[32vh] max-w-full overflow-hidden rounded-xl shadow-md md:max-h-[62vh] " \
          "[--shareable-preview-max-height:32vh] md:[--shareable-preview-max-height:62vh]"
      end

      def preview_stage_style(format)
        max_height = "var(--shareable-preview-max-height)"
        "aspect-ratio: #{format.aspect_ratio}; " \
          "width: min(100%, calc(#{max_height} * #{format.width} / #{format.height})); " \
          "height: auto; max-width: 100%; max-height: #{max_height}"
      end

      def preview_iframe_attributes(format)
        path = helpers.shareable_preview_path(@session)
        { title: "#{@session.share_label} #{format.label} preview",
          width: format.width, height: format.height, sandbox: "allow-scripts", tabindex: "-1",
          hidden: true,
          class: "pointer-events-none absolute left-0 top-0 border-0",
          style: "width: #{format.width}px; height: #{format.height}px; transform-origin: top left;",
          data: { preview_src: path, recording_studio_shareable__share_target: "previewFrame",
                  action: "load->recording-studio-shareable--share#previewFrameLoaded " \
                          "error->recording-studio-shareable--share#previewFailed" } }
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

      def aside_actions
        content_tag(:div, class: "mt-auto flex flex-wrap items-center justify-center gap-2") do
          safe_join([download_action, loading_action("Download image", :primary, "downloadLoading", "arrow-down-tray"),
                     copy_image_action, loading_action("Copy image", :secondary, "copyLoading", "clipboard-document")])
        end
      end

      def download_action
        render FlatPack::Button::Component.new(
          text: "Download image", icon: "arrow-down-tray", icon_only: :below_md, style: :primary, size: :md,
          href: helpers.shareable_image_path(@session, download: true),
          aria: { label: "Download image" },
          data: { turbo: false,
                  recording_studio_shareable__share_target: "downloadButton",
                  action: "click->recording-studio-shareable--share#downloadImage" }
        )
      end

      def copy_image_action
        render FlatPack::Button::Component.new(
          text: "Copy image", icon: "clipboard-document", icon_only: :below_md, style: :secondary, size: :md,
          aria: { label: "Copy image" },
          data: { recording_studio_shareable__share_target: "copyButton",
                  action: "click->recording-studio-shareable--share#copyImage" }
        )
      end

      def loading_action(text, style, target, icon)
        render FlatPack::Button::Component.new(
          text: text, icon: icon, icon_only: :below_md, style: style, size: :md, loading: true, hidden: true,
          data: { recording_studio_shareable__share_target: target }
        )
      end
    end
  end
end
