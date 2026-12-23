# frozen_string_literal: true

module RecordingStudioShareable
  module ShareModal
    # Share sheet: preview, then the copy button and service buttons.
    class Component < ViewComponent::Base
      def initialize(payload:, modal_id:, image_src: nil, image_alt: "")
        super()
        @payload = payload
        @modal_id = modal_id
        @image_src = image_src
        @image_alt = image_alt
      end

      def call
        return "".html_safe unless @payload.available?

        safe_join([render(modal), toast_region])
      end

      private

      def modal
        content = sheet_body
        FlatPack::Modal::Component.new(id: @modal_id, title: "Share", size: :md).tap do |sheet|
          sheet.body { content }
        end
      end

      def sheet_body
        render ShareModalBody::Component.new(
          payload: @payload,
          image_src: @image_src,
          image_alt: @image_alt
        )
      end

      def toast_region
        helpers.render(partial: "recording_studio_shareable/toasts")
      end
    end
  end
end
