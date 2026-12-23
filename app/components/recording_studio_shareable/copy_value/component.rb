# frozen_string_literal: true

module RecordingStudioShareable
  module CopyValue
    # Compact FlatPack copy control for a caption, handle, or other short string.
    class Component < ViewComponent::Base
      def initialize(text:, label:)
        super()
        @text = text
        @label = label
      end

      def call
        content_tag(:div, class: "w-full [&>span]:w-full [&>span>button]:w-full") do
          render FlatPack::CopyButton::Component.new(
            text: @text,
            label: @label,
            style: :secondary,
            size: :md
          )
        end
      end
    end
  end
end
