---@diagnostic disable: undefined-global

-- lets the `hs` CLI talk to Hammerspoon (for debugging from the terminal)
require("hs.ipc")

-- instant movement for built-in window management
hs.window.animationDuration = 0

-- Sync planned electricity blackouts into Calendar every 2 hours.
-- Runs inside Hammerspoon (a GUI-session app), so the Calendar Automation
-- permission actually works — which is exactly what cron couldn't do.
do
	local script = os.getenv("HOME") .. "/gitfolder/.dotfiles/scripts/check_electricity.sh"
	local function checkElectricity()
		hs.task.new("/bin/bash", nil, { script }):start()
	end
	hs.timer.doEvery(2 * 60 * 60, checkElectricity)  -- every 2h (only while awake)
	hs.timer.doAfter(30, checkElectricity)           -- and shortly after load

	-- doEvery does NOT fire during sleep and never replays missed fires, so
	-- also sync whenever the machine wakes or the screen unlocks. Kept global
	-- (no `local`) so it isn't garbage-collected and silently stops firing.
	elecWakeWatcher = hs.caffeinate.watcher.new(function(ev)
		if ev == hs.caffeinate.watcher.systemDidWake
			or ev == hs.caffeinate.watcher.screensDidUnlock then
			checkElectricity()
		end
	end)
	elecWakeWatcher:start()
end

-- Telegram friction + distracting-site redirect (see focus.lua)
require("focus")

local englishApps = {
	["com.github.wez.wezterm"] = true,
	["com.todesktop.230313mzl4w4u92"] = true, -- Cursor
	["dev.zed.Zed"] = true,
}

local function useEnglishForCoding(app)
	if app and englishApps[app:bundleID()] and hs.keycodes.currentSourceID() ~= "com.apple.keylayout.ABC" then
		hs.keycodes.currentSourceID("com.apple.keylayout.ABC")
	end
end

englishInputWatcher = hs.application.watcher.new(function(_, event, app)
	if event == hs.application.watcher.activated then useEnglishForCoding(app) end
end):start()
useEnglishForCoding(hs.application.frontmostApplication())

require("notes")
flashspaceBar = require("flashspace_bar")

-- Watch the dotfiles directory as well because Stow links the config files.
configWatchers = {
	hs.pathwatcher.new(hs.configdir, hs.reload):start(),
	hs.pathwatcher.new(os.getenv("HOME") .. "/gitfolder/.dotfiles/hammerspoon/.hammerspoon", hs.reload):start(),
}
