-- OmniWM workspace and window behavior.
-- Karabiner emits Hyper as Control+Option+Command.
local wm = omniwm

local workspaces = {
    s = { name = "S", number = 1 },
    e = { name = "E", number = 2 },
    w = { name = "W", number = 3 },
    d = { name = "D", number = 4 },
    f = { name = "F", number = 5 },
    r = { name = "R", number = 6 },
    t = { name = "T", number = 7 },
    g = { name = "G", number = 8 },
    x = { name = "X", number = 9 },
    v = { name = "V", number = 10 },
}

for key, workspace in pairs(workspaces) do
    wm.keymap.set(
        "Control+Option+Command+" .. string.upper(key),
        wm.cmd.switchWorkspace(workspace.number),
        { label = "Switch to " .. workspace.name }
    )
    wm.keymap.set(
        "Control+Option+Command+Shift+" .. string.upper(key),
        wm.cmd.moveToWorkspace(workspace.number),
        { label = "Move window to " .. workspace.name }
    )
end

for key, direction in pairs({
    h = "left",
    j = "down",
    k = "up",
    l = "right",
}) do
    wm.keymap.set(
        "Option+" .. string.upper(key),
        wm.cmd.focus(direction),
        { label = "Focus " .. direction }
    )
end

wm.keymap.set(
    "Option+V",
    wm.cmd.switchWorkspace(10),
    { label = "Switch to V" }
)

local notesState

local function toggleNotes(context)
    local saved = notesState
    if saved then
        wm.dispatch("window", "move-to-workspace", saved.notesId, saved.notesWorkspace)
        if not saved.notesWasFloating then
            wm.dispatch("window", "toggle-floating", saved.notesId)
        end
        if not saved.leftWasFloating then
            wm.dispatch("window", "toggle-floating", saved.leftId)
        end
        wm.dispatch("window", "focus", saved.leftId)
        notesState = nil
        return
    end

    local left
    local notes
    for _, window in ipairs(context.windows or {}) do
        if window.bundleId == "md.obsidian" then
            notes = window
        elseif window.focusRank == 0 then
            left = window
        end
    end

    if not notes then
        wm.openApp("md.obsidian")
        wm.timer({ afterSeconds = 2 }, toggleNotes, {
            reads = { "windows", "monitors", "frames", "details" },
        })
        return
    end

    if not left then
        wm.notify("Focus a window before opening Obsidian notes")
        return
    end

    local monitor
    for _, candidate in ipairs(context.monitors or {}) do
        if candidate.id == left.monitor then
            monitor = candidate
            break
        end
    end
    if not monitor or not monitor.workingFrame then
        wm.notify("Could not determine the current display frame")
        return
    end

    local area = monitor.workingFrame
    local split = math.floor(area.width * 2 / 3)
    notesState = {
        leftId = left.id,
        leftWasFloating = left.floating,
        notesId = notes.id,
        notesWorkspace = notes.workspace,
        notesWasFloating = notes.floating,
    }

    if not notes.floating then
        wm.dispatch("window", "toggle-floating", notes.id)
    end
    if not left.floating then
        wm.dispatch("window", "toggle-floating", left.id)
    end
    if notes.workspace ~= context.workspace then
        wm.dispatch("window", "move-to-workspace", notes.id, context.workspace)
    end
    wm.dispatch("window", "set-floating-frame", left.id, {
        x = area.x,
        y = area.y,
        width = split,
        height = area.height,
    })
    wm.dispatch("window", "set-floating-frame", notes.id, {
        x = area.x + split,
        y = area.y,
        width = area.width - split,
        height = area.height,
    })
    wm.dispatch("window", "focus", notes.id)
end

for _, chord in ipairs({
    "Option+N",
    "Control+Option+Command+N",
}) do
    wm.keymap.set(
        chord,
        toggleNotes,
        {
            label = "Toggle Obsidian notes",
            reads = { "windows", "monitors", "frames", "details" },
        }
    )
end

-- S
for _, bundleId in ipairs({
    "com.todesktop.230313mzl4w4u92",
    "com.microsoft.VSCode",
    "dev.kiro.desktop",
    "com.google.antigravity",
    "dev.zed.Zed",
    "org.godotengine.godot",
    "org.deepai.code",
}) do
    wm.rule { bundleId = bundleId, assignToWorkspace = "1" }
end

-- E
for _, bundleId in ipairs({
    "ru.keepcoder.Telegram",
    "com.apple.mail",
    "com.apple.FaceTime",
    "com.hnc.Discord",
}) do
    wm.rule { bundleId = bundleId, assignToWorkspace = "2" }
end

-- W
for _, bundleId in ipairs({
    "com.microsoft.edgemac",
    "com.apple.Safari",
    "org.mozilla.firefox",
}) do
    wm.rule { bundleId = bundleId, assignToWorkspace = "3" }
end

-- D
for _, bundleId in ipairs({
    "com.google.Chrome",
}) do
    wm.rule { bundleId = bundleId, assignToWorkspace = "4" }
end

-- F
for _, bundleId in ipairs({
    "com.apple.shortcuts",
    "com.DanPristupov.Fork",
    "com.electron.kontena-lens",
    "com.microsoft.rdc.macos",
    "com.obsproject.obs-studio",
    "com.railway.rtp",
    "com.apple.iBooksX",
    "com.openai.codex",
    "com.apple.systempreferences",
    "com.apple.AppStore",
}) do
    wm.rule { bundleId = bundleId, assignToWorkspace = "5" }
end

-- R
for _, bundleId in ipairs({
    "com.googlecode.iterm2",
    "dev.warp.Warp-Stable",
    "com.github.wez.wezterm",
}) do
    wm.rule { bundleId = bundleId, assignToWorkspace = "6" }
end

-- T
for _, bundleId in ipairs({
    "com.TickTick.task.mac",
    "com.apple.iCal",
}) do
    wm.rule { bundleId = bundleId, assignToWorkspace = "7" }
end

-- G
wm.rule { bundleId = "md.obsidian", assignToWorkspace = "8" }

-- X
for _, bundleId in ipairs({
    "com.colliderli.iina",
    "com.spotify.client",
}) do
    wm.rule { bundleId = bundleId, assignToWorkspace = "9" }
end

-- V
for _, bundleId in ipairs({
    "2dust.v2rayN",
    "com.wireguard.macos",
    "com.cisco.secureclient.gui",
    "com.nebula.karing",
    "io.github.clash-verge-rev.clash-verge-rev",
    "moe.Throne.macosx",
}) do
    wm.rule { bundleId = bundleId, assignToWorkspace = "10" }
end

wm.rule { appNameSubstring = "mpv", layout = "float" }
wm.rule { titleRegex = "^Updating Orion RC$", layout = "float" }
