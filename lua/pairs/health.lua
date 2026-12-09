local M = {}

local required_base_tools = "^0.1.16"

function M.check()
  vim.health.start("pairs.nvim")
  if vim.fn.has("nvim-0.12") == 0 then
    vim.health.error("Neovim 0.12+ is required", { "Upgrade Neovim" })
    return
  end

  local ok, base_tools = pcall(require, "base_tools")
  if not ok then
    vim.health.error("Could not load base-tools.nvim:\n" .. tostring(base_tools), {
      "Install base-tools.nvim " .. required_base_tools,
    })
    return
  end

  local version = type(base_tools) == "table" and base_tools.version
  if type(version) ~= "string" or not vim.version.range(required_base_tools):has(version) then
    local found = type(version) == "string" and version or "no version reported"
    vim.health.error(
      ("base-tools.nvim %s is required (found %s)"):format(required_base_tools, found),
      {
        "Install a compatible base-tools.nvim version",
      }
    )
    return
  end

  vim.health.ok("base-tools.nvim " .. version .. " is compatible.")

  local issues = {}
  local function problem(level, message, advice)
    issues[#issues + 1] = { level = level, message = message, advice = advice }
  end
  local plugin = package.loaded.pairs
  local status = plugin and plugin.status()
  if not status or not status.initialized then
    vim.health.info("Not initialized; pairing checks deferred until activation.")
    return
  end
  if not status.enabled then
    vim.health.info("Pairing is disabled; mapping checks skipped. Details: :PairsInfo")
    return
  end
  local conflicts = vim.list_extend(vim.deepcopy(status.conflicts), status.surround.conflicts or {})
  if #conflicts > 0 then
    table.sort(conflicts)
    problem(
      "warn",
      "Mappings owned elsewhere: "
        .. table.concat(conflicts, ", ")
        .. "; pairing actions on these keys are unavailable.",
      { "Compose the mappings with their current owner or configure different keys" }
    )
  end

  table.sort(issues, function(a, b)
    if a.level ~= b.level then
      return a.level == "error"
    end
    return a.message < b.message
  end)
  for _, issue in ipairs(issues) do
    vim.health[issue.level](issue.message, issue.advice)
  end
  if #issues == 0 then
    vim.health.ok("Pairing handlers and configured mappings are available.")
  end
  vim.health.info("Details: :PairsInfo")
end

return M
