# frozen_string_literal: true

module RecordingStudioShareable
  module ShareSheet
    # Full modal for the lazy sheet. Visual shares split with a right aside.
    class Component < ViewComponent::Base
      COPY_LINK_NAV_BUCKET = :share_modal

      def initialize(session:, modal_id:)
        super()
        @session = session
        @modal_id = modal_id
      end

      def call
        return unavailable_modal unless @session.available?
        return simple_modal unless @session.visual?

        visual_modal
      end

      private

      def unavailable_modal
        stacked_modal do
          render FlatPack::Alert::Component.new(
            description: @session.unavailable_reason.presence || "This cannot be shared yet.",
            style: :warning
          )
        end
      end

      def simple_modal
        stacked_modal do
          render ShareModalBody::Component.new(payload: @session.payload)
        end
      end

      def visual_modal
        register_copy_link
        modal = visual_shell
        modal.aside { render VisualShare::Component.new(session: @session, part: :aside) }
        modal.body { helpers.safe_join([render(VisualShare::Component.new(session: @session)), toast]) }
        render modal
      end

      def visual_shell
        FlatPack::Modal::Component.new(
          id: @modal_id,
          title: "Share",
          size: :"2xl",
          scroll: :page,
          aside_position: :right,
          aside_width: :half,
          page_nav: true, page_nav_from: COPY_LINK_NAV_BUCKET,
          data: visual_stimulus_data
        )
      end

      def register_copy_link
        return if @session.url.blank?

        helpers.register_page_nav(
          component: copy_link_button, role: :secondary, into: COPY_LINK_NAV_BUCKET
        )
      end

      def copy_link_button
        FlatPack::CopyButton::Component.new(
          text: @session.url, label: "Copy link", style: :ghost, size: :md
        )
      end

      def stacked_modal(&block)
        modal = FlatPack::Modal::Component.new(id: @modal_id, title: "Share", size: :md)
        modal.body { helpers.safe_join([capture(&block), toast]) }
        render modal
      end

      def visual_stimulus_data
        {
          controller: "recording-studio-shareable--share",
          recording_studio_shareable__share_url_value: @session.url.to_s,
          recording_studio_shareable__share_title_value: @session.title.to_s,
          recording_studio_shareable__share_text_value: @session.caption.to_s,
          recording_studio_shareable__share_image_url_value: helpers.shareable_image_path(@session),
          recording_studio_shareable__share_filename_value: @session.download_filename
        }
      end

      def toast
        helpers.render(partial: "recording_studio_shareable/toasts")
      end
    end
  end
end
