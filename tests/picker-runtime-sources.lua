-- Run from the repository: nvim --clean --headless -l tests/picker-runtime-sources.lua
local cwd = vim.fn.getcwd()
vim.opt.rtp:prepend(cwd)
require("snacks")
local source = require("snacks.picker.source.vim")

local tmp = vim.fn.tempname()
vim.fn.mkdir(tmp .. "/vim", "p")
vim.fn.chdir(tmp)
local ok, err = pcall(function()
  local runtime = "vim/inspect"
  local relative = "vim/snacks-test.lua"
  local runtime_file = vim.env.VIMRUNTIME .. "/lua/" .. runtime .. ".lua"
  assert(vim.fn.filereadable(runtime_file) == 1, runtime_file)
  vim.fn.writefile({ "return function() end" }, relative)

  local origin = vim.api.nvim_create_buf(false, true)
  local function check(desc, callback, file)
    vim.api.nvim_create_autocmd("User", { desc = desc, callback = callback })
    vim.keymap.set("n", "<F5>", callback, { desc = desc, buffer = origin })
    local keymaps = source.keymaps({ modes = { "n" }, ["local"] = true }, { filter = { current_buf = origin } })
    local autocmd = vim.tbl_filter(function(item)
      return item.desc == desc
    end, source.autocmds())[1]
    assert(keymaps[1] and keymaps[1].file == file, "keymaps: expected " .. file)
    assert(autocmd and autocmd.file == file, "autocmds: expected " .. file)
  end

  check("embedded source", assert(loadstring("return function() end", "@" .. runtime))(), runtime_file)
  check("relative source", assert(loadfile(relative))(), relative)
end)
vim.fn.chdir(cwd)
vim.fn.delete(tmp, "rf")
assert(ok, err)
