# Dummy App

This Rails app exists to validate the Recording Studio addon template in a real host application.

## What It Covers

- Devise authentication with a seeded admin user
- `Current.actor` wiring for Recording Studio events
- Root workspace plus seeded folder and page recordables
- Recording Studio default layout, FlatPack assets, and Tailwind source scanning
- Mounted `RecordingStudio::Engine` route behavior inside a host app
- Dummy-only `/docs/*` pages for gem-specific onboarding

## Quick Start

```bash
cd test/dummy
bundle install
bin/rails db:setup
bin/dev
```

Run the commands above from the dummy app directory, not the repository root.

Then open the app and sign in with:

- Email: `admin@admin.com`
- Password: `Password`

## Useful Routes

- `/` - dummy app home page and template guidance
- `/recording_studio` - redirects to `/` while the mounted Recording Studio engine stays available under that prefix for non-root routes
- `/users/sign_in` - Devise sign-in page
- `/press` - published page with the simple link-share modal
- `/pages` - page list with share buttons in disable mode
- `/coverage` - visual share list; each row opens the same lazy modal
- `/coverage/story` - visual share demo. The tinted right aside holds an icon-only Story and Square format switcher, a scaled HTML preview, and centered Download image and Copy image buttons. Below the `md` breakpoint those two actions, and their loading siblings, show only the icon. Switching format selects that segment immediately and resizes the preview. JPEG rendering waits until Download image, Copy image, or device share. The left body, under Share and Close, shows named share buttons, an editable caption, and a right-justified action row under the textarea. When a public URL exists, Copy link sits in the modal top bar beside Close. X shows Copy caption and Post on X under the caption. Instagram has no public URL, so that sheet shows only Copy caption and no Copy link in the top bar.
- `/docs/install`, `/docs/config`, `/docs/recordable_types`, `/docs/recordings_tree`, `/docs/gem_views`, `/docs/methods` - dummy-only starter pages
- `/up` - Rails health check

## Why This App Exists

Use this app to verify the generated addon experience before renaming the gem or copying patterns into another host app. If a layout, route, asset source, or Recording Studio initializer change breaks here, the template likely needs adjustment before reuse.

Authenticated pages use Recording Studio's shared default layout. Devise sign-in keeps `layouts/application`. Replace dummy docs page content so it matches the gem's actual concepts.

The home page in `app/views/home/index.html.erb` should stay a minimal demo surface for the gem's core feature. Do not turn it into a wall of documentation; the dummy docs pages exist so deeper explanations can live in focused sections.
