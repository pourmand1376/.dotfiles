local M = {}

local palettes = {
  light = {
    base00 = "#fff8f3",
    base01 = "#f7ecdf",
    base02 = "#f2e7d9",
    base03 = "#7a7162",
    base04 = "#4e4639",
    base05 = "#201b13",
    base06 = "#201b13",
    base07 = "#201b13",
    base08 = "#ba1a1a",
    base09 = "#933b2d",
    base0A = "#6d5c3f",
    base0B = "#7b580c",
    base0C = "#85704d",
    base0D = "#4d6544",
    base0E = "#956b0f",
    base0F = "#a00b0b",
    bg = "#fff8f3",
    surface = "#f7ecdf",
    text = "#201b13",
    accent = "#7b580c",
    secondary = "#6d5c3f",
    tertiary = "#4d6544",
    error = "#ba1a1a",
    red = "#ba1a1a",
    green = "#7b580c",
    yellow = "#6d5c3f",
    blue = "#4d6544",
    magenta = "#956b0f",
    cyan = "#85704d",
  },
  dark = {
    base00 = "#17130b",
    base01 = "#241f17",
    base02 = "#2f2921",
    base03 = "#9a8f80",
    base04 = "#d1c5b4",
    base05 = "#ece1d4",
    base06 = "#ece1d4",
    base07 = "#ece1d4",
    base08 = "#ffb4ab",
    base09 = "#edbca5",
    base0A = "#dac3a0",
    base0B = "#edc06c",
    base0C = "#e0ccae",
    base0D = "#b3cea6",
    base0E = "#f3d49b",
    base0F = "#ffd8d4",
    bg = "#17130b",
    surface = "#241f17",
    text = "#ece1d4",
    accent = "#edc06c",
    secondary = "#dac3a0",
    tertiary = "#b3cea6",
    error = "#ffb4ab",
    red = "#ffb4ab",
    green = "#edc06c",
    yellow = "#dac3a0",
    blue = "#b3cea6",
    magenta = "#f3d49b",
    cyan = "#e0ccae",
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
