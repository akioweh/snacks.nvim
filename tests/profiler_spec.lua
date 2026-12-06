---@module 'luassert'

describe("profiler", function()
  it("preserves nil returns on the first traced require", function()
    local original_require = _G.require
    local vim_f, loaded_f = rawget(vim, "F"), package.loaded["vim.F"]
    -- Simulate startup before vim.F has been loaded.
    rawset(vim, "F", nil)
    package.loaded["vim.F"] = nil

    local ok, err = pcall(function()
      local core = assert(loadfile("lua/snacks/profiler/core.lua"))()
      core._require = function(name)
        if name == "profiler-test-module" then
          return nil, "value", nil
        end
        return original_require(name)
      end
      core.start({ globals = {}, filter_mod = { default = false }, filter_fn = {} })
      local function check(...)
        assert.are.equal(3, select("#", ...))
        assert.are.same({ [2] = "value" }, { ... })
      end
      check(require("profiler-test-module"))
    end)

    _G.require = original_require
    rawset(vim, "F", vim_f)
    package.loaded["vim.F"] = loaded_f
    assert(ok, err)
  end)
end)
