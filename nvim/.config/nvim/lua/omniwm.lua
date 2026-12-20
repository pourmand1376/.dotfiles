local M = {}

local palettes = {
  light = {
    base00 = "#fcf8ff",
    base01 = "#f0ecf4",
    base02 = "#eae7ef",
    base03 = "#73717b",
    base04 = "#47464f",
    base05 = "#1b1b21",
    base06 = "#1b1b21",
    base07 = "#1b1b21",
    base08 = "#ba1a1a",
    base09 = "#8b3b46",
    base0A = "#5d5c71",
    base0B = "#595892",
    base0C = "#72708a",
    base0D = "#7a5368",
    base0E = "#6c6ca7",
    base0F = "#a00b0b",
    bg = "#fcf8ff",
    surface = "#f0ecf4",
    text = "#1b1b21",
    accent = "#595892",
    secondary = "#5d5c71",
    tertiary = "#7a5368",
    error = "#ba1a1a",
    red = "#ba1a1a",
    green = "#595892",
    yellow = "#5d5c71",
    blue = "#7a5368",
    magenta = "#6c6ca7",
    cyan = "#72708a",
  },
  dark = {
    base00 = "#131318",
    base01 = "#201f25",
    base02 = "#2a292f",
    base03 = "#928f9a",
    base04 = "#c8c5d0",
    base05 = "#e5e1e9",
    base06 = "#e5e1e9",
    base07 = "#e5e1e9",
    base08 = "#ffb4ab",
    base09 = "#e3bcc4",
    base0A = "#c6c4dd",
    base0B = "#c2c1ff",
    base0C = "#bab8d6",
    base0D = "#eab9d2",
    base0E = "#918fff",
    base0F = "#ffd8d4",
    bg = "#131318",
    surface = "#201f25",
    text = "#e5e1e9",
    accent = "#c2c1ff",
    secondary = "#c6c4dd",
    tertiary = "#eab9d2",
    error = "#ffb4ab",
    red = "#ffb4ab",
    green = "#c2c1ff",
    yellow = "#c6c4dd",
    blue = "#eab9d2",
    magenta = "#918fff",
    cyan = "#bab8d6",
  },
}

local state = _G.omniwm_state or {}
_G.omniwm_state = state

local see_through = {
  "Normal", "NormalNC", "SignColumn", "EndOfBuffer", "LineNr", "FoldColumn",
  "CursorLineNr", "CursorLineSign", "CursorLineFold",
}

local function picker_highlights(c)
  return {
    TelescopeNormal = { link = "NormalFloat" },
    TelescopeBorder = { link = "FloatBorder" },
    TelescopeTitle = { fg = c.bg, bg = c.base0D, bold = true },
    TelescopePromptPrefix = { fg = c.base0D },
    TelescopeSelection = { link = "CursorLine" },
    TelescopeMatching = { fg = c.base0A, bold = true },
    MiniPickNormal = { link = "NormalFloat" },
    MiniPickBorder = { link = "FloatBorder" },
    MiniPickBorderText = { fg = c.base0D, bold = true },
    MiniPickPrompt = { fg = c.base05 },
    MiniPickMatchCurrent = { link = "CursorLine" },
    MiniPickMatchRanges = { fg = c.base0A, bold = true },
  }
end

local function apply(opts)
  local background = vim.o.background
  local colors = palettes[background] or palettes.dark
  state.active = true
  state.background = background

  local scheme = {}
  for name, value in pairs(colors) do
    if name:match("^base0%x$") then
      scheme[name] = value
    end
  end
  local announced = false
  local watch = vim.api.nvim_create_autocmd("ColorScheme", {
    once = true,
    callback = function()
      announced = true
    end,
  })
  require("base16-colorscheme").setup(scheme)
  pcall(vim.api.nvim_del_autocmd, watch)
  if vim.o.background ~= background then
    vim.o.background = background
  end

  for group, spec in pairs(picker_highlights(colors)) do
    vim.api.nvim_set_hl(0, group, spec)
  end
  if opts.transparent then
    for _, group in ipairs(see_through) do
      local spec = vim.api.nvim_get_hl(0, { name = group, link = false })
      spec.bg, spec.ctermbg = nil, nil
      vim.api.nvim_set_hl(0, group, spec)
    end
  end

  vim.g.colors_name = "omniwm"
  if not announced then
    vim.api.nvim_exec_autocmds("ColorScheme", { pattern = "omniwm", modeline = false })
  end
  vim.api.nvim_exec_autocmds("User", { pattern = "OmniWMColors", modeline = false, data = vim.deepcopy(colors) })
end

function M.setup(opts)
  if state.busy then
    return
  end
  if opts ~= nil then
    state.opts = opts
  end
  state.busy = true
  local ok, problem = pcall(apply, state.opts or {})
  state.busy = false
  if not ok then
    error(problem, 0)
  end
end

local function reapply()
  if not state.active then
    return
  end
  local current = vim.g.colors_name
  if current ~= nil and current ~= "omniwm" then
    return
  end
  package.loaded["omniwm"] = nil
  local ok, omniwm = pcall(require, "omniwm")
  if ok then
    pcall(omniwm.setup)
  end
end

local events = vim.api.nvim_create_augroup("OmniWM", { clear = true })
vim.api.nvim_create_autocmd("Signal", { group = events, pattern = "SIGUSR1", callback = reapply })
vim.api.nvim_create_autocmd("OptionSet", {
  group = events,
  pattern = "background",
  callback = function()
    if state.background ~= vim.o.background then
      reapply()
    end
  end,
})

return M
