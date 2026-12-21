-- S-0008: <CR> in a picker opens every marked entry. Exits 1 on the first failure.
-- Run from $HOME: nvim --headless -c "luafile .config/nvim/tests/pickers/open_marked.lua"
local h = dofile(vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":h") .. "/helpers.lua")

h.run("open_marked: 2 cases", function()
	h.fixture({ ["a.txt"] = "a", ["b.txt"] = "b", ["c.txt"] = "c" })

	-- Case 1: two entries marked with <Tab>, then <CR>: both in quickfix, the first open.
	h.press("<leader>ff")
	local picker = h.wait_prompt("case 1")
	h.results(picker, 3)
	local first = picker:get_selection()
	h.press("<Tab>")
	h.press("<Tab>")
	h.press("<CR>")
	h.wait_closed("case 1")
	h.sleep(100)
	local qf = vim.fn.getqflist()
	if #qf ~= 2 then
		h.fail(("case 1: %d entries in quickfix, want 2"):format(#qf))
	end
	local want = vim.fn.fnamemodify(first.path or first.filename or first.value, ":t")
	if vim.fn.expand("%:t") ~= want then
		h.fail(("case 1: %q is open, want %q"):format(vim.fn.expand("%:t"), want))
	end

	-- Case 2: no entry marked, <CR>: the entry under the cursor opens, quickfix unchanged.
	vim.fn.setqflist({}, " ", { title = "sentinel" })
	vim.cmd("enew!")
	h.press("<leader>ff")
	picker = h.wait_prompt("case 2")
	h.results(picker, 3)
	h.press("<CR>")
	h.wait_closed("case 2")
	h.sleep(100)
	if vim.fn.expand("%:t") == "" then
		h.fail("case 2: no file opened")
	end
	if vim.fn.getqflist({ title = 0 }).title ~= "sentinel" then
		h.fail("case 2: the quickfix list changed")
	end
end)
