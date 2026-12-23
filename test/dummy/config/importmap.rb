# Pin npm packages by running ./bin/importmap

pin "application"
pin "@hotwired/turbo-rails", to: "turbo.min.js"
pin "@hotwired/stimulus", to: "stimulus.min.js"
pin "@hotwired/stimulus-loading", to: "stimulus-loading.js"
pin_all_from "app/javascript/controllers", under: "controllers"

# Pin FlatPack controllers
pin_all_from FlatPack::Engine.root.join("app/javascript/flat_pack/controllers"), under: "controllers/flat_pack", to: "flat_pack/controllers", preload: false
pin_all_from FlatPack::Engine.root.join("app/javascript/flat_pack/tiptap"), under: "flat_pack/tiptap", to: "flat_pack/tiptap", preload: false
pin "flat_pack/local_time", to: "flat_pack/local_time.js", preload: false
pin "flat_pack/copy", to: "flat_pack/copy.js", preload: false
pin "flat_pack/clipboard", to: "flat_pack/clipboard.js", preload: false
pin "flat_pack/focus_trap", to: "flat_pack/focus_trap.js", preload: false
pin "flat_pack/click_outside", to: "flat_pack/click_outside.js", preload: false
pin "flat_pack/positioning", to: "flat_pack/positioning.js", preload: false
pin "flat_pack/remote_query", to: "flat_pack/remote_query.js", preload: false
pin "flat_pack/reorder_items", to: "flat_pack/reorder_items.js", preload: false
