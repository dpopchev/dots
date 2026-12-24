-- In a directory view <leader>ff and <leader>/ search below that directory. Exits 1 on the first failure.
-- Run from $HOME: nvim --headless -c "luafile .config/nvim/tests/explorer/search.lua"
local here = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":h")
local h = dofile(here .. "/../pickers/helpers.lua")

local function open_dir(case, keys)
	vim.cmd.edit("sub/f.txt")
	h.press(keys)
	if not h.wait_for(function()
		return vim.bo.filetype == "oil" and vim.api.nvim_buf_line_count(0) > 1
	end, 3000) then
		h.fail(case .. ": no directory view opened, filetype " .. vim.bo.filetype)
	end
end

h.run("explorer search: 3 cases", function()
	h.fixture({ ["top.txt"] = "needle", ["sub/f.txt"] = "needle", ["sub/deep/d.txt"] = "needle" })

	-- Case 1: <leader>ff in sub/ lists the files below it, deep ones too, none above.
	open_dir("case 1", "-")
	h.press("<leader>ff")
	local paths = h.results(h.wait_prompt("case 1"), 2)
	if #paths ~= 2 or not h.any(paths, "deep/d%.txt$") or h.any(paths, "top%.txt$") then
		h.fail("case 1: found " .. vim.inspect(paths) .. ", want f.txt and deep/d.txt")
	end
	h.close()

	-- Case 2: <leader>/ in sub/ greps below it only.
	h.press("<leader>/")
	local picker = h.wait_prompt("case 2")
	h.press("needle")
	paths = h.results(picker, 2)
	if #paths ~= 2 or not h.any(paths, "deep/d%.txt$") or h.any(paths, "top%.txt$") then
		h.fail("case 2: grep hit " .. vim.inspect(paths) .. ", want f.txt and deep/d.txt")
	end
	h.close()

	-- Case 3: from the float, the picked file opens in the window under it, the float gone.
	vim.cmd("enew!")
	open_dir("case 3", "<leader>-")
	h.press("<leader>ff")
	h.wait_prompt("case 3")
	h.press("d.txt")
	h.sleep(300)
	h.press("<CR>")
	if not h.wait_for(function()
		return vim.fn.expand("%:t") == "d.txt"
	end, 3000) then
		h.fail("case 3: <CR> opened " .. vim.fn.expand("%:t") .. ", want d.txt")
	end
	if vim.api.nvim_win_get_config(0).relative ~= "" or #vim.api.nvim_list_wins() ~= 1 then
		h.fail(("case 3: %d windows left, want the one of d.txt"):format(#vim.api.nvim_list_wins()))
	end
end)
