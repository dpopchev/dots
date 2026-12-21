-- Shared steps of the headless picker checks. A check runs as a coroutine that sleeps through
-- vim.defer_fn, so the main loop keeps running: typed keys, the prompt's insert mode and the
-- finder jobs are handled as in a live session.
local M = {}

function M.fail(msg)
	io.stderr:write("FAIL " .. msg .. "\n")
	vim.cmd("cquit 1")
end

-- Run `steps` as the check; fail if it is not done within 30 seconds.
function M.run(name, steps)
	vim.defer_fn(function()
		M.fail(name .. ": timed out")
	end, 30000)
	coroutine.wrap(function()
		local ok, err = pcall(steps)
		if not ok then
			M.fail(tostring(err))
		end
		print("PASS " .. name)
		vim.cmd("qa!")
	end)()
end

function M.sleep(ms)
	local co = coroutine.running()
	vim.defer_fn(function()
		coroutine.resume(co)
	end, ms)
	coroutine.yield()
end

-- Sleep until `pred` holds; false once `ms` have passed.
function M.wait_for(pred, ms)
	local waited = 0
	while not pred() do
		if waited >= ms then
			return false
		end
		M.sleep(20)
		waited = waited + 20
	end
	return true
end

-- Type `keys` as the user would, remapped, then let the main loop handle them.
function M.press(keys)
	vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(keys, true, false, true), "m", false)
	M.sleep(100)
end

-- A fresh directory holding `files` (relative path -> content), made the working directory.
function M.fixture(files)
	local dir = vim.fn.tempname()
	for path, content in pairs(files) do
		local full = dir .. "/" .. path
		vim.fn.mkdir(vim.fn.fnamemodify(full, ":h"), "p")
		vim.fn.writefile(vim.split(content, "\n"), full)
	end
	vim.cmd.cd(dir)
	return dir
end

-- The picker that opened, once its prompt is in insert mode.
function M.wait_prompt(case)
	if not M.wait_for(function()
		return vim.bo.filetype == "TelescopePrompt" and vim.fn.mode() == "i"
	end, 3000) then
		M.fail(case .. ": no picker opened")
	end
	return require("telescope.actions.state").get_current_picker(vim.api.nvim_get_current_buf())
end

function M.wait_closed(case)
	if not M.wait_for(function()
		return vim.bo.filetype ~= "TelescopePrompt"
	end, 1000) then
		M.fail(case .. ": the picker is still open")
	end
end

function M.close()
	require("telescope.actions").close(vim.api.nvim_get_current_buf())
	M.wait_closed("close")
	vim.cmd("stopinsert")
	M.sleep(50)
end

function M.prompt()
	return (vim.api.nvim_buf_get_lines(0, 0, 1, false)[1] or ""):gsub("^> ", "", 1)
end

-- The paths of the results of `picker`, once `n` have come in or 3 seconds passed.
function M.results(picker, n)
	local function started()
		return type(picker.manager) == "table"
	end
	M.wait_for(function()
		return started() and picker.manager:num_results() >= n
	end, 3000)
	M.sleep(300)
	local paths = {}
	if not started() then
		return paths
	end
	for entry in picker.manager:iter() do
		table.insert(paths, entry.filename or entry.path or entry.value)
	end
	return paths
end

function M.any(paths, pattern)
	for _, p in ipairs(paths) do
		if p:match(pattern) then
			return true
		end
	end
	return false
end

return M
