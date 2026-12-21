-- S-0010: the key - opens the directory of the current file. Exits 1 on the first failure.
-- Run from $HOME: nvim --headless -c "luafile .config/nvim/tests/explorer/check.lua"
local here = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":h")
local h = dofile(here .. "/../pickers/helpers.lua")

h.run("explorer: 3 cases", function()
	local dir = h.fixture({ ["sub/a.txt"] = "a", ["sub/f.txt"] = "f" })

	-- Case 1: - in the buffer of a file opens its directory, the cursor on that file.
	vim.cmd.edit("sub/f.txt")
	local win = vim.api.nvim_get_current_win()
	h.press("-")
	if not h.wait_for(function()
		return vim.bo.filetype == "oil" and vim.api.nvim_buf_line_count(0) > 1
	end, 3000) then
		h.fail("case 1: no directory view opened, filetype " .. vim.bo.filetype)
	end
	h.sleep(200)
	if vim.api.nvim_get_current_win() ~= win then
		h.fail("case 1: the directory opened in another window")
	end
	if not vim.api.nvim_buf_get_name(0):match("/sub/$") then
		h.fail("case 1: opened " .. vim.api.nvim_buf_get_name(0) .. ", want the directory sub/")
	end
	if not vim.api.nvim_get_current_line():match("f%.txt") then
		h.fail(("case 1: the cursor is on %q, want f.txt"):format(vim.api.nvim_get_current_line()))
	end

	-- Case 2: opening the directory itself, as nvim <dir> does, gives the same view.
	vim.cmd("enew!")
	vim.cmd.edit(dir .. "/sub")
	if not h.wait_for(function()
		return vim.bo.filetype == "oil"
	end, 3000) then
		h.fail("case 2: the directory opened with filetype " .. vim.bo.filetype)
	end

	-- Case 3: <leader>ee and <leader>ef answer to no mapping.
	for _, lhs in ipairs({ vim.g.mapleader .. "ee", vim.g.mapleader .. "ef" }) do
		if next(vim.fn.maparg(lhs, "n", false, true)) ~= nil then
			h.fail(("case 3: %q is still mapped"):format(lhs))
		end
	end
end)
