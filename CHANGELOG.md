# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.8.0] - 2026-12-31

### Changed
- Development and dummy GitHub pins moved to the current latest tags. Runtime gemspec floors are unchanged (`recording_studio` `>= 7.0, < 8.0`, `view_component` `>= 4.14, < 5`). These GitHub pins are development and dummy/test dependencies. This gem still does not declare a `flat_pack` runtime dependency.
- Root Gemfile: Recording Studio `v7.7.1` → `v7.17.0`, FlatPack `v0.5.41` → `v0.5.42`.
- Dummy addon pins: Accessible `v0.54.0` → `v0.70.0`, API `v1.15.0` → `v1.33.0`, Attachable `v0.32.1` → `v0.49.2`, Cache `v0.7.0` → `v0.10.0`, Icons `v0.4.1` → `v0.5.0`, Logs `v0.8.1` → `v0.9.0`, Metrics `v0.9.1` → `v0.11.1`, Moveable `v6.0.1` → `v6.1.1`, Publishable `v1.2.1` → `v1.18.1`, Root Switchable `v0.16.0` → `v0.22.1`, Trashable `v1.2.0` → `v1.3.4`. Dummy Recording Studio and FlatPack match the root pins.
- Touched GitHub pins now use `~> major.minor` with the tag.
- Dummy boot sets `RecordingStudioApi.configuration.root_type = "Workspace"`. API 1.26 raises at boot when the public API has no `root_type`.
- Dummy schema adds Publishable `first_published_at` and Attachable `rights_confirmed_at`, `rights_confirmed_by`, and `slot`.
- Security: lockfile-only dependency updates (root `nokogiri` 1.19.7 → 1.20.0, `puma` 8.1.0 → 8.2.1, `rack` 3.2.8 → 3.2.9, `simplecov` 1.3.2 → 1.3.3, `action_text-trix` 2.1.19 → 2.1.21, `crass` 1.0.8 → 1.0.10; dummy `nokogiri` 1.19.7 → 1.20.0). Root Puma pin loosened from exact `8.1.0` to `~> 8.1` so the patched 8.x release can resolve.

### Upgrade notes
- Hosts keep the gemspec floors. Dummy and development GitHub tags moved as listed above.
- Dummy hosts that load API 1.26 or newer need `config.root_type`. This dummy uses `Workspace`.
- Dummy hosts that load Publishable 1.7 or newer need the `first_published_at` column. Dummy hosts that load Attachable 0.39 or 0.46 need the rights-confirmation and slot columns.
- Rebuild the dummy stylesheet if the host Tailwind build does not already scan the new FlatPack utilities.

## [0.7.10] - 2026-12-24

### Changed
- Dummy and development lockfiles pin FlatPack `v0.5.41`.
- The visual share modal uses FlatPack's right aside. The preview, format switcher, Download image, and Copy image stay in the tinted aside. Named shares, caption, Copy caption, compose, and native share stay in the body under Share and Close. Below 768px the sheet stacks header, preview aside, controls body, then footer.
- The visual share modal puts Copy link in the top bar beside Close when a public URL exists. Copy caption and the compose button stay under the caption. An artwork-only share shows no Copy link.

### Upgrade notes
- The modal now sets `aside_position: :right`. Preview stays in `.flat-pack-modal__aside`. Controls stay in `.flat-pack-modal__body`.
- Hosts that render the visual share modal need FlatPack `v0.5.41` or newer. This gem still does not declare a `flat_pack` runtime dependency. Rebuild the stylesheet if the host Tailwind build does not already scan FlatPack modal header actions.

## [0.7.9] - 2026-12-24

### Changed
- Dummy and development lockfiles pin FlatPack `v0.5.39`.
- The visual share named-share switcher is icon-only. Brand marks render as FlatPack color icons. Non-brand icons stay monochrome. Each button keeps the share name as `aria-label` and a native `title` tooltip.

### Upgrade notes
- Hosts that want color brand marks on the visual share switcher need FlatPack `v0.5.39` or newer. This gem still does not declare a `flat_pack` runtime dependency. FlatPack `v0.5.39` needs no Tailwind rebuild and no `flat_pack:install` rerun.

## [0.7.8] - 2026-12-24

### Changed
- Share opens the FlatPack modal immediately and shows a FlatPack skeleton while the sheet loads.
- Opening a visual share or switching format loads `GET preview` once. The sandboxed preview posts `preview-ready`, and the sheet accepts it only when `event.source` is that iframe window.
- `PreviewCache` stores preview HTML in `Rails.cache`. A cache hit skips artwork rendering. Preview responses send a strong `ETag` and return `304 Not Modified`. The preview key includes `preview_wrapper_version` and omits JPEG quality.

### Fixed
- A failed sheet request replaces the opening skeleton with "This image could not be loaded." and Try again.

### Upgrade notes
- Hosts that render the lazy share modal should rebuild the stylesheet so the FlatPack skeleton utilities apply.
- Preview HTML cache keys omit JPEG quality and include a preview-wrapper version. Old preview entries miss once and refill. JPEG cache keys are unchanged.

## [0.7.7] - 2026-12-24

### Changed
- Dummy and development lockfiles pin FlatPack `v0.5.38`.
- Visual share format presets use FlatPack aspect-ratio icons: `aspect-tall`, `aspect-portrait`, `aspect-square`, and `aspect-landscape`.
- The visual share format switcher is icon-only at every breakpoint. Each segment keeps the format name as `aria-label` and a native `title` tooltip.

### Upgrade notes
- Hosts that render visual share format icons need FlatPack `v0.5.38` or newer. This gem still does not declare a `flat_pack` runtime dependency. FlatPack `v0.5.38` fixes SegmentedButtons icon rendering. It needs no Tailwind rebuild and no `flat_pack:install` rerun.

## [0.7.6] - 2026-12-24

### Changed
- Download image and Copy image buttons below the visual share preview, including their loading siblings, collapse to icon-only below `md` via FlatPack `icon_only: :below_md`.
- Dummy and gem lockfiles now resolve `rdoc` to `>= 8.2.0` for `GHSA-f2h7-gh53-jh39` and `GHSA-r7hm-9qmr-qfh4`.

### Upgrade notes
- Hosts that render visual shares should rebuild the stylesheet if FlatPack's `max-md:` button utilities are not already compiled.

## [0.7.5] - 2026-12-24

### Added
- Visual share previews load the artwork HTML from an authenticated preview endpoint and show it in a sandboxed iframe scaled to the selected format.
- Download image and Copy image swap to a FlatPack loading button while the JPEG is generated.

### Changed
- Opening a visual share or switching format no longer renders a JPEG. Chromium runs when someone downloads, copies, or uses device share.
- The visual preview no longer shows a JPEG image or a FlatPack skeleton shimmer.

### Upgrade notes
- Mounted engines now serve `GET preview` for the visual share HTML preview. Hosts that list engine paths in a CSP `frame-src` or `child-src` directive should allow that preview URL. The iframe uses `sandbox="allow-scripts"` and does not use `allow-same-origin`.
- Hosts that render visual shares should rebuild the stylesheet so the preview frame utilities apply.

## [0.7.4] - 2026-12-23

### Added
- Artwork HTML can define `window.__shareableReady`. Ferrum runs that hook after fonts and images settle, then waits two animation frames before the JPEG screenshot. The hook shares the remaining renderer timeout. A timeout or error still screenshots the current page.

### Changed
- Format and named-share clicks in the visual share modal update the selected control and show the format-sized skeleton immediately. A superseded sheet request and JPEG preview load are aborted.
- JPEG responses send `Cache-Control: private` and a strong `ETag`. A matching `If-None-Match` returns `304 Not Modified`.
- A cached JPEG is reused without rendering the artwork HTML again. The cache key uses a cheap artwork source digest instead of the rendered HTML.
- Ferrum keeps one warm Chromium process per worker and opens a fresh page for each JPEG.

### Upgrade notes
- Hosts that render visual shares should rebuild the stylesheet only if they skipped the `0.7.3` skeleton rebuild.
- JPEG cache keys changed. Old `Rails.cache` entries miss once and refill. Hosts that change artwork from files or attachments without bumping the recordable `updated_at` (or `cache_key_with_version`) should touch the recordable or pass a versioned context record.
- Each Puma worker keeps one warm Chromium process. Budget RAM for that process in addition to `renderer_concurrency` pages.
- Hosts that auto-size artwork after web fonts load can define `window.__shareableReady`. No change is required when the hook is absent.

## [0.7.3] - 2026-12-23

### Added
- Visual share previews show a FlatPack skeleton shimmer sized to the selected format while the JPEG loads.

### Changed
- The visual share preview keeps the image hidden until it loads. A failed JPEG shows "This image could not be loaded." and Try again, without the loading shimmer.

### Upgrade notes
- Hosts that render visual shares should rebuild the stylesheet so the FlatPack skeleton shimmer utilities and the preview max-height tokens apply. FlatPack `v0.5.34` already ships the skeleton tokens and `fp-skeleton-shimmer` animation.

## [0.7.2] - 2026-12-23

### Added
- Named shares, optional artwork ViewComponents, and JPEG export at the story, portrait, square, and landscape presets.
- `share_button` helper with one lazy FlatPack modal. Link-only shares keep the original sheet. Visual shares put the JPEG preview in the left modal aside.
- Optional Ferrum renderer and `Rails.cache` for on-demand JPEGs. No migrations.
- Named shares accept an optional `icon:` FlatPack icon name, including brand marks. Visual share and format switchers are FlatPack icon buttons.
- The visual share switcher is a FlatPack button row with each named share's icon and label. Format buttons keep the icon and label.
- Simple share destinations show FlatPack brand icons for LinkedIn, X, and Facebook, and the `envelope` icon for Email.
- The visual share switcher uses FlatPack OverflowRow. The selected share can show one compose button for X, LinkedIn, Facebook, Pinterest, or email.

### Changed
- Dummy lockfile pins Brakeman `8.1.1`, Puma `8.2.0`, Rack `3.2.9`, and the related Kamal/net-ssh updates. Dummy Puma is `>= 8.1.2`. Development Ruby is `3.3.14`.
- Dummy and development lockfiles pin FlatPack `v0.5.34`. Dummy importmap pins FlatPack `focus_trap`, `click_outside`, `positioning`, `remote_query`, and `reorder_items`, and drops the removed `flat_pack/heroicons` pin.
- Visual share sheets use the FlatPack modal aside. Link-only sheets stay single-column.
- The visual aside holds the format switcher, JPEG preview, Download image, and Copy image. Download image and Copy image sit centered under the preview at their natural width. The right column shows an editable caption. Copy link, Copy caption, and one compose button sit in a right-justified row under the textarea. Copy caption copies the current textarea value. The visual sheet does not print the URL or handle copy buttons.
- Visual share modal buttons use FlatPack `size: :md`, including the named-share switcher, format switcher, and copy buttons.
- Dummy announcement coverage has a public URL so the visual sheet can show Copy link. Instagram coverage still has no URL.
- Dummy coverage shares use the `linkedin`, `instagram`, `x`, `facebook`, and `pinterest` marks so the visual sheet can show FlatPack brand icons and compose buttons.
- Ferrum waits up to 30 seconds for Chromium to start, instead of Ferrum's 10 second default.

### Upgrade notes
- Existing `Shareable.to(public_url:)`, `SharePayload`, `shareable_head_tags`, and `ShareButton::Component` stay compatible.
- Hosts that want JPEG export add `gem "ferrum"` and install Chromium. Link-only hosts do not.
- Mount the engine if you use `share_button`, because the lazy sheet and JPEG endpoints live on engine routes.
- Hosts on FlatPack `v0.5.34` need the current FlatPack importmap pins, including `flat_pack/focus_trap` and `flat_pack/click_outside` for the share modal. Rebuild the host stylesheet so the modal aside tokens apply.
- `share_button` no longer uses a navigable modal frame. The sheet response is a full modal.
- Named share `icon:` values can be Heroicons or FlatPack brand marks. No migration.

## [0.7.1] - 2026-11-18

### Changed
- Root and dummy lockfiles pin Recording Studio `v7.7.1` and FlatPack `v0.1.378`.
- Dummy addon pins: Accessible `v0.54.0`, API `v1.15.0`, Attachable `v0.32.1`, Cache `v0.7.0`, Icons `v0.4.1`, Logs `v0.8.1`, Metrics `v0.9.1`, Moveable `v6.0.1`, Publishable `v1.2.1`, Trashable `v1.2.0`. Root Switchable stays `v0.16.0`.
- Dummy app has a minimal `config/recording_studio_api.yml` (`shared: {}`). API 1.12 and newer raise at boot when that file is missing.
- Dummy `recordable_types` no longer lists `RecordingStudioApi::AdminApi`. API 1.15 declares that model only when an admin root is configured. This dummy still sets `admin_root_recordable_type_names` to an empty list.

### Upgrade notes
- The gemspec requirement stays `recording_studio` `>= 7.0, < 8.0`. Development pins are Recording Studio `v7.7.1` and FlatPack `v0.1.378`.
- Hosts that load API 1.12 or newer need `config/recording_studio_api.yml`. `shared: {}` is enough to boot.
- This dummy does not include the Recording Studio 7.4, 7.5, or 7.7 root-index migrations.

## [0.7.0] - 2026-11-15

### Changed
- Gemspec `recording_studio` requirement is `>= 7.0, < 8.0` (was `~> 4.2`).
- Root and dummy lockfiles pin Recording Studio `v7.0.0`. The root Gemfile also pins FlatPack `v0.1.376`, because core 7 depends on FlatPack and FlatPack is not on RubyGems.
- Dummy addon pins: Accessible `v0.44.0`, API `v0.24.0`, Attachable `v0.28.0`, Moveable `v5.0.0`, Trashable `v0.17.0`, Publishable `v0.18.1`, Metrics `v0.9.0`, FlatPack `v0.1.376`, Cache `v0.6.3`, Icons `v0.2.1`, Logs `v0.8.0`, Root Switchable `v0.16.0`.
- Dummy writes go through `config.authorize_write`, which allows a write when an actor is present. Roots are created with `create_root_recording!(recordable, actor:)`. `root_recording_for` only finds an existing root.
- Dummy recordable types no longer include `RecordingStudioAttachable::Library` or `RecordingStudioAttachable::Placement`. Attachable 0.28 does not declare those types.
- Dummy recordable types include `RecordingStudioApi::AdminApi`, and `admin_root_recordable_type_names` is empty. API 0.24 declares that model on eager load against its default `AdminRoot` parent, which this dummy does not have.
- The dummy root switcher lists workspaces through `RecordingStudioAccessible.root_recordings_for` and grants the seeded admin owner access on each demo root. Root Switchable 0.16 refuses the switch page unless the actor can view the current root.
- The dummy authenticated layout opts in with `recording_studio_layout`. Devise still uses the application layout.
- Parent-recording lookup for a scheduled share reason uses `Recording.kept`.
- Dummy Puma pin is `8.1.0`. Dummy `msgpack` pin is `>= 1.8.7`.

### Upgrade notes
- Require `recording_studio` `>= 7.0, < 8.0`.
- Run the Recording Studio events migration that adds `recording_studio_events.root_recording_id` before creating events. Fresh dummy databases pick it up from `db/schema.rb`.
- Replace creating `root_recording_for` calls with `create_root_recording!(recordable, actor:)`. Leave lookup call sites on `root_recording_for` and handle `nil`.
- Set `config.authorize_write` and an actor. A missing authorizer raises `RecordingStudio::AuthorizationError`. A missing actor raises `RecordingStudio::ActorRequired`.
- Replace `include RecordingStudio::UsesDefaultLayout` with `recording_studio_layout`. `recording_studio_page_nav` is gone. Set the title and back URL with `content_for`, and keep `recording_studio_page_nav_right` for the right-hand actions.
- Publishable `0.18.1` is `one_per_parent: true`. Drop `index_rs_publishable_child_per_parent` and add the core single-child index. Do not keep both.
- Trashable `0.17` no longer provides `kept_sql`. Filter recordings with `Recording.kept`.

## [0.6.2] - 2026-11-06

### Changed
- Lockfiles pin Rails `8.1.4.1`, rack `>= 3.2.8`, nokogiri `>= 1.19.5`, loofah `>= 2.25.3`, and rails-html-sanitizer `>= 1.7.2`. Dummy `net-ssh` stays `7.3.8`.

## [0.6.1] - 2026-10-28

### Changed
- Coverage reports are gitignored and no longer committed.
- `crass` lockfile pin is `1.0.8` (conservative update).
- Dummy `net-ssh` lockfile pin is `7.3.8` (conservative update).
- Component tests cover Copy link, share destinations, and the hidden native share control.
- Gemspec `view_component` requirement is `>= 4.14, < 5` (was `~> 4.12.0`). Hosts must resolve ViewComponent 4.14 or newer (GHSA-8qw7-6phv-7q6p).
- Dummy FlatPack pin `v0.1.235` → `v0.1.329`.

### Upgrade notes
- Require `view_component` `>= 4.14, < 5`. No other configuration change.

## [0.6.0] - 2026-10-22

### Changed
- The share sheet no longer prints the URL under the preview card. Copy link is the primary button, with space above that button stack. LinkedIn, X, Facebook, and email stay secondary.
- Development Ruby pin `.ruby-version` `3.3.6` → `3.3.12`. Current ubuntu-26.04 runners no longer publish the 3.3.6 setup-ruby build, so lint and security jobs could not start.

### Upgrade notes
- Hosts that mount the gem share sheet get this layout on upgrade. No configuration change. A host that replaced `ShareModal` or `CopyLink` should drop a custom URL line under the preview and set the copy button to `style: :primary` to match.

## [0.5.0] - 2026-10-14

### Changed
- The share sheet copies with a full-width FlatPack copy button labelled "Copy link". The URL sits under the preview card. The button shows "Copied" briefly.
- Dummy FlatPack pin `v0.1.213` → `v0.1.235`.

## [0.4.0] - 2026-10-14

### Added
- `ShareButton` `when_unavailable:` accepts `:hide` (default) or `:disable`. Disabled buttons explain the Publishable state and do not include a URL.
- Dummy app pins Publishable and Attachable, with an admin page list for published, draft, and scheduled pages.

### Changed
- A scheduled page's unavailable reason is "Scheduled for {date time}. You can share it then.", formatted from `publish_at` in `Time.zone` with `I18n`.

## [0.3.0] - 2026-10-14

### Added
- Opt-in `:shareable` capability, `SharePayload` URL resolver, destination URL builders, and `shareable_head_tags`.
- FlatPack share sheet: share button, modal, copy link, and full-width LinkedIn, X, Facebook, and Email buttons. Native share is labelled Share and appears only when `navigator.share` exists.
- Dummy press page at `/press`.

### Changed
- Renamed the addon template to `recording_studio_shareable`.
- Removed the sample migration, sample configuration, and the engine mixin that applied extensions to every model.
- Dummy and root GitHub tags: Recording Studio `v4.2.1` → `v4.2.2`.

### Upgrade notes
- Point host and dummy Gemfiles at Recording Studio `v4.2.2`.

## [0.2.3] - 2026-10-01

### Changed
- Dummy and root GitHub tags: Recording Studio `v4.2.0` → `v4.2.1`, Accessible `v0.9.1` → `v0.10.1`, Root Switchable `v0.5.0` → `v0.5.1`, FlatPack `v0.1.177` → `v0.1.196`.
- Root and dummy lockfiles refreshed to current releases, including Rails `8.1.4`. The gem test suite requires `minitest-mock` because Minitest 6 moved `Object#stub` out of minitest.
- Dummy `image_processing` constraint `~> 1.2` → `~> 2.2`. `ruby-vips` is a direct dependency with `require: false`, because image_processing 2 treats the processor as optional and the app should boot before libvips is installed.
- Dummy schema includes the Accessible 0.10 `recording_studio_access_invitations` table.

### Fixed
- Dummy Tailwind now scans the installed FlatPack components and Recording Studio views. `tailwindcss:build` links those engines under `test/dummy/vendor/engines`, because git gems are checked out as `bundler/gems/<name>-<rev>` and the old `vendor/bundle/**/flatpack/` glob never matched.
- Dummy layouts load `flat_pack/application` (component CSS such as `.fp-button`) on both the Devise layout and the Recording Studio default layout.
- Dummy importmap pins `flat_pack/tiptap` and `flat_pack/local_time`, matching the FlatPack install contract.

### Upgrade notes
- Point host and dummy Gemfiles at Recording Studio `v4.2.1`, Accessible `v0.10.1`, Root Switchable `v0.5.1`, and FlatPack `v0.1.196`.
- Run `bin/rails generate recording_studio_accessible:migrations`, then `bin/rails db:migrate`, to add access invitations.
- Rebuild Tailwind after the FlatPack tag bump: `bin/rails tailwindcss:build`.
- Hosts still on `gem "image_processing", "~> 1.2"` should move to `~> 2.2` and add `gem "ruby-vips"` (or `gem "mini_magick"`).

## [0.2.2] - 2026-09-11

### Changed
- Gemspec `recording_studio` floor `~> 4.1` → `~> 4.2` so copied addons match Accessible 0.7+.
- Dummy Accessible tag `v0.6.0` → `v0.9.1`; FlatPack tag `v0.1.133` → `v0.1.177`. Recording Studio stays `v4.2.0`; Root Switchable stays `v0.5.0`.
- Root `Gemfile.lock` Rails `8.1.1` → `8.1.3.1` (with `json` `2.21.2`, `mail` `2.9.1`, `nokogiri` `1.19.4`) to match the dummy host lock and Active Storage CVE-2026-66066.
- Extra Cloud Agent skills now come from the plugin catalog (`skill-sources.json`) instead of a hardcoded extra URL. A missing or invalid catalog is skipped so Recording Studio skills still fetch. Failures still warn and exit 0.
- Docs and pin tests no longer mention `recording_studio/v3.0.0`, FlatPack `v0.1.133`, or Accessible `v0.6.0`.

### Added
- After skills, the Cloud Agent fetch hook lists plugin `*.mdc` rules from `RecordingStudio_cursor_plugin` into `.cursor/rules/` (gitignored, not packaged). A missing rules directory warns and skips. Failures still exit 0.
- Cloud Agent skill-fetch hook so copied addons load Recording Studio skills at Build time. `.cursor/environment.json` names the environment `recording-studio-gem-template`. `install` is `.cursor/install.sh`, which runs `.cursor/fetch-skills.sh` after provisioning. `snapshot` is omitted on purpose so Builds run install instead of reusing a laptop Personal snapshot. The script lists `recording-studio-*` skill ids from the public GitHub contents API and writes each `SKILL.md` into `.cursor/skills/` (gitignored, not packaged). Failures warn and still exit 0.
- Dummy Accessible migration for `depends_on_recording_id` (Accessible 0.8+).

### Upgrade notes
- Bump addon gemspecs to `spec.add_dependency "recording_studio", "~> 4.2"`.
- Point host/dummy Gemfiles at Accessible `v0.9.1` and FlatPack `v0.1.177` (Recording Studio tag stays `v4.2.0`).
- Run `bin/rails generate recording_studio_accessible:migrations` then `bin/rails db:migrate`. Do not hand-edit Accessible tables.
- Rebuild Tailwind after the FlatPack tag bump: `bin/rails tailwindcss:build`.
- Align root gem-suite `Gemfile.lock` Rails to `8.1.3.1` if it is still on `8.1.1`.

## [0.2.1] - 2026-09-01

### Added
- Full Cloud Agent development environment. `.cursor/install.sh` now provisions the whole stack at Build time on Cursor's default image — Ruby (pinned by `.ruby-version`), PostgreSQL 16, gem dependencies for both the gem and the dummy host app, the seeded dummy database, and compiled Tailwind/FlatPack CSS — then runs the existing `.cursor/fetch-skills.sh`. `snapshot` stays omitted so Builds run `install` as before.
- `.cursor/start.sh` per-boot hook that starts PostgreSQL and waits for readiness.
- `.cursor/environment.json` now declares `start` plus `rails-server` and `tailwind-watch` terminals and exposes port 3000, so a fresh Cloud Agent boots straight into a running, signed-in-ready dummy app.

### Notes
- The install script is idempotent; running it against a warm machine reuses the existing Ruby, packages, and gems.
- No gem runtime code changed. `.cursor/` files are excluded from the packaged gem.

## [0.2.0] - 2026-08-21

New addons copied from this template are born on Recording Studio 4.x.

### Added
- Gemspec dependency `recording_studio`, `~> 4.1`
- Dummy host wiring for Accessible (`enable_capability(:accessible, on: Workspace)`) and an opt-in `RecordingStudio::Capabilities::Example.to` mixin. `.to` wraps core 4.2.0 `include_for` (not a fourth verb, and not a raw `enable_capability` / `set_capability_options` path). Installing the gem does not enable the mixin globally; only dummy Workspace opts in.
- `bin/rename_gem` leftover-identity rewrite/verification for README, homepage, and changelog URLs that still say `RecordingStudioShareable` or point at `bowerbird-app/recording_studio_shareable`

### Changed
- Dummy GitHub tags: Recording Studio `v4.2.0`, Accessible `v0.6.0`, Root Switchable `v0.5.0`, FlatPack `v0.1.133`
- Dummy authenticated layout is Recording Studio's default layout plus FlatPack CSS/JS; Devise keeps its own sign-in layout
- Dummy app security pins: Rails `8.1.3.1`, `json` `2.21.2`, `mail` `2.9.1`, Brakeman `8.0.6`
- Require `RecordingStudio::Hooks` and `RecordingStudio::Services::BaseService` from core instead of shipping copies

### Removed
- Copied `lib/recording_studio_shareable/hooks.rb` and `lib/recording_studio_shareable/services/base_service.rb`
- Product-shipped `ExampleService`
- Custom `flat_pack_sidebar` authenticated shell

### Upgrade notes
- Point dummy or host Gemfiles at Recording Studio `v4.2.0` (not `recording_studio/v3.0.0`)
- Add `spec.add_dependency "recording_studio", "~> 4.1"` to addon gemspecs
- Include `RecordingStudio::UsesDefaultLayout` (or set `layout "recording_studio/default_layout"`) for authenticated screens
- Delete any copied Hooks or BaseService files and require the core classes
- Keep recordable declarations; they are required, not a v3-only concern
- If Accessible is bundled, call `RecordingStudio.enable_capability(:accessible, on: Workspace)` (or your root type)

## [0.1.2] - 2026-07-21

### Changed
- Bumped the dummy app FlatPack dependency from `v0.1.33` to `v0.1.129`

## [0.1.1] - 2026-04-28

### Changed
- Bumped the dummy app FlatPack dependency from `0.1.2` to `0.1.33` and pinned it by tag in `test/dummy/Gemfile`

## [0.1.0] - 2025-12-04

### Added
- Initial release
- Rails mountable engine structure
- PostgreSQL with UUID primary keys support
- TailwindCSS v4 integration
- GitHub Codespaces devcontainer configuration
- Docker Compose setup with PostgreSQL and Redis
- Install generator for host applications
- Comprehensive README and documentation
- Basic test suite with Minitest

[Unreleased]: https://github.com/bowerbird-app/recording_studio_shareable/compare/v0.8.0...HEAD
[0.8.0]: https://github.com/bowerbird-app/recording_studio_shareable/compare/v0.7.10...v0.8.0
[0.7.10]: https://github.com/bowerbird-app/recording_studio_shareable/compare/v0.7.9...v0.7.10
[0.7.9]: https://github.com/bowerbird-app/recording_studio_shareable/compare/v0.7.8...v0.7.9
[0.7.8]: https://github.com/bowerbird-app/recording_studio_shareable/compare/v0.7.7...v0.7.8
[0.7.7]: https://github.com/bowerbird-app/recording_studio_shareable/compare/v0.7.6...v0.7.7
[0.7.6]: https://github.com/bowerbird-app/recording_studio_shareable/compare/v0.7.5...v0.7.6
[0.7.5]: https://github.com/bowerbird-app/recording_studio_shareable/compare/v0.7.4...v0.7.5
[0.7.4]: https://github.com/bowerbird-app/recording_studio_shareable/compare/v0.7.3...v0.7.4
[0.7.3]: https://github.com/bowerbird-app/recording_studio_shareable/compare/v0.7.2...v0.7.3
[0.7.2]: https://github.com/bowerbird-app/recording_studio_shareable/compare/v0.7.1...v0.7.2
[0.7.1]: https://github.com/bowerbird-app/recording_studio_shareable/compare/v0.7.0...v0.7.1
[0.7.0]: https://github.com/bowerbird-app/recording_studio_shareable/compare/v0.6.2...v0.7.0
[0.6.2]: https://github.com/bowerbird-app/recording_studio_shareable/compare/v0.6.1...v0.6.2
[0.6.1]: https://github.com/bowerbird-app/recording_studio_shareable/compare/v0.6.0...v0.6.1
[0.6.0]: https://github.com/bowerbird-app/recording_studio_shareable/compare/v0.5.0...v0.6.0
[0.5.0]: https://github.com/bowerbird-app/recording_studio_shareable/releases/tag/v0.5.0
[0.4.0]: https://github.com/bowerbird-app/recording_studio_shareable/releases/tag/v0.4.0
[0.3.0]: https://github.com/bowerbird-app/recording_studio_shareable/releases/tag/v0.3.0
[0.2.3]: https://github.com/bowerbird-app/recording_studio_shareable/releases/tag/v0.2.3
[0.2.2]: https://github.com/bowerbird-app/recording_studio_shareable/releases/tag/v0.2.2
[0.2.1]: https://github.com/bowerbird-app/recording_studio_shareable/releases/tag/v0.2.1
[0.2.0]: https://github.com/bowerbird-app/recording_studio_shareable/releases/tag/v0.2.0
[0.1.2]: https://github.com/bowerbird-app/recording_studio_shareable/releases/tag/v0.1.2
[0.1.1]: https://github.com/bowerbird-app/recording_studio_shareable/releases/tag/v0.1.1
[0.1.0]: https://github.com/bowerbird-app/recording_studio_shareable/releases/tag/v0.1.0
