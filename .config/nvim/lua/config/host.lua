-- The host this nvim runs on and the lazy.nvim lock it reads.
-- The name mirrors the fish overlay: DOTS_HOST, else the first line of ~/.dpopchev/host.
local M = {}

-- name: the host name, or nil when none is set.
function M.name()
  local env = vim.env.DOTS_HOST
  if env and env ~= "" then
    return env
  end
  local home = vim.env.HOME
  if home and home ~= "" then
    local path = home .. "/.dpopchev/host"
    if vim.fn.filereadable(path) == 1 then
      local line = vim.fn.readfile(path, "", 1)[1]
      if line and line ~= "" then
        return line
      end
    end
  end
  return nil
end

-- lockfile: the lock of the named host, else the lazy.nvim default.
function M.lockfile()
  local config = vim.fn.stdpath("config")
  local name = M.name()
  if name then
    return config .. "/hosts/" .. name .. "/lazy-lock.json"
  end
  return config .. "/lazy-lock.json"
end

return M
