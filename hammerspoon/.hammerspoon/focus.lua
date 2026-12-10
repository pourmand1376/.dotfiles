---@diagnostic disable: undefined-global

-- Focus guard:
--   1. Telegram is hidden until you pick how long to open it for.
--   2. Distracting sites in Chrome / Edge / Safari get redirected to reading,
--      then a menu asks how long to unlock them. Esc / "Forget it" keeps
--      the reading page.
-- Watchers and timers are globals so they aren't garbage-collected.

-- ── settings ────────────────────────────────────────────────
local TELEGRAM = "ru.keepcoder.Telegram"
-- "how long?" menus: { label, minutes }; no minutes = give up
local DEFAULT_MENU = {
	{ "Forget it" },
	{ "5 minutes", 5 },
	{ "15 minutes", 15 },
	{ "30 minutes", 30 },
	{ "1 hour", 60 },
}
-- per-target overrides (anything not listed uses DEFAULT_MENU)
local MENUS = {
	["youtube.com"] = {
		{ "Forget it" },
		{ "10 minutes", 10 },
		{ "30 minutes", 30 },
		{ "1 hour", 60 },
	},
}
-- hosts that share one unlock (a youtu.be link shouldn't re-ask mid-session)
local SITE_ALIAS = { ["youtu.be"] = "youtube.com" }

local BLOCKED_HOSTS = {
	"youtube.com", "youtu.be",
	"web.telegram.org",
	"x.com", "twitter.com",
	"instagram.com",
}
local REDIRECT_URLS = {
	"https://www.goodpapers.org/?t=month#trending",
	"https://huggingface.co/papers/trending",
	"https://arxiv.itsnick.co/top",
	"https://hntoplinks.com/month",
	"https://www.readsomethinggreat.com/",
	"https://hackerhub.app/",
	"https://www.lesswrong.com/bestoflesswrong",
	"https://readsomethingwonderful.com/",
	"https://globeread.com/?utm_source=chatgpt.com",
}

-- bundle id → AppleScript name of the current tab
local BROWSERS = {
	["com.google.Chrome"] = "active tab",
	["com.microsoft.edgemac"] = "active tab",
	["com.apple.Safari"] = "current tab",
}

-- ── "how long?" menu (shared by Telegram and sites) ────────
local menu = nil  -- chooser while it's open; one menu at a time

local function askMinutes(name, onPick, onGiveUp)
	local choices = {}
	for i, o in ipairs(MENUS[name] or DEFAULT_MENU) do
		choices[i] = { text = o[1], minutes = o[2] }
	end
	menu = hs.chooser.new(function(choice)
		menu = nil
		if choice and choice.minutes then return onPick(choice.minutes) end
		if onGiveUp then onGiveUp() end
		hs.alert.show("Good call.", 1)
	end)
	menu:placeholderText(name .. "  ·  how long?")
	menu:choices(choices)
	menu:show()
end

-- ── Telegram friction ───────────────────────────────────────
local unlockedUntil = 0

local function hideTelegram(app)
	app = app or hs.application.get(TELEGRAM)
	if app then app:hide() end
end

focusTelegramWatcher = hs.application.watcher.new(function(_, event, app)
	if event ~= hs.application.watcher.launched
		and event ~= hs.application.watcher.activated then
		return
	end
	if not app or app:bundleID() ~= TELEGRAM then return end
	if os.time() < unlockedUntil then return end

	hideTelegram(app)
	if menu then return end
	askMinutes("Telegram", function(minutes)
		unlockedUntil = os.time() + minutes * 60
		hs.application.launchOrFocusByBundleID(TELEGRAM)
	end, hideTelegram)
end)
focusTelegramWatcher:start()
-- ── site redirect ───────────────────────────────────────────
local function isBlocked(host)
	for _, blocked in ipairs(BLOCKED_HOSTS) do
		if host == blocked or host:sub(-(#blocked + 1)) == "." .. blocked then
			return SITE_ALIAS[blocked] or blocked
		end
	end
	return nil
end

local siteUnlockedUntil = {}  -- blocked host → os.time() it stays open until

local function scriptString(text)
	return '"' .. text:gsub('[\\"]', '\\%0') .. '"'
end

local function checkBrowser()
	local front = hs.application.frontmostApplication()
	if not front then return end
	local bid = front:bundleID()
	local tab = BROWSERS[bid]
	if not tab then return end

	local safari = tab == "current tab"
	local currentTab = tab .. " of front window"
	local tabProperty = safari and "index" or "id"
	local target = 'tell application id "' .. bid .. '"'
	local ok, details = hs.osascript.applescript(target .. " to get {URL of " .. currentTab
		.. ", id of front window, " .. tabProperty .. " of " .. currentTab .. "}")
	if not ok or type(details) ~= "table" then return end
	local url, windowID, tabID = table.unpack(details)
	if type(url) ~= "string" or not tonumber(windowID) or not tonumber(tabID) then return end

	local host = url:match("^%a[%w+.-]*://([^/:?#]+)")
	local blocked = host and isBlocked(host:lower())
	if not blocked then return end
	if os.time() < (siteUnlockedUntil[blocked] or 0) then return end

	local tabRef = safari and ("tab " .. tabID .. " of window id " .. windowID)
		or ("tab id " .. scriptString(tostring(tabID)) .. " of window id " .. scriptString(tostring(windowID)))
	local destination = REDIRECT_URLS[math.random(#REDIRECT_URLS)]
	local setURL = "set URL of " .. tabRef .. " to "
	hs.osascript.applescript(target .. " to " .. setURL .. scriptString(destination))
	if menu then
		hs.alert.show(blocked .. "  →  " .. destination:match("://([^/]+)"), 2)
		return
	end
	local function unlock(minutes)
		local command = setURL .. scriptString(url)
		if safari then
			-- shortcut: Safari exposes only tab index; check the URL in case tabs shifted.
			local origin = destination:match("^https?://[^/]+") .. "/"
			command = "if not (URL of " .. tabRef .. " is " .. scriptString(url)
				.. " or URL of " .. tabRef .. " starts with " .. scriptString(origin)
				.. ") then return false\n" .. command
		end
		local restored, changed = hs.osascript.applescript(target .. "\n" .. command .. "\nreturn true\nend tell")
		if restored and changed then
			siteUnlockedUntil[blocked] = os.time() + minutes * 60
		end
	end
	askMinutes(blocked, unlock)
end

focusBrowserTimer = hs.timer.doEvery(2, checkBrowser)
