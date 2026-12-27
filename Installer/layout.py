#!/usr/bin/env python3
"""Writes Installer/DS_Store, the Finder's memory of how the installer window looks. Run it only to change the layout:
mount a disk image named DuoLight that holds .background/background.tiff, then run layout.py <mount point>.
Needs `pip install ds_store mac_alias`. The positions match Installer/background.swift.
The window is 28 points taller than the background, for its title."""
import sys
from pathlib import Path
from ds_store import DSStore
from mac_alias import Alias

alias = Alias.for_file(sys.argv[1] + "/.background/background.tiff")
alias.volume.posix_path = b"/Volumes/DuoLight"
target = Path(__file__).with_name("DS_Store")
target.unlink(missing_ok=True)
with DSStore.open(str(target), "w+") as store:
    store["."]["vSrn"] = ("long", 1)
    store["."]["bwsp"] = {"ShowStatusBar": False, "ShowToolbar": False, "ShowTabView": False, "ShowPathbar": False, "ShowSidebar": False,
                          "ContainerShowSidebar": False, "WindowBounds": "{{240, 260}, {720, 568}}"}
    store["."]["icvp"] = {"viewOptionsVersion": 1, "backgroundType": 2, "backgroundImageAlias": alias.to_bytes(), "backgroundColorRed": 1.0,
                          "backgroundColorGreen": 1.0, "backgroundColorBlue": 1.0, "gridOffsetX": 0.0, "gridOffsetY": 0.0, "gridSpacing": 100.0,
                          "arrangeBy": "none", "showIconPreview": True, "showItemInfo": False, "labelOnBottom": True, "textSize": 13.0,
                          "iconSize": 128.0, "scrollPositionX": 0.0, "scrollPositionY": 0.0}
    store["DuoLight.app"]["Iloc"] = (150, 384)
    store["Applications"]["Iloc"] = (570, 384)
    # For people who show hidden files.
    for hidden in (".background", ".DS_Store", ".VolumeIcon.icns", ".fseventsd"):
        store[hidden]["Iloc"] = (140, 800)
