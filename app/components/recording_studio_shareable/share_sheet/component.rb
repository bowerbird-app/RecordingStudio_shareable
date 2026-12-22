# frozen_string_literal: true

module RecordingStudioShareable
  module ShareSheet
    # Body of the lazy modal. Link-only shares keep the original sheet.
    class Component < ViewComponent::Base
      def initialize(session:, modal_id:)
        super()
        @session = session
        @modal_id = modal_id
      end

      def call
        return unavailable_screen unless @session.available?
        return simple_screen unless @session.visual?

        visual_screen
      end

      private

      def unavailable_screen
        screen("Share") do
          render FlatPack::Alert::Component.new(
            description: @session.unavailable_reason.presence || "This cannot be shared yet.",
            style: :warning
          )
        end
      end

      def simple_screen
        screen("Share") do
          render ShareModalBody::Component.new(payload: @session.payload)
        end
      end

      def visual_screen
        screen("Share") do
          render VisualShare::Component.new(session: @session)
        end
      end

      def screen(title, &)
        body = capture(&)
        toast = helpers.render(partial: "recording_studio_shareable/toasts")
        render FlatPack::Modal::Screen.new(modal_id: @modal_id, title: title) do
          helpers.safe_join([body, toast])
        end
      end
    end
  end
end
