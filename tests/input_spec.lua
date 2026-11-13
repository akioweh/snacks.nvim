---@module 'luassert'

local input = require("snacks.input")

it("hides the prompt only when its position is false", function()
  local hidden = input({ prompt = "Hidden prompt", prompt_pos = false, icon_pos = false }, function() end)
  local statuscolumn = vim.wo[hidden.win].statuscolumn
  local hidden_title = vim.api.nvim_win_get_config(hidden.win).title
  hidden:close()
  assert.are.equal(" ", statuscolumn)
  assert.is_nil(hidden_title)

  local visible = input({
    prompt = "Cleared prompt",
    config = function(opts)
      opts.prompt = nil
    end,
  }, function() end)
  local title = vim.api.nvim_win_get_config(visible.win).title
  visible:close()
  assert.are.equal(" Input", title[1][1])
end)
