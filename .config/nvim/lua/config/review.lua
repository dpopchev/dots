-- lua/config/review.lua
-- Load git-changed files into the quickfix list so a review pass reuses the
-- existing quickfix idiom: step with gmn/gmp, mark reviewed with gmd ([DONE]),
-- clear reviewed with gmR. Per-hunk navigation stays with gitsigns (]h/[h).

local M = {}

---Work tree holding `dir` (default: the working directory) and the git prefix
---that runs at its root, or nil if none.
---@param dir string|nil
---@return { root: string, git: string[] }|nil
function M.repo(dir)
	dir = (dir and dir ~= "") and dir or vim.fn.getcwd()
	-- An exported GIT_DIR / GIT_WORK_TREE (a caller's) must not hijack the lookup.
	local base = { "env", "-u", "GIT_DIR", "-u", "GIT_WORK_TREE", "-u", "GIT_INDEX_FILE", "git" }
	local out = vim.fn.systemlist(vim.list_extend(vim.deepcopy(base), { "-C", dir, "rev-parse", "--show-toplevel" }))
	if vim.v.shell_error ~= 0 or not out[1] or out[1] == "" then
		-- No work tree: fall back to the bare dot repository below $HOME.
		local home = vim.env.HOME
		if home and home ~= "" and vim.fn.isdirectory(home .. "/.dotfiles.cfg") == 1 then
			local prefix = home .. "/"
			if dir == home or dir:sub(1, #prefix) == prefix then
				local git = vim.list_extend(
					base,
					{ "--git-dir=" .. home .. "/.dotfiles.cfg", "--work-tree=" .. home, "-C", home }
				)
				return { root = home, git = git, dot = true }
			end
		end
		return nil
	end
	return { root = out[1], git = vim.list_extend(base, { "-C", out[1] }) }
end

---Run a git command from the repository prefix and return its output lines.
---@param repo { root: string, git: string[] }
---@param args string[]
---@return string[]
local function run(repo, args)
	return vim.fn.systemlist(vim.list_extend(vim.deepcopy(repo.git), args))
end

---New-file line of the first hunk changing `file` vs `rev` (so the cursor lands
---on the change, not line 1). Falls back to 1.
---@param repo { root: string, git: string[] }
---@param rev string
---@param file string
---@return integer
local function first_changed_line(repo, rev, file)
	local diff = run(repo, { "diff", "-U0", "--no-color", rev, "--", file })
	for _, line in ipairs(diff) do
		local start = line:match("^@@ %-%d+,?%d* %+(%d+)")
		if start then
			return tonumber(start)
		end
	end
	return 1
end

---Populate the quickfix list with every file changed vs `rev` (default HEAD),
---including untracked files. Opens the quickfix window.
---@param rev string|nil
function M.review_changes(rev)
	rev = (rev and rev ~= "") and rev or "HEAD"
	local repo = M.repo()
	if not repo then
		vim.notify("Not in a git repository", vim.log.levels.WARN)
		return
	end
	local root = repo.root

	local items, seen = {}, {}
	local function add(list, untracked)
		for _, f in ipairs(list) do
			if f ~= "" and not seen[f] then
				seen[f] = true
				table.insert(items, {
					filename = root .. "/" .. f,
					lnum = untracked and 1 or first_changed_line(repo, rev, f),
					text = untracked and ("[new] " .. f) or f,
				})
			end
		end
	end

	add(run(repo, { "diff", "--name-only", rev }), false)
	-- The home directory is full of untracked files: the dot repository skips them.
	if not repo.dot then
		add(run(repo, { "ls-files", "--others", "--exclude-standard" }), true)
	end

	if #items == 0 then
		vim.notify("No changes vs " .. rev, vim.log.levels.INFO)
		return
	end

	local what = repo.dot and "dotfiles " or ""
	vim.fn.setqflist({}, " ", { title = "Review " .. what .. "changes vs " .. rev, items = items })
	vim.cmd("copen")
end

vim.api.nvim_create_user_command("ReviewChanges", function(opts)
	M.review_changes(opts.args)
end, { nargs = "?", desc = "Load git-changed files into quickfix for review" })

-- Fits the <leader>g Git group; desc is picked up by which-key automatically.
vim.keymap.set("n", "<leader>gv", function()
	M.review_changes()
end, { desc = "Review changed files -> quickfix" })

return M
