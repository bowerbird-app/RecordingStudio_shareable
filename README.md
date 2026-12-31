# Recording Studio Shareable

Opt-in sharing for Recording Studio recordables. A host chooses which types can be shared. Shareable resolves one absolute public URL, builds social destination links, and can render social preview tags.

Publishable decides whether a recordable is public. Shareable only distributes an eligible URL. It does not grant access, and it does not duplicate publication rules.

The share sheet is built from FlatPack's button, copy button, modal, and tooltip. FlatPack has no `navigator.share` support yet, so this gem's Stimulus controller covers the device share button.

## Install

```ruby
gem "recording_studio", ">= 7.0", "< 8.0"
gem "recording_studio_shareable"
```

```bash
bundle install
bin/rails generate recording_studio_shareable:install
```

The gem has no migrations and no tables.

## Activation

Loading the gem registers `:shareable` and enables it on nothing. Opt in per recordable:

```ruby
class Page < ApplicationRecord
  recording_studio_recordable label: "Page", root: false, allowed_parent_types: ["Workspace"]

  include RecordingStudio::Capabilities::Shareable.to(
    public_url: ->(page) { "/pages/#{page.id}" }
  )
end
```

`.to` wraps `RecordingStudio::Capabilities.include_for`. Do not call `enable_capability` yourself.

## URL resolution

`RecordingStudioShareable::SharePayload.for(recordable_or_recording)` returns the share decision.

1. The recordable type must have Shareable enabled. Otherwise the payload is unavailable.
2. If Publishable is enabled for that type, the URL is `published_url` and nothing else. Drafts, scheduled records, and unpublished records return nil from Publishable, and Shareable does not fall back to another URL. `payload.unavailable_reason` asks Publishable `scheduled?`, `draft?`, and `unpublished?` instead of reimplementing those windows. A draft or unpublished page says "Publish this page to share it". A scheduled page says "Scheduled for Tuesday 20 October at 9:00 AM. You can share it then.", formatting that publishable's `publish_at` in `Time.zone` with `I18n`. Anything else that is still unavailable, including a missing host URL when Publishable is off, says "This page has no public URL." An available payload has no reason.
3. Otherwise Shareable calls the host `public_url` callable from `.to`, from `SharePayload.for(..., public_url:)`, or from configuration.
4. Relative paths (starting with `/`) are prefixed with `public_base_url`. Absolute `http` and `https` URLs are left as they are.
5. Blank values, non-http(s) values, and URLs whose path or query contains `active_storage`, `publishable/preview`, or `recording_studio` are rejected. Preview and admin routes are never share links.

```ruby
RecordingStudioShareable.configure do |config|
  config.public_base_url = "https://press.example"
  config.destinations = %i[copy native linkedin x facebook email]
  config.public_url = ->(recordable) { recordable.try(:public_path) }
  config.title = ->(recordable) { recordable.try(:title) }
  config.description = ->(recordable) { recordable.try(:description) }
  config.image = ->(_recordable) { "https://cdn.example/card.png" }
end
```

`public_base_url` is also read from `config/recording_studio_shareable.yml` or `Rails.application.config.x.recording_studio_shareable`.

## Title, description, and image

Title uses the first present value: an override, Publishable `social_title`, Publishable `seo_title`, `title`, `name`, then the recordable type label.

Description uses an override, `social_description`, `seo_description`, then `description`. A missing description is fine.

Image is a host-supplied absolute `https` URL only. Relative paths, `http` URLs, and Active Storage URLs are dropped. Publishable social images are not read, because those resolve through Attachable preview paths.

Pass a recording when you want Publishable text fallbacks. `current_publishable` is read from the recording, or from the recordable when it responds to that method.

## Destinations

The default list is `copy`, `native`, `linkedin`, `x`, `facebook`, and `email`. Narrow it in configuration, in `.to(destinations:)`, or as a `SharePayload` override.

Social links are normal share endpoints, with query values encoded by `URI.encode_www_form`:

- LinkedIn: `https://www.linkedin.com/sharing/share-offsite/?url=`
- X: `https://twitter.com/intent/tweet?url=&text=`
- Facebook: `https://www.facebook.com/sharer/sharer.php?u=`
- Email: `mailto:?subject=&body=`

`copy` and `native` are destination names only. They do not have URLs. The device share button is labelled Share and appears only when `navigator.share` exists.

`payload.destination_urls` is empty when the payload is unavailable.

## Metadata

In a layout:

```erb
<%= shareable_head_tags(recording) %>
```

When Publishable is enabled for that recordable, the helper calls `publishable_head_tags` if the view has it, and otherwise renders nothing. That avoids a second set of canonical and Open Graph tags. When Publishable is not enabled, the helper emits canonical, `og:title`, `og:description`, `og:url`, `og:image`, and the matching `twitter:*` tags from the payload. Missing description or image omits those tags. An unavailable payload renders nothing.

## Security

Shareable distributes a URL. It does not call `RecordingStudioAccessible.authorized?`, and it does not make a draft reachable. If Publishable is enabled and `published_url` is blank or unsafe, sharing stays off even if the host also supplied a direct URL.

## Share UI

The gem renders the sheet with FlatPack primitives so it can move to FlatPack's share button later.

- `RecordingStudioShareable::ShareButton::Component` opens the modal. `when_unavailable:` defaults to `:hide`, which renders nothing. `:disable` renders a disabled FlatPack button and a FlatPack tooltip with `unavailable_reason`. The disabled control has `aria-disabled`, stays reachable from the keyboard, points at the tooltip with `aria-describedby`, and contains no URL.
- `RecordingStudioShareable::ShareModal::Component` shows the preview, the copy button, device share, and service buttons.
- `share_button(record)` opens one lazy FlatPack modal for the page. Use it when a list has many share buttons.
- `RecordingStudioShareable::CopyLink::Component` is a full-width primary `FlatPack::CopyButton` labelled "Copy link". `text:` is the URL it copies. The button shows "Copied" for a short time.
- `RecordingStudioShareable::ShareLinks::Component` builds LinkedIn, X, Facebook, and email buttons with FlatPack icons. Those stay secondary and full width.
- `recording-studio-shareable--share` reveals the device share button only when `navigator.share` exists.

A share with no artwork component keeps this simple sheet: preview, Copy link, LinkedIn, X, Facebook, and Email.

The dummy app opts `Page` into Shareable and Publishable. Sign in and open `/press` for the public page. `shareable_head_tags` defer to Publishable there. `/pages` is an admin list of a published page, a draft, and a scheduled page, each with the share button in `:disable` mode. `/coverage` is the visual share demo. Its named shares use the FlatPack `linkedin`, `instagram`, `x`, `facebook`, and `pinterest` marks. `Folder` stays unshared.

## Named shares and JPEG export

A recordable can declare more than one named share. Each share has a label, optional FlatPack icon name, optional URL, optional artwork ViewComponent, format list, caption, and handles. `icon:` accepts any FlatPack icon, including brand marks such as `linkedin`, `instagram`, `pinterest`, and `x`. The visual sheet shows named shares as icon-only FlatPack buttons in a FlatPack OverflowRow. Brand marks render as color icons when FlatPack supports them. Other icons, including the default `share` mark and Heroicons such as `megaphone`, stay monochrome. Each switcher button keeps the share name as the accessible label and a native `title` tooltip. Formats use icon-only FlatPack SegmentedButtons at the top of the right aside. Each segment shows the preset aspect-ratio icon, keeps the format name as the accessible label, and uses a native `title` tooltip. A share with no `icon:` uses `share`. Hosts that render those format icons need FlatPack `v0.5.38` or newer. Hosts that want the color brand marks need FlatPack `v0.5.39` or newer. Hosts that render the visual share modal need FlatPack `v0.5.41` or newer.

```ruby
include RecordingStudio::Capabilities::Shareable.to(
  default_share: :announcement,
  shares: {
    article: { label: "Article", url: ->(coverage) { coverage.public_path } },
    announcement: {
      label: "Announcement",
      icon: "megaphone",
      url: nil,
      component: CoverageArtwork::Component,
      formats: %i[story square],
      caption: ->(coverage, context) { coverage.title },
      handles: ["@studio"]
    }
  }
)
```

Artwork components receive `recordable:`, `format:`, and `context:`. Formats are fixed presets owned by Shareable:

- `:story` is 1080 × 1920 and uses the `aspect-tall` icon
- `:portrait` is 1080 × 1350 and uses the `aspect-portrait` icon
- `:square` is 1080 × 1080 and uses the `aspect-square` icon
- `:landscape` is 1200 × 630 and uses the `aspect-landscape` icon

A share with artwork and no URL is valid. URL shares still follow the Publishable-first rule.

```erb
<%= share_button(@coverage, share: :announcement, format: :story, context: { press_kit: @press_kit }) %>
<%= share_button(@coverage, shares: [:article, :coverage, :announcement], when_unavailable: :disable) %>
```

`context:` is signed on the server. Later requests restore those records by type and id. Shareable does not call Accessible. The host decides what HTML, URLs, captions, and handles to pass in.

Mount the engine so the lazy sheet, HTML preview, and JPEG endpoints can answer:

```ruby
mount RecordingStudioShareable::Engine, at: "/recording_studio_shareable"
```

`share_button` opens one FlatPack modal. Share opens that modal immediately and shows a FlatPack skeleton while the sheet loads. A visual share puts the icon-only format switcher, HTML preview, Download image, and Copy image in the tinted right modal aside. The preview is a sandboxed iframe of the artwork HTML, scaled to the selected format. Opening the modal or switching format does not render a JPEG, and the iframe is the only `GET preview` for that format. The preview document posts a ready message to the parent. The sheet accepts that message only from the preview iframe window. A 403 or 503 preview never posts the message, so the sheet shows the error state. Clicking another format or named share selects that control immediately, hides the stale preview, and resizes the preview to the clicked format. A later click aborts the previous sheet request. If the sheet or preview fails, the sheet shows "This image could not be loaded." and Try again. Download image and Copy image sit centered under the preview at their natural width. While a JPEG is generated for Download image or Copy image, that control swaps to a FlatPack loading button. The left body, under the Share header and Close button, shows named shares, an editable caption, and native share. When a public URL exists, Copy link sits in the modal top bar beside Close. Copy caption and one compose button sit in a right-justified row under the textarea. Copy caption appears only when a caption exists. The compose button appears when the selected share maps to X, LinkedIn, Facebook, Pinterest, or email. LinkedIn, Facebook, and Pinterest need a public URL that already passed Shareable URL safety. X and email can use the caption, the public URL, or both. Instagram has no compose button. Editing the caption updates the X, Pinterest, and email compose links. The visual sheet does not print the URL or handle copy buttons. A link-only share stays a single column.

## Host enrichment

```ruby
RecordingStudioShareable.configure do |config|
  config.context_resolver = ->(recordable, context) {
    context[:press_kit] ||= PressKit.find_by(coverage: recordable)
    context
  }
end
```

## Optional Ferrum setup

Link-only hosts do not need Ferrum or Chromium. Visual shares do.

```ruby
gem "ferrum"
```

```ruby
RecordingStudioShareable.configure do |config|
  config.image_renderer = :ferrum
  config.jpeg_quality = 85
  config.browser_path = ENV["CHROME_PATH"]
end
```

The visual sheet preview loads the artwork HTML from an authenticated preview endpoint and scales it in a sandboxed iframe. That preview does not start Chromium. Shareable caches the wrapped preview HTML in `Rails.cache`. A cache hit does not call `render_to_string`. Shareable renders a JPEG only when someone downloads, copies, or uses the device share sheet. It paints the artwork HTML at the preset viewport, waits for fonts and images, writes a JPEG, and caches it in `Rails.cache`. Each process keeps one warm Chromium browser and opens a fresh page per JPEG. Chromium has up to 30 seconds to start. There are no Shareable tables and no background jobs.

Artwork HTML may define `window.__shareableReady` as a function. After fonts and images settle, Ferrum calls that function and waits for its returned promise, using whatever time remains on `renderer_timeout`. When the hook finishes, Chromium paints two animation frames before the screenshot. A missing hook skips that wait. A hook timeout or error still screenshots the current page. The HTML preview waits for the same fonts and images, then calls `window.__shareableReady` when that function exists.

JPEG cache keys include the recordable type and id, `cache_key_with_version` or `updated_at`, share, format, signed context versions, JPEG quality, and a digest of the artwork component class plus its source and sidecar template files. Preview HTML cache keys use the same identity, share, format, context, and artwork digest, plus a preview-wrapper version. They leave out JPEG quality, so a quality change does not bust HTML previews. A JPEG or preview cache hit does not call `render_to_string`. Inline, download, and preview responses send `Cache-Control: private, max-age=<image_cache_ttl>` and a strong `ETag`. A matching `If-None-Match` returns `304 Not Modified`. They stay private because the host `authenticate_request` still gates the sheet, preview, and JPEG endpoints.

If a host changes artwork from an attached file or other external state without bumping the recordable `updated_at`, touch the recordable or include a versioned context record so the cache key changes.

## Not built yet

FlatPack does not ship `navigator.share` itself. This gem's Stimulus controller covers that until a FlatPack share button replaces `ShareButton`.

## Dummy app pins

The dummy app pins these GitHub tags:

| Gem | Tag |
| --- | --- |
| RecordingStudio | dummy GitHub tag `v7.17.0` |
| Accessible | dummy GitHub tag `v0.70.0` |
| API | dummy GitHub tag `v1.33.0` |
| Attachable | dummy GitHub tag `v0.49.2` |
| Cache | dummy GitHub tag `v0.10.0` |
| FlatPack | dummy GitHub tag `v0.5.42` |
| Icons | dummy GitHub tag `v0.5.0` |
| Logs | dummy GitHub tag `v0.9.0` |
| Metrics | dummy GitHub tag `v0.11.1` |
| Moveable | dummy GitHub tag `v6.1.1` |
| Publishable | dummy GitHub tag `v1.18.1` |
| Root Switchable | dummy GitHub tag `v0.22.1` |
| Trashable | dummy GitHub tag `v1.3.4` |

Publishable is not a dependency of this gem. The dummy app bundles it, with Attachable, so the page list can show real publish states. Publishable 1.18 and Attachable 0.49 depend on the API engine, which pulls Logs, Moveable, and Trashable. Root Switchable stays on dummy GitHub tag `v0.22.1`. FlatPack is pinned to `v0.5.42`. Accessible is on dummy GitHub tag `v0.70.0`. Create roots with `RecordingStudio.create_root_recording!(recordable, actor:)`. `root_recording_for` only finds an existing root. The dummy root switcher lists roots the signed-in actor can view, and the seed grants the demo admin owner access on each workspace.

Sign in to the dummy app with `admin@admin.com` / `Password`.
