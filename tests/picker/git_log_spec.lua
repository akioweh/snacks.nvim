local Git = require("snacks.picker.source.git")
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
end
