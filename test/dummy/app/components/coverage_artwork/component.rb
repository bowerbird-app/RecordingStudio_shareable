# frozen_string_literal: true

class CoverageArtwork::Component < ViewComponent::Base
  def initialize(recordable:, format:, context: {})
    super()
    @recordable = recordable
    @format = format
    @context = context.to_h
  end

  def call
    tag.div(style: canvas_style) do
      safe_join([kicker, headline, quote, footer])
    end
  end

  private

  def canvas_style
    [
      "box-sizing:border-box",
      "width:#{@format.width}px",
      "height:#{@format.height}px",
      "padding:#{padding}px",
      "display:flex",
      "flex-direction:column",
      "justify-content:space-between",
      "background:#{background}",
      "color:#f7f1e8",
      "font-family:Georgia,serif"
    ].join(";")
  end

  def padding
    @format.key == :landscape ? 48 : 72
  end

  def background
    @format.key == :square ? "#1f3a34" : "#1b2430"
  end

  def kicker
    tag.p(kicker_text, style: "margin:0;letter-spacing:0.16em;text-transform:uppercase;font-size:28px;font-family:sans-serif")
  end

  def kicker_text
    [@recordable.outlet, @format.label].compact.join(" · ")
  end

  def headline
    tag.h1(@recordable.title, style: "margin:0;font-size:#{headline_size}px;line-height:1.1")
  end

  def headline_size
    case @format.key
    when :story then 84
    when :landscape then 56
    else 72
    end
  end

  def quote
    tag.p(@recordable.quote, style: "margin:0;font-size:36px;line-height:1.35")
  end

  def footer
    tag.p(footer_text, style: "margin:0;font-size:28px;font-family:sans-serif")
  end

  def footer_text
    kit = @context[:press_kit] || @context["press_kit"]
    handle = kit.respond_to?(:handle) ? kit.handle : "@bowerbirdstudio"
    "#{handle} · #{@format.width}×#{@format.height}"
  end
end
