---@diagnostic disable: undefined-global

local notes = require("notes")
local stack = require("window_stack")
local flashspace = "/Applications/FlashSpace.app/Contents/Resources/flashspace"
local flashspaceID = "pl.wojciechkulik.FlashSpace"
local profilesPath = os.getenv("HOME") .. "/.config/flashspace/profiles.json"
local workspaceOrder = { "D", "R", "T", "G", "E", "W", "F", "X", "V" }
local bar = {}
local request = 0
local snapshot
local workspaceNames = {}
local manuallyHidden = false
local appIcons = {}
local menuButtonID = 1
local menuButtonInset = 6

local function workspaceLabel(name)
	return name:match("%(([^()]+)%)$") or name
end

local iconStep = 12

local function iconGroupWidth(count)
	return count > 0 and 18 + (count - 1) * iconStep or 0
end

local function runFlashSpace(args)
	hs.task.new(flashspace, function(code, output, errors)
		if code ~= 0 then hs.printf("FlashSpace: %s%s", output, errors) end
	end, args):start()
end

local function menuItems()
	local frontWindow = hs.window.frontmostWindow()
	local app = hs.application.frontmostApplication()
	local bundleID = app and app:bundleID()
	local destinations = {}
	if bundleID then
		for _, name in ipairs(workspaceNames) do
			destinations[#destinations + 1] = {
				title = name,
				fn = function() runFlashSpace({ "assign-app", "--name", bundleID, "--workspace", name, "--activate", "true" }) end,
			}
		end
	end
	local notesActive = notes.isActive()
	return {
		{ title = (manuallyHidden and "Show" or "Hide") .. " Workspace Bar (Hyper+/)", fn = bar.toggle },
		{ title = (notesActive and "Hide" or "Show") .. " Note (Hyper+N)", fn = notes.toggle },
		{ title = "Space Control (F4)", fn = function() runFlashSpace({ "open-space-control" }) end },
		{ title = "Previous Window (Hyper+Tab)", fn = function() runFlashSpace({ "focus", "--prev-window" }) end },
		{ title = "Next Window (Hyper+Q)", fn = function() runFlashSpace({ "focus", "--next-window" }) end },
		{ title = "Move Current App to…", menu = destinations, disabled = #destinations == 0 },
		{ title = stack.isActive() and "Restore Layout" or "Stack Windows", disabled = notesActive,
			fn = function() stack.toggle(frontWindow) end },
	}
end

local function onClick(canvas, event, id)
	if event ~= "mouseUp" then return end
	if id == menuButtonID then
		local frame = canvas:frame()
		-- Leave room above the popup so AppKit doesn't clip its first row.
		return bar.menu:setMenu(menuItems()):popupMenu({ x = frame.x + menuButtonInset, y = frame.y + frame.h + 8 })
	end
	if type(id) ~= "string" or id == "_canvas_" then return end
	runFlashSpace({ "workspace", "--name", id })
end

local function workspaceIcons(profileName)
	-- shortcut: read the dotfiles' JSON profiles; use the CLI if the config format changes.
	if not hs.fs.attributes(profilesPath) then return {} end
	local profiles = hs.json.read(profilesPath)
	local hasWindow = {}
	for _, window in ipairs(bar.windowFilter:getWindows()) do
		local app = window:application()
		local id = app and app:bundleID()
		if id then hasWindow[id] = true end
	end

	local icons = {}
	for _, profile in ipairs(profiles and profiles.profiles or {}) do
		if profile.name == profileName then
			for _, workspace in ipairs(profile.workspaces or {}) do
				local images = {}
				for _, app in ipairs(workspace.apps or {}) do
					local id = app.bundleIdentifier
					if hasWindow[id] then
						appIcons[id] = appIcons[id] or hs.image.imageFromAppBundle(id)
						images[#images + 1] = appIcons[id]
						if #images == 3 then break end
					end
				end
				icons[workspace.name] = images
			end
			break
		end
	end
	return icons
end

local function draw()
	if not snapshot then return end
	local frame = snapshot.frame
	local workspaces = snapshot.workspaces
	local icons = workspaceIcons(snapshot.profile)

	if not bar.canvas then
		-- Cover native app menus while leaving Vorssaint's notch panel above the bar.
		bar.canvas = hs.canvas.new(frame)
			:level(hs.canvas.windowLevels.mainMenu + 1)
			:behavior({ "canJoinAllSpaces", "stationary", "ignoresCycle" })
			:clickActivating(false)
			:mouseCallback(onClick)
	end

	local surface = { hex = "313244" }
	local menuButton = { x = menuButtonInset, y = 4, w = 32, h = frame.h - 8 }
	local elements = {
		{ type = "rectangle", action = "fill", fillColor = surface },
		{
			type = "rectangle",
			id = menuButtonID,
			action = "strokeAndFill",
			frame = menuButton,
			roundedRectRadii = { xRadius = 6, yRadius = 6 },
			fillColor = surface,
			strokeColor = { hex = "45475A" },
			strokeWidth = 1,
			trackMouseUp = true,
		},
		{
			type = "text",
			text = "☰",
			textSize = 16,
			textColor = { hex = "CDD6F4" },
			textAlignment = "center",
			frame = { x = menuButton.x, y = math.floor((frame.h - 20) / 2), w = menuButton.w, h = 22 },
		},
	}
	local widths, totalWidth = {}, 0
	for index, name in ipairs(workspaces) do
		widths[index] = math.max(43, 35 + iconGroupWidth(#(icons[name] or {})))
		totalWidth = totalWidth + widths[index]
	end
	-- shortcut: leave room before the notch; use the display's safe area if dense layouts need it.
	local x = menuButton.x + menuButton.w + 6
	local scale = math.min(1, (frame.w * 0.85 - x) / totalWidth)
	for index, name in ipairs(workspaces) do
		local selected = name == snapshot.active
		local width = widths[index] * scale
		local images = icons[name] or {}
		elements[#elements + 1] = {
			type = "rectangle",
			id = name,
			action = "strokeAndFill",
			frame = { x = x, y = 4, w = width - 4 * scale, h = frame.h - 8 },
			roundedRectRadii = { xRadius = 6, yRadius = 6 },
			fillColor = selected and { hex = "89B4FA" } or surface,
			strokeColor = { hex = selected and "89B4FA" or "45475A" },
			strokeWidth = 1,
			trackMouseUp = true,
		}
		local iconSize = math.min(16 * scale, frame.h - 8)
		for iconIndex, image in ipairs(images) do
			elements[#elements + 1] = {
				type = "image",
				image = image,
				imageScaling = "scaleProportionally",
				frame = {
					x = x + (8 + (iconIndex - 1) * iconStep) * scale,
					y = math.floor((frame.h - iconSize) / 2),
					w = iconSize,
					h = iconSize,
				},
			}
		end
		local textStart = ((#images > 0 and 6 or 2) + iconGroupWidth(#images)) * scale
		elements[#elements + 1] = {
			type = "text",
			text = workspaceLabel(name),
			textFont = "Menlo-Bold",
			textSize = 13,
			textColor = { hex = selected and "181825" or "CDD6F4" },
			textAlignment = "center",
			textLineBreak = "truncateTail",
			frame = {
				x = x + textStart,
				y = math.floor((frame.h - 16) / 2),
				w = width - 6 * scale - textStart,
				h = 18,
			},
		}
		x = x + width
	end
	bar.canvas:frame(frame):replaceElements(elements):show()
end

local function hide()
	snapshot = nil
	if bar.canvas then bar.canvas:hide() end
end

function bar.refresh()
	request = request + 1
	local currentRequest = request
	local screen = hs.screen.primaryScreen()
	if not screen or not hs.application.get(flashspaceID) then
		workspaceNames = {}
		return hide()
	end
	local frame = screen:fullFrame()
	frame.w = math.floor(frame.w * 0.45)
	frame.h = screen:frame().y - frame.y
	local space = hs.spaces.activeSpaceOnScreen(screen)
	local fullscreen = space and hs.spaces.spaceType(space) == "fullscreen"
	local showBar = not manuallyHidden and frame.h > 8 and not fullscreen
	if not showBar then hide() end

	-- Keep a blank first line if there's no active workspace on this display.
	hs.task.new("/bin/sh", function(code, output)
		if currentRequest ~= request then return end
		workspaceNames = {}
		if code ~= 0 then return hide() end
		local active, profile, names = output:match("^([^\r\n]*)\r?\n([^\r\n]*)\r?\n(.*)$")
		if not names then return hide() end
		local available = {}
		for name in names:gmatch("[^\r\n]+") do
			workspaceNames[#workspaceNames + 1] = name
			available[workspaceLabel(name)] = name
		end
		if not showBar then return end
		local workspaces = {}
		for _, label in ipairs(workspaceOrder) do
			if available[label] then workspaces[#workspaces + 1] = available[label] end
		end
		if #workspaces == 0 then return hide() end
		snapshot = { frame = frame, active = active, profile = profile, workspaces = workspaces }
		draw()
	end, {
		"-c", [[
			active=$("$0" get-workspace --display "$1") || active=""
			profile=$("$0" get-profile) || profile=""
			printf '%s\n' "$active" "$profile"
			exec "$0" list-workspaces
		]],
		flashspace, screen:name(),
	}):start()
end

local restoreTimer = hs.timer.delayed.new(60 * 60, function() bar.toggle() end)

function bar.toggle()
	manuallyHidden = not manuallyHidden
	if manuallyHidden then
		restoreTimer:start()
		bar.menu:setMenu(menuItems):returnToMenuBar()
	else
		restoreTimer:stop()
		bar.menu:removeFromMenuBar()
	end
	bar.refresh()
end

bar.menu = hs.menubar.new(false):setTitle("☰"):setTooltip("FlashSpace controls")

bar.toggleHotkey = hs.hotkey.bind({ "ctrl", "alt", "cmd" }, "/", bar.toggle)
bar.screenWatcher = hs.screen.watcher.new(bar.refresh):start()
bar.spaceWatcher = hs.spaces.watcher.new(bar.refresh):start()
local filter = hs.window.filter
local iconRefresh = hs.timer.delayed.new(0.15, draw)
-- Include hidden windows and Hammerspoon's default roles (Calendar uses AXDialog).
bar.windowFilter = filter.new(true):setDefaultFilter({})
	:subscribe({ filter.windowAllowed, filter.windowRejected }, function() iconRefresh:start() end)
bar.appWatcher = hs.application.watcher.new(function(_, event)
	local events = hs.application.watcher
	if event == events.terminated and not hs.application.get(flashspaceID) then return bar.refresh() end
	if event == events.launched or event == events.terminated then iconRefresh:start() end
end):start()
bar.refresh()

return bar
