---@module "luassert"

local api = vim.api
local dashboard = require("snacks.dashboard")

describe("dashboard cursor", function()
  it("ignores cursor moves when the original window shows another buffer", function()
    vim.cmd("tabnew")
    local tab = api.nvim_get_current_tabpage()
    local win = api.nvim_get_current_win()
    local dash = dashboard.open({
      win = win,
      row = 2,
      col = 2,
      sections = { { desc = "Action", action = ":echo 1" } },
    })

    local ok, err = pcall(function()
      assert.are.equal(3, api.nvim_win_get_cursor(win)[1])
      vim.cmd("split")
      local split = api.nvim_get_current_win()
      api.nvim_set_current_win(win)
      vim.cmd("enew")
      api.nvim_set_current_win(split)
      assert.are.equal(dash.buf, api.nvim_win_get_buf(split))
      local previous_errmsg = vim.v.errmsg
      vim.v.errmsg = ""
      api.nvim_exec_autocmds("CursorMoved", { buffer = dash.buf })
      local errmsg = vim.v.errmsg
      vim.v.errmsg = previous_errmsg
      assert.are.equal("", errmsg)
      assert.are.equal(1, api.nvim_win_get_cursor(win)[1])
    end)
    vim.cmd.tabclose({ args = { api.nvim_tabpage_get_number(tab) }, bang = true })
    assert(ok, err)
  end)
end)
