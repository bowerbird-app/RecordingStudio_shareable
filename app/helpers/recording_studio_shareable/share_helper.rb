# frozen_string_literal: true

module RecordingStudioShareable
  # Host views call share_button. Existing ShareButton::Component stays available.
  module ShareHelper
    MODAL_ID = "shareable-sheet"

    def share_button(subject, share: nil, shares: nil, format: nil, context: nil, when_unavailable: :hide)
      session = ShareSession.for(
        subject,
        share: share,
        shares: shares,
        format: format,
        context: context
      )
      button = render_share_trigger(session, when_unavailable: when_unavailable)
      modal = render_lazy_share_modal
      safe_join([button, modal].compact)
    end

    def shareable_sheet_path(session, share: nil, format: nil)
      payload = session.token_payload
      payload["share"] = share.to_s if share
      payload["format"] = format.to_s if format
      recording_studio_shareable.sheet_path(token: ShareToken.generate(payload))
    end

    def shareable_image_path(session, download: false)
      helper = download ? :download_image_path : :image_path
      recording_studio_shareable.public_send(helper, token: session.token)
    end

    def shareable_preview_path(session)
      recording_studio_shareable.preview_path(token: session.token)
    end

    private

    def render_share_trigger(session, when_unavailable:)
      if session.available?
        render FlatPack::Button::Component.new(**enabled_share_button_options(session))
      elsif when_unavailable.to_sym == :disable
        render_disabled_share_button(session)
      else
        "".html_safe
      end
    end

    def enabled_share_button_options(session)
      share_button_chrome.merge(data: share_button_data(session))
    end

    def share_button_chrome
      {
        text: "Share",
        icon: "share",
        style: :secondary,
        size: :md,
        aria: { label: "Share this page", haspopup: "dialog", controls: MODAL_ID }
      }
    end

    def share_button_data(session)
      { shareable_sheet_url: shareable_sheet_path(session) }
    end

    def render_disabled_share_button(session)
      payload = session.payload
      render ShareButton::Component.new(
        payload: payload,
        modal_id: MODAL_ID,
        when_unavailable: :disable
      )
    end

    def render_lazy_share_modal
      return if share_modal_rendered?

      self.share_modal_rendered = true
      render LazyShareModal::Component.new(modal_id: MODAL_ID)
    end

    def share_modal_rendered?
      @share_modal_rendered == true
    end

    def share_modal_rendered=(value)
      @share_modal_rendered = value
    end
  end
end
