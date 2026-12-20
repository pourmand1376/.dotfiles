Things that I do one by one. 

First install chrome and set it as default browser. Then install Edge as second browser. Both of them without brew since they need to autoupdate. 

- Enable Night Shift in Display settings
- Desktop and Dock
    - Automatically Hide and show the dock (enable)
    - Animate opening applications (disable)
    - Dock Position (Left)
    - Displays have separate spaces (Enable for OmniWM, then log out and back in)
- Control Center
    - Clock Options
        - Display time with seconds
        - Show the day of the week (Roozegar will show it)
- Lock Screen
    - Start Screen Saver when inactive (For 10 minutes)
    - Turn display off on battery (For 20 minutes)
    - Turn display off on power (For 30 minutes)
    - Require password (immediately)
- Keyboard
    - Use fn (for emoji)
    - Mission Control
        - Notification Center (Option + M)
        - Quick Note (Disable) - Later setup to new note in obsidian
    - Custom Shortcuts -> Input Source > Use Ctrl + Space and Option+Space for changing layout. 
- TrackPad
    - Tap to click
- Dictionary
  - Don't Forget to Check some important Dictionaries in dictionary app
- Wallpapers -> Shuffle Aerials

My Raycast Shortcuts:
- Hyper + G -> Search Snippets
- Hyper + : -> Search Emojis
- Option + Q -> New Note
- Hyper + B -> Search Bookmarks (Raindrop)
- Hyper + V -> Clipboard History
- Hyper + D, S -> Homerow

OmniWM workspaces:
- **Hyper + S/E/W/D/F/R/T/G/X/V**: Switch to Source, Engage, Web, Deep Web, Flow, Run, Task, Global Note, eXtras, or VPN.
- **Shift + Hyper + S/E/W/D/F/R/T/G/X/V**: Move the focused window to that workspace.
- **Option + Arrow**: Focus the window in that direction.
- **Option + Shift + Arrow**: Move the focused window in that direction.
- **Option + Tab**: Focus the previous window.
- **Control + Option + Space**: Open the OmniWM command palette.

Calendar
- Alerts -> Five minutes before 

## Apps not managed by nix-darwin (install by hand if needed)

Kept from the old `setup.sh`; everything else there is now in `nix/darwin.nix`.

- Obsidian, Chrome, Edge — own updaters
- Bruno — API client (Postman alternative)
- PDF Gear — free PDF editor
- BetterDisplay — external monitors
- SoundSource — https://rogueamoeba.com/soundsource/
- Amphetamine — keep awake
- Folx — downloads (aria2 covers torrents)
- OBS + Presenter Overlay — recording
- superwhisper — dictation
- Nekoray — https://github.com/abbasnaqdi/nekoray-macos/releases
- Qi FM (focus sounds) — https://apps.apple.com/us/app/qi-fm-focus-relax-sounds/id1479696191?mt=12
- Persian dictionaries for Dictionary.app:
  - https://github.com/ehsania/Persian-Glossaries-for-Apple-Dictionary
  - https://github.com/wayneclub/Apple-Dictionary
