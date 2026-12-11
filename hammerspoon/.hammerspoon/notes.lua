---@diagnostic disable: undefined-global

local flashspace = "/Applications/FlashSpace.app/Contents/Resources/flashspace"
local obsidian = "md.obsidian"
local stateKey = "meetingLayout" -- Also recover layouts started before the shortcut changed.
local busy = false

local function done(message)
	busy = false
	if message then hs.alert.show("Notes: " .. message) end
end

local function run(args, callback)
	local task = hs.task.new(flashspace, function(code, output, errors)
		if code == 0 then return callback(output) end
		local message = (errors .. output):match("^%s*(.-)%s*$")
		callback(nil, message ~= "" and message or "FlashSpace exited with code " .. code)
	end, args)
	if not task or not task:start() then callback(nil, "Couldn't start the FlashSpace CLI") end
end

local function bundleIDs(output)
	local ids = {}
	for id in (output .. "\n"):gmatch(",([^,\r\n]+)\r?\n") do ids[id] = true end
	return ids
end

local function saveWindow(window)
	local id, app = window:id(), window:application()
	if not id or not app then return end
	return {
		id = id,
		pid = app:pid(),
		frame = window:frame().table,
		minimized = window:isMinimized(),
	}
end

local function restoreWindow(saved)
	if not saved then return end
	local app = hs.application.applicationForPID(saved.pid)
	local window = app and app:getWindow(saved.id)
	if not window or window:isFullScreen() then return end
	window:setFrame(saved.frame)
	if saved.minimized then window:minimize() end
	return window
end

local function placeWindow(window, frame)
	window:setFrame(frame)
	local actual = window:frame()
	for edge, value in pairs(frame) do
		if math.abs(actual[edge] - value) > 2 then return false end
	end
	return true
end

local function finish(state, message)
	local focused = hs.window.focusedWindow()
	local screen = focused and focused:screen()
	restoreWindow(state.notes)
	local left = restoreWindow(state.left)
	local function restored(_, err)
		if err then return done(err .. " — press Hyper+N to retry cleanup") end
		if left and left:isVisible() and left:screen() == screen then left:focus() end
		hs.settings.clear(stateKey)
		done(message)
	end
	if state.unfloat then
		run({ "floating-apps", "unfloat", "--name", obsidian }, restored)
	else
		restored()
	end
end

local function notesWindow()
	local app = hs.application.applicationsForBundleID(obsidian)[1]
	if not app then return end
	local main = app:mainWindow()
	if main and main:isStandard() then return main end
	for _, window in ipairs(app:allWindows()) do
		if window:isStandard() then return window end
	end
end

local function arrangeNotes(left, state)
	local originalNotes = notesWindow()
	if originalNotes then
		state.notes = saveWindow(originalNotes)
		hs.settings.set(stateKey, state)
	end
	if not hs.application.launchOrFocusByBundleID(obsidian) then
		return finish(state, "Couldn't open Obsidian")
	end

	local notes
	local deadline = hs.timer.secondsSinceEpoch() + 5
	hs.timer.waitUntil(function()
		notes = notesWindow()
		return notes ~= nil or hs.timer.secondsSinceEpoch() >= deadline
	end, function()
		if not notes then return finish(state, "Obsidian didn't open a window") end
		if notes:isFullScreen() then return finish(state, "Exit Obsidian's macOS full-screen mode first") end
		local screen = left:screen()
		if not screen or not left:isVisible() then return finish(state, "The original window is no longer visible") end
		if not state.notes or state.notes.id ~= notes:id() then state.notes = saveWindow(notes) end
		if not state.notes then return finish(state, "The Obsidian window closed") end
		hs.settings.set(stateKey, state)
		local area = screen:frame()
		local split = math.floor(area.w * 2 / 3)
		if notes:isMinimized() then notes:unminimize() end
		if not placeWindow(left, { x = area.x, y = area.y, w = split, h = area.h })
			or not placeWindow(notes, { x = area.x + split, y = area.y, w = area.w - split, h = area.h }) then
			return finish(state, "A window couldn't fit the 2/3–1/3 layout")
		end
		notes:focus()
		done()
	end, 0.1)
end

local function toggle()
	if busy then return end
	busy = true
	local state = hs.settings.get(stateKey)
	if state then return finish(state) end

	local left = hs.window.focusedWindow()
	local app = left and left:application()
	if not app or app:bundleID() == obsidian or not left:isStandard() then
		return done("Focus the window you want next to Obsidian first")
	end
	if left:isFullScreen() then return done("Exit the current window's macOS full-screen mode first") end

	run({ "list-floating-apps", "--with-bundle-id" }, function(floating, err)
		if err then return done(err) end
		local state = { left = saveWindow(left), unfloat = not bundleIDs(floating)[obsidian] }
		if not state.left then return done("The original window closed") end
		-- Keep enough state to undo the layout even after Hammerspoon reloads.
		hs.settings.set(stateKey, state)
		if not state.unfloat then return arrangeNotes(left, state) end
		run({ "floating-apps", "float", "--name", obsidian }, function(_, floatError)
			if floatError then return finish(state, floatError) end
			arrangeNotes(left, state)
		end)
	end)
end

-- ANSI N keeps the shortcut on the same physical key in Persian.
hs.hotkey.bind({ "ctrl", "alt", "cmd" }, 45, toggle)

return {
	toggle = toggle,
	isActive = function() return hs.settings.get(stateKey) ~= nil end,
}
