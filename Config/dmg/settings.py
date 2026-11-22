# dmgbuild settings for Eyezen.dmg. Used by Config/package.sh:
#   dmgbuild -s Config/dmg/settings.py -D app=build/dmg/Eyezen.app -D icon=build/dmg/Eyezen.icns "Eyezen" build/Eyezen.dmg
# dmgbuild writes the Finder layout (.DS_Store) directly, so it needs no Finder
# scripting and runs headless in CI.
import os.path

application = defines["app"]  # noqa: F821 (injected by dmgbuild)
app_name = os.path.basename(application)

format = "ULFO"  # LZFSE-compressed, read-only
filesystem = "HFS+"
size = None
files = [application]
symlinks = {"Applications": "/Applications"}
# No hide_extensions: it sets Finder info on the bundle, which breaks strict
# signature checks, and Finder already hides ".app" by default.
icon = defines.get("icon")  # noqa: F821

# Paths are relative to the repository root, where package.sh runs dmgbuild.
background = defines.get("background", "Config/dmg/background.tiff")  # noqa: F821
window_rect = ((200, 140), (660, 400))
default_view = "icon-view"
show_status_bar = False
show_tab_view = False
show_toolbar = False
show_pathbar = False
show_sidebar = False
show_icon_preview = False
include_icon_view_settings = True
arrange_by = None
icon_size = 128
text_size = 13
# Centres, matching Config/dmg/make_background.swift.
icon_locations = {
    app_name: (170, 200),
    "Applications": (490, 200),
}
