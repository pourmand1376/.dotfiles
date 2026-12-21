local M = {}

local palettes = {
  light = {
    base00 = "#fff8f5",
    base01 = "#fceae2",
    base02 = "#f6e5dd",
    base03 = "#7f6f66",
    base04 = "#52443c",
    base05 = "#221a15",
    base06 = "#221a15",
    base07 = "#221a15",
    base08 = "#ba1a1a",
    base09 = "#983931",
    base0A = "#765847",
    base0B = "#8c4f27",
    base0C = "#906b56",
    base0D = "#626033",
    base0E = "#a85e2e",
    base0F = "#a00b0b",
    bg = "#fff8f5",
    surface = "#fceae2",
    text = "#221a15",
    accent = "#8c4f27",
    secondary = "#765847",
    tertiary = "#626033",
    error = "#ba1a1a",
    red = "#ba1a1a",
    green = "#8c4f27",
    yellow = "#765847",
    blue = "#626033",
    magenta = "#a85e2e",
    cyan = "#906b56",
  },
  dark = {
    base00 = "#1a120d",
    base01 = "#271e19",
    base02 = "#312823",
    base03 = "#9f8d84",
    base04 = "#d7c2b8",
    base05 = "#f0dfd7",
    base06 = "#f0dfd7",
    base07 = "#f0dfd7",
    base08 = "#ffb4ab",
    base09 = "#f2baab",
    base0A = "#e5bfaa",
    base0B = "#ffb68c",
    base0C = "#e5bea9",
    base0D = "#ccc992",
    base0E = "#ffb88f",
    base0F = "#ffd8d4",
    bg = "#1a120d",
    surface = "#271e19",
    text = "#f0dfd7",
    accent = "#ffb68c",
    secondary = "#e5bfaa",
    tertiary = "#ccc992",
    error = "#ffb4ab",
    red = "#ffb4ab",
    green = "#ffb68c",
    yellow = "#e5bfaa",
    blue = "#ccc992",
    magenta = "#ffb88f",
    cyan = "#e5bea9",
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
