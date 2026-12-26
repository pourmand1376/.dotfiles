local M = {}

local palettes = {
  light = {
    base00 = "#f9f9ff",
    base01 = "#ededf4",
    base02 = "#e7e8ee",
    base03 = "#6f727a",
    base04 = "#44474e",
    base05 = "#191c20",
    base06 = "#191c20",
    base07 = "#191c20",
    base08 = "#ba1a1a",
    base09 = "#883d46",
    base0A = "#555f71",
    base0B = "#405f90",
    base0C = "#677489",
    base0D = "#6f5675",
    base0E = "#4d73ac",
    base0F = "#a00b0b",
    bg = "#f9f9ff",
    surface = "#ededf4",
    text = "#191c20",
    accent = "#405f90",
    secondary = "#555f71",
    tertiary = "#6f5675",
    error = "#ba1a1a",
    red = "#ba1a1a",
    green = "#405f90",
    yellow = "#555f71",
    blue = "#6f5675",
    magenta = "#4d73ac",
    cyan = "#677489",
  },
  dark = {
    base00 = "#111318",
    base01 = "#1d2024",
    base02 = "#282a2f",
    base03 = "#8e9099",
    base04 = "#c4c6cf",
    base05 = "#e2e2e9",
    base06 = "#e2e2e9",
    base07 = "#e2e2e9",
    base08 = "#ffb4ab",
    base09 = "#debec3",
    base0A = "#bdc7dc",
    base0B = "#a9c7ff",
    base0C = "#b6c1d8",
    base0D = "#dcbce1",
    base0E = "#8fb6ff",
    base0F = "#ffd8d4",
    bg = "#111318",
    surface = "#1d2024",
    text = "#e2e2e9",
    accent = "#a9c7ff",
    secondary = "#bdc7dc",
    tertiary = "#dcbce1",
    error = "#ffb4ab",
    red = "#ffb4ab",
    green = "#a9c7ff",
    yellow = "#bdc7dc",
    blue = "#dcbce1",
    magenta = "#8fb6ff",
    cyan = "#b6c1d8",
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
