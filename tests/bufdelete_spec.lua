---@module "luassert"

local bufdelete = require("snacks.bufdelete")

describe("bufdelete.delete", function()
  it("skips a window closed by a BufLeave autocmd", function()
    local original_win = vim.api.nvim_get_current_win()
    local original_buf = vim.api.nvim_get_current_buf()
    local buf = vim.api.nvim_create_buf(true, false)
    vim.api.nvim_win_set_buf(original_win, buf)
    vim.cmd.split()

    local wins = vim.fn.win_findbuf(buf)
    vim.api.nvim_create_autocmd("BufLeave", {
      buffer = buf,
      once = true,
      callback = function()
        vim.api.nvim_win_close(wins[2], false)
      end,
    })

    bufdelete.delete({ buf = buf, wipe = true })

    assert.is_false(vim.api.nvim_win_is_valid(wins[2]))
    assert.is_true(vim.api.nvim_win_is_valid(wins[1]))
    assert.is_false(vim.api.nvim_buf_is_valid(buf))
    vim.api.nvim_win_set_buf(wins[1], original_buf)
  end)
end)
