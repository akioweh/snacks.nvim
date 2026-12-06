---@module "luassert"

local Actions = require("snacks.explorer.actions")
local Tree = require("snacks.explorer.tree")
local stub = require("luassert.stub")

describe("explorer add", function()
  it("reports a file open failure without updating the tree or picker", function()
    local snapshot = assert:snapshot()
    require("mini.test").finally(function()
      snapshot:revert()
    end)

    local path = svim.fs.normalize(vim.fn.tempname())
    stub(Snacks, "input", function(_, confirm)
      confirm(vim.fs.basename(path))
    end)
    local open = stub(io, "open", function()
      return nil, "Permission denied"
    end)
    local notify = stub(Snacks.notify, "error")
    local tree_open = stub(Tree, "open")
    local refresh = stub(Tree, "refresh")
    local update = stub(Actions, "update")

    Actions.actions.explorer_add({
      dir = function()
        return vim.fs.dirname(path)
      end,
    })

    assert.stub(open).was_called_with(path, "w")
    assert.stub(notify).was_called_with("Failed to create `" .. path .. "`:\n- Permission denied")
    assert.stub(tree_open).was_not_called()
    assert.stub(refresh).was_not_called()
    assert.stub(update).was_not_called()
  end)
end)
