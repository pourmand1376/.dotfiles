---@diagnostic disable: undefined-global

local frames = require("window_frames")
local notes = require("notes")
local flashspace = "/Applications/FlashSpace.app/Contents/Resources/flashspace"
local stateKey = "windowStackLayout"
local stack = {}
local pending = false

function stack.isActive()
	return hs.settings.get(stateKey) ~= nil
end

local function restore(saved)
	for _, window in ipairs(saved) do frames.restore(window) end
	hs.settings.clear(stateKey)
end

local function arrange(windows, screen)
	if #windows < 2 or #windows > 3 then
		return hs.alert.show("Stack Windows needs two or three open windows in this workspace")
	end
	-- orderedWindows() is front to back; put its foremost window at the left edge.
	local saved = {}
	for i, window in ipairs(windows) do
		saved[i] = frames.save(window)
		if not saved[i] then return hs.alert.show("A window closed before it could be stacked") end
	end
	hs.settings.set(stateKey, saved)

	local area = screen:frame()
	local padding = 30
	local width = area.w - (#windows - 1) * padding
	for i, window in ipairs(windows) do
		if not frames.place(window, { x = area.x + (i - 1) * padding, y = area.y, w = width, h = area.h }) then
			restore(saved)
			return hs.alert.show("A window couldn't fit the stack")
		end
	end
end

function stack.toggle(window)
	if pending or notes.isActive() then return end
	local saved = hs.settings.get(stateKey)
	if saved then return restore(saved) end
	local screen = window and window:screen()
	if not screen then return hs.alert.show("Focus a window in the workspace you want to stack") end
	pending = true
	local task = hs.task.new("/bin/sh", function(code, output, errors)
		pending = false
		if code ~= 0 then
			hs.printf("FlashSpace: %s%s", output, errors)
			return hs.alert.show("Couldn't read the current FlashSpace workspace")
		end
		if notes.isActive() or not window:isVisible() or window:screen() ~= screen then return end
		local floating, assigned = output:match("^(.-)\n\n(.*)$")
		if not assigned then return end
		local apps = {}
		for id in (assigned .. "\n"):gmatch(",([^,\r\n]+)\r?\n") do apps[id] = true end
		for id in (floating .. "\n"):gmatch(",([^,\r\n]+)\r?\n") do apps[id] = nil end
		local windows = {}
		for _, candidate in ipairs(hs.window.orderedWindows()) do
			local app = candidate:application()
			if app and apps[app:bundleID()] and candidate:screen() == screen and not candidate:isFullScreen()
				and hs.window.filter.allowedWindowRoles[candidate:subrole()] then
				windows[#windows + 1] = candidate
			end
		end
		arrange(windows, screen)
	end, { "-c", [[
		workspace=$("$0" get-workspace --display "$1") && test -n "$workspace" || exit 1
		floating=$("$0" list-floating-apps --with-bundle-id) || exit 1
		printf '%s\n\n' "$floating"
		exec "$0" list-apps "$workspace" --with-bundle-id
	]], flashspace, screen:name() })
	if not task or not task:start() then
		pending = false
		hs.alert.show("Couldn't start the FlashSpace CLI")
	end
end

return stack
