import os.path

app = defines["app"]
name = os.path.basename(app)

files = [app]
symlinks = {"Applications": "/Applications"}
background = defines["background"]
format = "ULFO"
filesystem = "APFS"
icon_size = 128
text_size = 13
show_status_bar = False
show_tab_view = False
show_toolbar = False
show_pathbar = False
show_sidebar = False
default_view = "icon-view"
window_rect = ((200, 160), (640, 400))
icon_locations = {name: (180, 200), "Applications": (460, 200)}
