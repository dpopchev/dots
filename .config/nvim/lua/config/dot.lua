-- lua/config/dot.lua
-- The bare dotfiles repository (~/.dotfiles.cfg) seen from nvim: its tracked files.

local M = {}

-- Explicit --git-dir / --work-tree win over a caller's GIT_DIR / GIT_WORK_TREE.
M.git = {
	"git",
	"--git-dir=" .. vim.env.HOME .. "/.dotfiles.cfg",
	"--work-tree=" .. vim.env.HOME,
}

---Tracked dotfiles relative to $HOME; empty when the git dir is missing.
---@return string[]
function M.files()
	if vim.fn.isdirectory(vim.env.HOME .. "/.dotfiles.cfg") == 0 then
		return {}
	end
	local cmd = vim.list_extend(vim.deepcopy(M.git), { "ls-files" })
	-- ls-files prints paths relative to the cwd, so run from $HOME.
	local res = vim.system(cmd, { cwd = vim.env.HOME, text = true }):wait()
	if res.code ~= 0 then
		return {}
	end
	return vim.split(res.stdout or "", "\n", { plain = true, trimempty = true })
end

return M
