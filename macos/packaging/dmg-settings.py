"""Configuración de la ventana de instalación en Finder para dmgbuild."""
from pathlib import Path

app = Path(defines["app"]).resolve()
files = [(str(app), "TAO Control.app")]
symlinks = {"Applications": "/Applications"}
background = str(Path(defines.get("background","macos/packaging/instalacion.png")).resolve())
icon = str(app / "Contents/Resources/AppIcon.icns")
icon_locations = {"TAO Control.app": (174, 181), "Applications": (486, 181)}
window_rect = ((160, 120), (660, 365))
icon_size = 83
text_size = 13
show_toolbar = False
show_sidebar = False
show_status_bar = False
format = "UDZO"
