---@module "luassert"

local function palette_writes(stdout_tty, ui_send)
  local writes = { stdout = {}, ui = {} }
  local api = vim.tbl_extend("force", vim.api, {
    nvim_create_autocmd = function() end,
    nvim_list_uis = function()
      return { { chan = 1, stdout_tty = stdout_tty } }
    end,
    nvim_get_hl = function()
      return { fg = 0x123456 }
    end,
  })
  api.nvim_ui_send = ui_send and function(data)
    table.insert(writes.ui, data)
  end or nil

  local env = setmetatable({
    vim = setmetatable({
      api = api,
      env = {},
      v = { shell_error = 0 },
      fn = setmetatable({
        has = function()
          return 0 -- Simulate Neovim 0.9 for the stdout fallback.
        end,
        system = function()
          return ".\n"
        end,
        writefile = function() end,
      }, { __index = vim.fn }),
    }, { __index = vim }),
    io = {
      write = function(data)
        table.insert(writes.stdout, data)
      end,
    },
    Snacks = {
      config = {
        style = function() end,
        get = function(_, defaults)
          return defaults
        end,
      },
      terminal = function() end,
    },
  }, { __index = _G })
  local lazygit = setfenv(assert(loadfile("lua/snacks/lazygit.lua")), env)()
  lazygit.open()
  return writes
end

describe("lazygit palette escapes", function()
  local escape = "\27]4;241;#123456\7"

  it("does not write to stdout for a legacy GUI", function()
    assert.same({ stdout = {}, ui = {} }, palette_writes(false, false))
  end)

  it("writes to stdout for a legacy TUI", function()
    assert.same({ stdout = { escape }, ui = {} }, palette_writes(true, false))
  end)

  it("uses the UI API instead of stdout when available", function()
    assert.same({ stdout = {}, ui = { escape } }, palette_writes(true, true))
  end)
end)
