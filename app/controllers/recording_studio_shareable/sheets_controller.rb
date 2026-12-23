# frozen_string_literal: true

module RecordingStudioShareable
  class SheetsController < ApplicationController
    layout false

    def show
      session = params[:token].present? ? load_session_from_token : nil
      if session.nil?
        render html: empty_screen, layout: false
        return
      end

      render ShareSheet::Component.new(session: session, modal_id: ShareHelper::MODAL_ID), layout: false
    rescue ShareToken::Invalid, ShareContext::Rejected
      render ShareSheet::Component.new(session: rejected_session, modal_id: ShareHelper::MODAL_ID),
             layout: false,
             status: :forbidden
    end

    private

    def empty_screen
      modal = FlatPack::Modal::Component.new(id: ShareHelper::MODAL_ID, title: "Share", size: :md)
      modal.body { helpers.content_tag(:p, "Choose something to share.", class: "text-sm") }
      helpers.render(modal)
    end

    def rejected_session
      ShareSession.for(nil)
    end
  end
end
