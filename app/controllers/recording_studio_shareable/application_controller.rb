# frozen_string_literal: true

module RecordingStudioShareable
  class ApplicationController < ActionController::Base
    protect_from_forgery with: :exception
    layout "application"
    helper RecordingStudioShareable::ShareHelper
    before_action :authenticate_share_request

    private

    def authenticate_share_request
      hook = RecordingStudioShareable.configuration.authenticate_request
      hook&.call(self)
    end

    def load_session_from_token
      payload = ShareToken.verify(params[:token])
      subject = SubjectLookup.find(payload)
      raise ShareToken::Invalid, "share subject is missing" if subject.nil?

      ShareSession.for(
        subject,
        share: payload["share"],
        shares: payload["shares"],
        format: payload["format"],
        context_references: payload["context"]
      )
    end
  end
end
