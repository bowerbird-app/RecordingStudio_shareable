# frozen_string_literal: true

module RecordingStudioShareable
  module LazyShareModal
    # One navigable FlatPack modal. Buttons load a sheet into it on open.
    class Component < ViewComponent::Base
      def initialize(modal_id:)
        super()
        @modal_id = modal_id
      end

      def call
        content_tag(:div, data: { controller: "recording-studio-shareable--share" }) do
          render modal
        end
      end

      private

      def modal
        FlatPack::Modal::Component.new(
          id: @modal_id,
          title: "Share",
          size: :lg,
          navigable: true,
          src: helpers.recording_studio_shareable.sheet_path
        )
      end
    end
  end
end
