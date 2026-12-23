# frozen_string_literal: true

module RecordingStudioShareable
  module LazyShareModal
    # Placeholder modal. The share button swaps in the rendered sheet.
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
          sheet.body { content_tag(:p, "Preparing share…", class: "text-sm") }
        end
      end
    end
  end
end
