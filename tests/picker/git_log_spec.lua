local Git = require("snacks.picker.source.git")
local Proc = require("snacks.picker.source.proc")
local stub = require("luassert.stub")

for _, scope in ipairs({ "current_file", "current_line" }) do
  for _, named in ipairs({ false, true }) do
    it(("ignores %s buffers for git log (%s)"):format(named and "named scratch" or "unnamed", scope), function()
      local buf = vim.api.nvim_create_buf(false, named)
      if named then
        vim.api.nvim_buf_set_name(buf, "git-log-scratch")
      end

      local warn = stub(Snacks.notify, "warn")
      local ok, finder = pcall(
        Git.log,
        { [scope] = true },
        { filter = { current_buf = buf, current_win = 0, search = "" } }
      )
      warn:revert()
      vim.api.nvim_buf_delete(buf, { force = true })

      assert(ok, finder)
      assert.stub(warn).was_called_with("Current buffer has no file")
      finder(function()
        error("file-scoped git log should return no results for this buffer")
      end)
    end)
  end

  for _, buftype in ipairs({ "acwrite", "nowrite" }) do
    it(("uses the tracked path for %s buffers (%s)"):format(buftype, scope), function()
      local buf = vim.api.nvim_create_buf(false, false)
      vim.api.nvim_buf_set_name(buf, "tests/picker/git_log_spec.lua")
      vim.bo[buf].buftype = buftype
      local file = vim.api.nvim_buf_get_name(buf)
      local line = vim.api.nvim_win_get_cursor(0)[1]
      local warn = stub(Snacks.notify, "warn")
      local proc = stub(Proc, "proc", function()
        return function() end
      end)
      local ok, err = pcall(function()
        Git.log({ [scope] = true }, {
          filter = { current_buf = buf, current_win = 0, search = "" },
          opts = function(_, opts)
            return opts
          end,
        })(function() end)
      end)
      proc:revert()
      warn:revert()
      vim.api.nvim_buf_delete(buf, { force = true })

      assert(ok, err)
      assert.stub(warn).was_not_called()
      assert.stub(proc).was_called(2)
      local args = proc.calls[2].vals[1].args
      assert.same(scope == "current_line" and (line .. ",+1:" .. file) or file, args[#args])
    end)
  end
end
