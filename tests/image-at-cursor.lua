-- Run from the repository: nvim --clean --headless -l tests/image-at-cursor.lua
vim.opt.rtp:prepend(vim.uv.cwd())
local doc = require("snacks").image.doc
vim.bo.filetype = "markdown"
vim.api.nvim_buf_set_lines(0, 0, -1, false, { "plain text", "", "![image](image.png)" })
vim.treesitter.get_parser(0):parse(true)

local function image_at(row, col)
  vim.api.nvim_win_set_cursor(0, { row, col })
  local done, src
  doc.at_cursor(function(found)
    src = found
    done = true
  end)
  assert(
    vim.wait(1000, function()
      return done
    end),
    "image lookup did not finish"
  )
  return src
end

local src = image_at(3, 1)
assert(src and vim.fs.basename(src) == "image.png", "image not found on its own row")
assert(image_at(2, 0) == nil, "image found one row above its range")
