---@module 'luassert'

local Tags = require("snacks.picker.source.vim")

describe("tags picker", function()
  local buf, tags, magic, ignorecase, smartcase

  before_each(function()
    buf = vim.api.nvim_create_buf(false, true)
    tags = vim.fn.tempname()
    magic, ignorecase, smartcase = vim.o.magic, vim.o.ignorecase, vim.o.smartcase
    vim.o.magic, vim.o.ignorecase, vim.o.smartcase = true, true, false
  end)

  after_each(function()
    vim.o.magic, vim.o.ignorecase, vim.o.smartcase = magic, ignorecase, smartcase
    vim.api.nvim_buf_delete(buf, { force = true })
    vim.fn.delete(tags)
  end)

  it("searches tag addresses with nomagic while honoring ignorecase", function()
    vim.fn.writefile({ 'Foo\texample.cpp\t/^Foo::~Foo() {$/;"\tf' }, tags)
    vim.bo[buf].tags = tags
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "", "foo::~foo() {" })

    vim.api.nvim_buf_call(buf, function()
      local items = Tags.tags({}, { filter = { search = "", current_buf = buf } })
      assert.are.equal(1, #items)
      vim.cmd(items[1].search)
      assert.are.equal(2, vim.api.nvim_win_get_cursor(0)[1])
    end)
  end)
end)
