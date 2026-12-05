-- Run from the repository: nvim --clean --headless -l tests/image-lifecycle.lua
vim.opt.rtp:prepend(vim.uv.cwd())
local tmp = vim.fn.tempname()
vim.fn.mkdir(tmp, "p")
require("snacks").setup({ image = { enabled = true, cache = tmp .. "/cache" } })
local terminal = require("snacks.image.terminal")
terminal._terminal = { terminal = "kitty", version = "test" }
terminal._env = { name = "kitty", supported = true, placeholders = true, remote = false }
local requests = {}
terminal.request = function(request)
  requests[#requests + 1] = vim.deepcopy(request)
end
local Image = require("snacks.image.image")
local Placement = require("snacks.image.placement")

local function spinner_count(buf)
  local count = 0
  for _, mark in ipairs(vim.api.nvim_buf_get_extmarks(buf, Placement.ns, 0, -1, { details = true })) do
    for _, chunk in ipairs(mark[4].virt_text or {}) do
      if chunk[1]:find("loading") then
        count = count + 1
      end
    end
  end
  return count
end

-- Use a real conversion/placement, but never write graphics to the terminal.
local png = tmp .. "/image.png"
local result = vim.system({ "magick", "-size", "30x40", "xc:steelblue", png }):wait()
assert(result.code == 0, result.stderr)
vim.cmd.edit(png)
local buf = vim.api.nvim_get_current_buf()
local p = Snacks.image.buf._attach(buf)
assert(
  vim.wait(10000, function()
    return p:ready() and p._state ~= nil
  end),
  "image never rendered"
)
for _ = 1, 3 do
  vim.cmd.enew()
  assert(
    vim.wait(1000, function()
      return p.hidden
    end),
    "image was not hidden"
  )
  vim.cmd.buffer(buf)
  assert(
    vim.wait(1000, function()
      return not p.hidden
    end),
    "image stayed hidden after returning to its buffer"
  )
end

-- Explicitly hidden inline placements must stay hidden after an update.
local inline = Placement.new(buf, png, { inline = true })
inline:hide()
inline:update()
vim.wait(100)
assert(inline.hidden, "buffer restoration overrode inline concealment")
inline:close()

-- Deleting one placement must not affect another placement of the same image.
local img = p.img
local other = Placement.new(buf, png)
assert(other.img == img)
other:close()
assert(requests[#requests].p == other.id, "deleted the loop index instead of the placement ID")
assert(img.sent, "discarded image data while another placement still exists")
p:close()
assert(requests[#requests].d == "I", "last placement did not free image data")
assert(not img.sent, "last placement left the image marked as already sent")
requests = {}
local reopened = Placement.new(buf, png)
assert(reopened.img == img and img.sent, "cached image was not sent again")
assert(requests[1].t == "f", "reopening did not transmit image data")
reopened:close()

-- Exercise spinner completion deterministically without racing conversion.
for _, closed in ipairs({ false, true }) do
  local spinner_buf = vim.api.nvim_create_buf(false, true)
  local ready = false
  local spinner = setmetatable({
    buf = spinner_buf,
    opts = {},
    eids = {},
    img = {
      ready = function()
        return ready
      end,
      failed = function()
        return false
      end,
      _convert = {
        current = function()
          return { name = "convert" }
        end,
      },
    },
  }, Placement)
  spinner:progress()
  assert(
    vim.wait(1000, function()
      return spinner_count(spinner_buf) == 1
    end),
    "spinner never started"
  )
  spinner.closed = closed
  ready = true
  assert(
    vim.wait(1000, function()
      return spinner_count(spinner_buf) == 0
    end),
    "spinner survived completion/closure"
  )
  vim.api.nvim_buf_clear_namespace(spinner_buf, Placement.ns, 0, -1)
  vim.wait(200)
  assert(spinner_count(spinner_buf) == 0, "leaked timer redrew the spinner")
  vim.api.nvim_buf_delete(spinner_buf, { force = true })
end

-- Hiding an inline image must also restore lines hidden by conceal_lines.
local concealed_buf = vim.api.nvim_create_buf(false, true)
local concealed = setmetatable({ buf = concealed_buf, eids = {}, hidden = true }, Placement)
concealed:_render({ { row = 0, col = 0, end_row = 1, conceal = "", conceal_lines = "" } })
local marks = vim.api.nvim_buf_get_extmarks(concealed_buf, Placement.ns, 0, -1, { details = true })
assert(marks[1][4].conceal == nil and marks[1][4].conceal_lines == nil, "hidden image still conceals text")
vim.api.nvim_buf_delete(concealed_buf, { force = true })
Placement.clean()
Image.clear()
vim.fn.delete(tmp, "rf")
print("Image lifecycle: buffer restore, inline hiding, placement deletion, re-send, spinner cleanup, concealment OK")
vim.cmd("qa!")
