# frozen_string_literal: true

require "uri"

module RecordingStudioShareable
  class ComposeIntent
    NETWORKS = {
      x: { label: "Post on X", icon: "x", needs_url: false },
      linkedin: { label: "Share on LinkedIn", icon: "linkedin", needs_url: true },
      facebook: { label: "Share on Facebook", icon: "facebook", needs_url: true },
      pinterest: { label: "Pin on Pinterest", icon: "pinterest", needs_url: true },
      email: { label: "Share by email", icon: "envelope", needs_url: false }
    }.freeze

    ICON_NETWORKS = {
      "x" => :x,
      "linkedin" => :linkedin,
      "facebook" => :facebook,
      "pinterest" => :pinterest,
      "envelope" => :email,
      "email" => :email
    }.freeze

    X = "https://x.com/intent/tweet"
    LINKEDIN = DestinationUrls::LINKEDIN
    FACEBOOK = DestinationUrls::FACEBOOK
    PINTEREST = "https://pinterest.com/pin/create/button/"

    attr_reader :network, :label, :icon, :href

    def self.for(share_key:, icon:, url:, caption:)
      network = network_for(share_key, icon)
      return unless network

      intent = new(network: network, url: url, caption: caption)
      intent if intent.href.present?
    end

    def self.network_for(share_key, icon)
      key = share_key&.to_sym
      return key if NETWORKS.key?(key)

      ICON_NETWORKS[icon.to_s]
    end

    def initialize(network:, url:, caption:)
      @network = network.to_sym
      @url = url.to_s.strip.presence
      @caption = caption.to_s.strip.presence
      config = NETWORKS.fetch(@network)
      @label = config[:label]
      @icon = config[:icon]
      @href = build_href(config)
    end

    def external?
      network != :email
    end

    private

    def build_href(config)
      return if config[:needs_url] && @url.blank?
      return if @url.blank? && @caption.blank?

      {
        x: x_href,
        linkedin: "#{LINKEDIN}?#{encode(url: @url)}",
        facebook: "#{FACEBOOK}?#{encode(u: @url)}",
        pinterest: pinterest_href,
        email: email_href
      }[network]
    end

    def x_href
      params = {}
      params[:text] = @caption if @caption
      params[:url] = @url if @url
      "#{X}?#{encode(params)}"
    end

    def pinterest_href
      params = { url: @url }
      params[:description] = @caption if @caption
      "#{PINTEREST}?#{encode(params)}"
    end

    def email_href
      subject = @caption || @url
      body = [@caption, @url].compact.uniq.join("\n")
      "mailto:?#{encode(subject: subject, body: body)}"
    end

    def encode(params)
      URI.encode_www_form(params)
    end
  end
end
