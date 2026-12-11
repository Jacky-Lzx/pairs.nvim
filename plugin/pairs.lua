if vim.g.loaded_pairs_nvim then
  return
end
vim.g.loaded_pairs_nvim = true

local function trace_command(run)
  return function(args)
    local ok, err = pcall(run, args)
    if not ok then
      vim.notify(tostring(err), vim.log.levels.ERROR, { title = "pairs.nvim", filetype = "text" })
    end
  end
end

local trace_control = trace_command(function(args)
  assert(#args.fargs == 1 and not args.bang, "pairs: use ! only with PairsTrace export {file}")
  require("pairs.trace")[args.fargs[1]]()
end)

local commands = require("pairs.user_command")
local UserCommand = require("base_tools.user_command")
commands.create_many({
  {
    "PairsRainbowToggle",
    function()
      require("pairs.rainbow").toggle()
    end,
    { desc = "Toggle rainbow brackets in the current buffer" },
  },
  {
    "PairsToggle",
    function()
      require("pairs").toggle()
    end,
    { desc = "Toggle pairs.nvim" },
  },
  {
    "PairsInspect",
    function(args)
      local result = require("pairs").explain(args.args, { assume_insert = true })
      vim.notify(
        vim.inspect(result),
        vim.log.levels.INFO,
        { title = "pairs.nvim", filetype = "lua" }
      )
    end,
    {
      nargs = 1,
      desc = "Explain insertion before the cursor without editing text",
      complete = function(lead)
        local keys =
          { '"', "'", "(", ")", "[", "]", "{", "}", "<BS>", "<CR>", "<Space>", "<FastWrap>" }
        return UserCommand.match_candidates(keys, lead)
      end,
    },
  },
  UserCommand.group("PairsTrace", {
    on_unknown = trace_command(function(args)
      assert(#args.fargs == 1 and not args.bang, "pairs: use ! only with PairsTrace export {file}")
      error("pairs: expected start, stop, show, clear, or export {file}", 0)
    end),
    actions = {
      { name = "start", run = trace_control },
      { name = "stop", run = trace_control },
      { name = "show", run = trace_control },
      { name = "clear", run = trace_control },
      {
        name = "export",
        run = trace_command(function(args)
          assert(#args.fargs == 2, "pairs: usage: PairsTrace[!] export {file}")
          local path = args.fargs[2]
          require("pairs.trace").export(path, args.bang)
          vim.notify("Trace exported to " .. path, vim.log.levels.INFO, { title = "pairs.nvim" })
        end),
        complete = { "file" },
      },
    },
  }, {
    nargs = "+",
    bang = true,
    desc = "Trace actual pairing decisions and export local reproduction data",
  }),
})
