class PressCoverage < ApplicationRecord
  recording_studio_recordable label: "Coverage", root: false, allowed_parent_types: [ "Workspace", "Folder" ]

  include RecordingStudio::Capabilities::Shareable.to(
    default_share: :announcement,
    shares: {
      article: {
        label: "LinkedIn",
        icon: "linkedin",
        url: ->(coverage) { "https://press.example/coverage/#{coverage.id}" },
        destinations: %i[copy linkedin x facebook email]
      },
      coverage: {
        label: "Instagram",
        icon: "instagram",
        component: CoverageArtwork::Component,
        formats: %i[story portrait square landscape],
        caption: lambda { |coverage, context|
          kit = context[:press_kit]
          handle = kit&.handle || "@bowerbirdstudio"
          "#{coverage.outlet} on #{coverage.title}. #{handle}"
        },
        handles: lambda { |_coverage, context|
          kit = context[:press_kit]
          [
            { label: kit&.handle || "@bowerbirdstudio", value: kit&.handle || "@bowerbirdstudio" },
            { label: "@nightowlpress", value: "@nightowlpress" }
          ]
        }
      },
      x: {
        label: "X",
        icon: "x",
        url: ->(coverage) { "https://press.example/coverage/#{coverage.id}" },
        component: CoverageArtwork::Component,
        formats: %i[story square],
        caption: ->(coverage, _context) { coverage.title }
      },
      facebook: {
        label: "Facebook",
        icon: "facebook",
        url: ->(coverage) { "https://press.example/coverage/#{coverage.id}" },
        component: CoverageArtwork::Component,
        formats: %i[story square],
        caption: ->(coverage, _context) { coverage.title }
      },
      announcement: {
        label: "Pinterest",
        icon: "pinterest",
        url: ->(coverage) { "https://press.example/coverage/#{coverage.id}" },
        component: CoverageArtwork::Component,
        formats: %i[story square],
        caption: ->(coverage, _context) { "Print this: #{coverage.title}" },
        handles: [ { label: "@bowerbirdstudio", value: "@bowerbirdstudio" } ],
        eligible: ->(coverage, _context) { coverage.printable? },
        unavailable_reason: "This coverage is not ready to print."
      }
    }
  )
end
