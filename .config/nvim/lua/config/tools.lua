-- lua/config/tools.lua
-- Which executables this config calls are missing, and how to install them.
-- Reports only, never installs; <leader>hh raises the warning, in the same
-- "[WARN] <tool> not found: <effect>; fix: <command>" form as the tmux
-- session saves popup (~/.tmux/scripts/session-saves.sh).

local M = {}

-- The package manager of this machine, detected as conf.d/xdpkg.fish and
-- ~/.dpopchev/lib/pkg.sh detect it: the first binary found in /usr/bin.
local function pkg_manager()
	for _, pair in ipairs({ { "dnf", "dnf" }, { "apt-get", "apt" }, { "pacman", "pacman" }, { "zypper", "zypper" } }) do
		if vim.uv.fs_stat("/usr/bin/" .. pair[1]) then
			return pair[2]
		end
	end
end

-- Install hints per package manager: xi is the fish abbreviation for
-- `xdpkg install`; ~/.dpopchev/bin/dots setup-nvim installs the tools that
-- have a source. The pacman names are confirmed with pacman -Si on the WSL
-- machine; a manager without a table gets the plain "install <tool>".
local release = "~/.dpopchev/bin/dots setup-nvim (GitHub release, no Fedora package)"
local fixes_by_manager = {
	pacman = {
		["bash-language-server"] = "xi bash-language-server",
		["yaml-language-server"] = "xi yaml-language-server",
		["pyright-langserver"] = "xi pyright",
		["prettier"] = "xi prettier",
		["vscode-json-language-server"] = "npm install -g --prefix ~/.local vscode-langservers-extracted",
		["fish-lsp"] = "npm install -g --prefix ~/.local fish-lsp (AUR only)",
		["ruff"] = "xi ruff",
		["shellcheck"] = "xi shellcheck",
		["shfmt"] = "xi shfmt",
		["rg"] = "xi ripgrep",
		["fd"] = "xi fd",
		["lua-language-server"] = "xi lua-language-server",
		["stylua"] = "xi stylua",
		["taplo"] = "xi taplo-cli",
	},
	dnf = {
		["bash-language-server"] = "xi nodejs-bash-language-server",
		["yaml-language-server"] = "npm install -g --prefix ~/.local yaml-language-server",
		["pyright-langserver"] = "npm install -g --prefix ~/.local pyright",
		["prettier"] = "npm install -g --prefix ~/.local prettier",
		["vscode-json-language-server"] = "npm install -g --prefix ~/.local vscode-langservers-extracted",
		["fish-lsp"] = "npm install -g --prefix ~/.local fish-lsp",
		["ruff"] = "xi ruff",
		["shellcheck"] = "xi ShellCheck",
		["shfmt"] = "xi shfmt",
		["rg"] = "xi ripgrep",
		["fd"] = "xi fd-find",
		["lua-language-server"] = release,
		["stylua"] = release,
		["taplo"] = release,
	},
}
local fixes = fixes_by_manager[pkg_manager()] or {}

-- Tools the keys shell out to, outside LSP and formatting.
local cli = {
	{ "rg", "<leader>/ and <leader>fw grep" },
	{ "fd", "<leader>ff find files" },
	{ "tmux", "M-hjkl into panes, e from a shell pane" },
}

---@return { tool: string, used_by: string, fix: string }[]
function M.missing()
	local list, seen = {}, {}
	local function check(tool, used_by)
		if not tool or seen[tool] then
			return
		end
		seen[tool] = true
		if vim.fn.executable(tool) == 0 then
			table.insert(list, { tool = tool, used_by = used_by, fix = fixes[tool] or ("install " .. tool) })
		end
	end

	-- LSP servers: every config file under lsp/, as lua/config/lsp.lua enables them.
	for name, kind in vim.fs.dir(vim.fn.stdpath("config") .. "/lsp") do
		if kind == "file" and name:match("%.lua$") then
			local server = name:gsub("%.lua$", "")
			local cfg = vim.lsp.config[server]
			local cmd = cfg and type(cfg.cmd) == "table" and cfg.cmd[1]
			check(cmd, ("LSP %s for %s"):format(server, table.concat(cfg and cfg.filetypes or {}, ", ")))
		end
	end

	-- Formatters named in conform's formatters_by_ft.
	local ok, conform = pcall(require, "conform")
	if ok then
		for ft, names in pairs(conform.formatters_by_ft or {}) do
			if type(names) == "table" then
				for _, f in ipairs(names) do
					if type(f) == "string" and not f:match("^trim_") then
						local info = conform.get_formatter_info(f)
						check(info.command, ("format %s (%s)"):format(ft, f))
					end
				end
			end
		end
	end

	for _, c in ipairs(cli) do
		check(c[1], c[2])
	end

	table.sort(list, function(a, b)
		return a.tool < b.tool
	end)
	return list
end

-- One WARN notification listing every missing tool; silent when none is.
function M.warn()
	local list = M.missing()
	if #list == 0 then
		return
	end
	local lines = {}
	for _, e in ipairs(list) do
		table.insert(lines, ("[WARN] %s not found: %s; fix: %s"):format(e.tool, e.used_by, e.fix))
	end
	vim.notify(table.concat(lines, "\n"), vim.log.levels.WARN, { title = "missing tools" })
end

-- The same list on stdout, one line per tool, for `nvim --headless` callers
-- such as modules/setup-nvim; one [done] line when nothing is missing.
function M.report()
	local list = M.missing()
	if #list == 0 then
		io.stdout:write("[done] nvim tools: none missing\n")
		return
	end
	for _, e in ipairs(list) do
		io.stdout:write(("[warn] %s not found: %s, fix: %s\n"):format(e.tool, e.used_by, e.fix))
	end
end

return M
