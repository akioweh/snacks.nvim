describe("picker virtual file preview", function()
  it("loads hyphenated URI schemes and leaves drive-relative and malformed paths alone", function()
    local uri = "roslyn-source-generated://snacks-preview-test"
    vim.api.nvim_create_autocmd("BufReadCmd", {
      pattern = uri,
      once = true,
      callback = function(ev)
        vim.api.nvim_buf_set_lines(ev.buf, 0, -1, false, { "generated content" })
      end,
    })

    local buf = vim.api.nvim_create_buf(false, true)
    local shown
    local preview = {
      set_title = function() end,
      set_buf = function(_, b)
        shown = b
      end,
      loc = function() end,
      reset = function() end,
      notify = function() end,
    }
    local file = require("snacks.picker.preview").file
    local item = { file = uri }
    file({ item = item, buf = buf, preview = preview })
    assert.is_not_nil(shown)
    assert.same({ "generated content" }, vim.api.nvim_buf_get_lines(shown, 0, -1, false))
    vim.api.nvim_buf_delete(shown, { force = true })

    for _, path in ipairs({ "C:snacks-preview-test", "-roslyn://snacks-preview-test" }) do
      item = { file = path }
      assert.is_false(file({ item = item, buf = buf, preview = preview }))
      assert.is_nil(item.buf)
    end
    vim.api.nvim_buf_delete(buf, { force = true })
  end)
end)
