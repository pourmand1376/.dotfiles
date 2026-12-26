---@diagnostic disable: undefined-global

local function children(element)
	return element:attributeValue("AXChildren") or {}
end

local function find(element, attribute, value, depth)
	if element:attributeValue(attribute) == value then return element end
	if depth == 0 then return end
	for _, child in ipairs(children(element)) do
		local match = find(child, attribute, value, depth - 1)
		if match then return match end
	end
end

local function notificationPanel()
	local app = hs.axuielement.applicationElement("com.apple.notificationcenterui")
	if not app then return end
	for _, window in ipairs(app:attributeValue("AXWindows") or {}) do
		if window:attributeValue("AXTitle") == "Notification Center"
			or find(window, "AXIdentifier", "widget-editor-button", 8) then
			return window
		end
	end
end

local stacks = { AXNotificationCenterAlertStack = true, AXNotificationCenterBannerStack = true }
local notifications = { AXNotificationCenterAlert = true, AXNotificationCenterBanner = true }

local function collectRows(element, rows, depth)
	local role = element:attributeValue("AXSubrole")
	if stacks[role] or notifications[role] then
		rows[#rows + 1] = { element = element, role = role }
	elseif depth > 0 then
		for _, child in ipairs(children(element)) do
			collectRows(child, rows, depth - 1)
		end
	end
end

local function rowAction(row, clearing)
	local fallback
	local stack = stacks[row.role]
	for _, action in ipairs(row.element:actionNames() or {}) do
		local name = action:match("^Name:([^\r\n]+)") or action
		if clearing then
			if (stack and name == "Clear All") or (not stack and name == "Close") then return action end
			if name == "AXDismiss" then fallback = action end
		elseif stack then
			if name == "AXPress" and row.role == "AXNotificationCenterAlertStack" then return action end
			if name == "Show Details" then fallback = action end
		end
	end
	return fallback
end

local previewedPanel
local busy = false

local function processPanel(panel, clearing)
	local attempted = {}
	local remaining = 3
	local function step()
		if notificationPanel() ~= panel then
			busy = false
			return
		end

		local list = find(panel, "AXIdentifier", "AXNotificationListItems", 8)
			or find(panel, "AXRole", "AXScrollArea", 8)
		if not list and remaining > 0 then
			remaining = remaining - 1
			hs.timer.doAfter(0.15, step)
			return
		end
		local rows = {}
		if list then collectRows(list, rows, 5) end
		for _, row in ipairs(rows) do
			local id = row.element:attributeValue("AXIdentifier")
			local action = rowAction(row, clearing)
			if action and not (id and attempted[id]) and not hs.fnutils.contains(attempted, row.element) then
				if id then attempted[id] = true end
				attempted[#attempted + 1] = row.element
				row.element:performAction(action)
				-- macOS rebuilds the notification rows after each action.
				hs.timer.doAfter(0.15, step)
				return
			end
		end

		busy = false
		if clearing then
			if #rows > 0 then hs.alert.show("Some notifications could not be cleared") end
		else
			previewedPanel = panel
		end
	end
	step()
end

hs.hotkey.bind({ "ctrl", "alt" }, "n", nil, function()
	if busy then return end
	busy = true
	local panel = notificationPanel()
	local clearing = panel ~= nil and panel == previewedPanel
	previewedPanel = nil
	if panel then
		processPanel(panel, clearing)
		return
	end

	-- Option-M is the native Notification Center shortcut set by nix/darwin.nix.
	hs.eventtap.keyStroke({ "alt" }, "m")
	local remaining = 12
	local function waitForPanel()
		local opened = notificationPanel()
		if opened then
			processPanel(opened, false)
		elseif remaining > 0 then
			remaining = remaining - 1
			hs.timer.doAfter(0.15, waitForPanel)
		else
			busy = false
			hs.alert.show("Could not open Notification Center")
		end
	end
	hs.timer.doAfter(0.15, waitForPanel)
end)
