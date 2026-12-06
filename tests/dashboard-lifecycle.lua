-- Run from the repository: nvim --clean --headless -l tests/dashboard-lifecycle.lua
vim.opt.rtp:prepend(vim.fn.getcwd())
require("snacks")
local dashboard = Snacks.dashboard

local function open()
  return dashboard.open({ win = 0, sections = { { text = "dashboard" } } })
end

local function check_cursor(instance)
  local handlers = vim.api.nvim_get_autocmds({ group = instance.augroup, event = "CursorMoved", buffer = instance.buf })
  assert(#handlers == 1, "each dashboard should have exactly one cursor handler")
end

local first = open()
vim.cmd.vsplit()
local second = open()
local closed, second_closed, second_updates = 0, 0, 0
vim.api.nvim_create_autocmd("User", {
  pattern = "SnacksDashboardClosed",
  callback = function()
    closed = closed + 1
  end,
})
second.on("Closed", function()
  second_closed = second_closed + 1
end, second.augroup)
second.on("UpdatePre", function()
  second_updates = second_updates + 1
end, second.augroup)

dashboard.update()
assert(second_updates == 1, "a dashboard's refresh should not run another dashboard's UpdatePre handlers")
check_cursor(first)
check_cursor(second)

-- A listed buffer emits both BufDelete and BufWipeout.
vim.bo[first.buf].buflisted = true
vim.api.nvim_buf_delete(first.buf, { force = true })
assert(closed == 1, "expected one Closed notification for the first dashboard")
assert(second_closed == 0, "closing the first dashboard ran the second dashboard's cleanup")
assert(not first.augroup, "closed dashboard retained its augroup")
assert(vim.api.nvim_buf_is_valid(second.buf), "the second dashboard buffer was wiped")

dashboard.update()
assert(second_updates == 2, "the surviving dashboard did not update exactly once")
check_cursor(second)

vim.api.nvim_buf_delete(second.buf, { force = true })
assert(closed == 2 and second_closed == 1, "expected one Closed notification for the second dashboard")
