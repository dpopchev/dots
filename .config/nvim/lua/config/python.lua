-- lua/config/python.lua
-- Bootstrap project-local Python before plugins load.
-- Assumption: one Neovim session = one project.

local M = {}

local function is_executable(path)
	return vim.fn.executable(path) == 1
end

local function prepend_path(bin_dir)
	local path = vim.env.PATH or ""
	local parts = vim.split(path, ":", { plain = true })

	if parts[1] == bin_dir then
		return
	end

	local filtered = {}
	for _, p in ipairs(parts) do
		if p ~= "" and p ~= bin_dir then
			table.insert(filtered, p)
		end
	end

	vim.env.PATH = table.concat(vim.list_extend({ bin_dir }, filtered), ":")
end

local function detect_root()
	return vim.fs.root(0, {
		"pyproject.toml",
		"uv.lock",
		"poetry.lock",
		"requirements.txt",
		"setup.py",
		".git",
	}) or vim.uv.cwd()
end

local function detect_poetry_python(root)
	if vim.fn.executable("poetry") ~= 1 then
		return nil
	end
	if vim.fn.filereadable(root .. "/pyproject.toml") ~= 1 then
		return nil
	end

	local out = vim.fn.system({ "poetry", "env", "info", "-p" })
	if vim.v.shell_error ~= 0 then
		return nil
	end

	local venv = vim.trim(out)
	local py = venv .. "/bin/python"
	if is_executable(py) then
		return py
	end

	return nil
end

local function detect_active_venv()
	local venv = vim.env.VIRTUAL_ENV
	if not venv or venv == "" then
		return nil
	end
	local py = venv .. "/bin/python"
	if is_executable(py) then
		return py
	end
	return nil
end

local function detect_project_python(root)
	local candidates = {
		root .. "/.venv/bin/python",
		root .. "/venv/bin/python",
	}

	for _, py in ipairs(candidates) do
		if is_executable(py) then
			return py
		end
	end

	-- An already-active virtualenv (launched from `poetry shell` or a sourced
	-- .venv) names the interpreter for free. Prefer it over the slow
	-- `poetry env info -p` subprocess below, which otherwise blocks startup.
	local active = detect_active_venv()
	if active then
		return active
	end

	return detect_poetry_python(root)
end

function M.setup()
	local root = detect_root()
	local py = detect_project_python(root)
	if not py then
		return
	end

	local bin_dir = vim.fs.dirname(py)
	local venv = vim.fs.dirname(bin_dir)

	vim.g.python3_host_prog = py
	vim.g.project_python = py
	vim.g.project_venv = venv
	vim.env.VIRTUAL_ENV = venv
	prepend_path(bin_dir)
end

M.setup()

return M
