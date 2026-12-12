Things that I do one by one. 

First install chrome and set it as default browser. Then install Edge as second browser. Both of them without brew since they need to autoupdate. 

- Enable Night Shift in Display settings
- Desktop and Dock
    - Automatically Hide and show the dock (enable)
    - Animate opening applications (disable)
    - Dock Position (Left)
    - Displays have separate spaces (Disable for aerospace)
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
        - Notification Center (Option + W)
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

FlashSpace workspace bar:
- Click **☰** at the top left. When the workspace bar is hidden, **☰** moves to the macOS menu bar. Hold **Return** for Hyper.
- **Hyper + `/`**: Toggle the workspace bar.
- **Hyper + N**: Toggle the Obsidian split.
- **F4**: Open Space Control, the workspace overview.
- **Hyper + Tab**: Focus the previous window in the current workspace.
- **Hyper + Q**: Focus the next window in the current workspace.
- **Move Current App to…**: Assign the frontmost app to a workspace and switch there.
- **Stack Windows**: Overlap two or three windows in the current workspace. Choose **Restore Layout** to put them back.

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
