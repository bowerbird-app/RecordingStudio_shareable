# frozen_string_literal: true

# Shareable stays opt-in. Do not enable it on a recordable from this initializer.
RecordingStudioShareable.configure do |config|
  config.public_base_url = "https://press.example"
  config.browser_path = ENV["CHROME_PATH"].presence || "/usr/bin/google-chrome"
  config.image_renderer = Rails.env.test? ? :fake : :ferrum
  config.authenticate_request = lambda do |controller|
    next if controller.request.env["warden"]&.user

    controller.redirect_to "/users/sign_in"
  end
  config.context_resolver = lambda do |recordable, context|
    next context unless recordable.is_a?(PressCoverage)

    context = context.dup
    context[:press_kit] ||= PressKit.find_by(name: CoverageShareDemo::KIT_NAME)
    context
  end
end
