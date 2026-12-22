-- <leader>- toggles the directory of the current file in a floating window. Exits 1 on the first failure.
-- Run from $HOME: nvim --headless -c "luafile .config/nvim/tests/explorer/float.lua"
local here = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":h")
local h = dofile(here .. "/../pickers/helpers.lua")

local function floating()
	return vim.api.nvim_win_get_config(0).relative ~= ""
end

h.run("explorer float: 3 cases", function()
	h.fixture({ ["sub/a.txt"] = "a", ["sub/f.txt"] = "f" })

	-- Case 1: <leader>- in the buffer of a file opens its directory in a floating window.
	vim.cmd.edit("sub/f.txt")
	local file_win = vim.api.nvim_get_current_win()
	h.press("<leader>-")
	if not h.wait_for(function()
		return vim.bo.filetype == "oil" and vim.api.nvim_buf_line_count(0) > 1
	end, 3000) then
		h.fail("case 1: no directory view opened, filetype " .. vim.bo.filetype)
	end
	if not floating() then
		h.fail("case 1: the directory opened in a window that is not floating")
	end
	if not vim.api.nvim_buf_get_name(0):match("/sub/$") then
		h.fail("case 1: opened " .. vim.api.nvim_buf_get_name(0) .. ", want the directory sub/")
	end

	-- Case 2: <leader>- again closes the float and leaves the file where it was.
	h.press("<leader>-")
	if not h.wait_for(function()
		return not floating() and vim.bo.filetype ~= "oil"
	end, 3000) then
		h.fail("case 2: the float is still open, filetype " .. vim.bo.filetype)
	end
	if vim.api.nvim_get_current_win() ~= file_win or vim.fn.expand("%:t") ~= "f.txt" then
		h.fail("case 2: back on " .. vim.fn.expand("%:t") .. ", want f.txt in its window")
	end

	-- Case 3: <CR> on a file in the float opens it in the window below and closes the float.
	h.press("<leader>-")
	if not h.wait_for(function()
		return vim.bo.filetype == "oil" and floating() and vim.api.nvim_buf_line_count(0) > 1
	end, 3000) then
		h.fail("case 3: the float did not open again")
	end
	h.press("gg/a.txt<CR>")
	h.press("<CR>")
	if not h.wait_for(function()
		return vim.fn.expand("%:t") == "a.txt"
	end, 3000) then
		h.fail("case 3: <CR> opened " .. vim.fn.expand("%:t") .. ", want a.txt")
	end
	if floating() or #vim.api.nvim_list_wins() ~= 1 then
		h.fail(("case 3: %d windows left, the float still open: %s"):format(#vim.api.nvim_list_wins(), tostring(floating())))
	end
end)
