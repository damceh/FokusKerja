# dmgbuild settings that define the look of the installer window. Used only by
# scripts/dmg/regenerate-layout.sh, which keeps the resulting .DS_Store as a template. The release
# build itself does not run dmgbuild (see docs/adr/0006-committed-dmg-layout.md).
#
# The numbers here must stay in step with scripts/dmg/render-background.swift.

application = defines["app"]            # path to a FokusKerja.app (only its name matters here)
background = defines["background"]      # path to background.tiff

volume_name = "FokusKerja"
format = "UDZO"
files = [application]
symlinks = {"Applications": "/Applications"}

# The window frame includes the title bar (28 pt on current macOS), so the content area is the
# 660 x 400 the background was designed for. The picture is 440 pt tall, so nothing shows through
# if the title bar is taller or shorter on some macOS version.
window_rect = ((200, 120), (660, 428))
default_view = "icon-view"
show_status_bar = False
show_tab_view = False
show_toolbar = False
show_pathbar = False
show_sidebar = False

icon_size = 128
text_size = 12
label_pos = "bottom"
arrange_by = None
icon_locations = {
    "FokusKerja.app": (170, 150),
    "Applications": (490, 150),
}
