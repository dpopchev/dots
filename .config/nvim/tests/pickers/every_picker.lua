-- S-0013: every picker is one key away, :Telescope works before any picker key. Exits 1 on failure.
-- Run from $HOME: nvim --headless -c "luafile .config/nvim/tests/pickers/every_picker.lua"
local h = dofile(vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":h") .. "/helpers.lua")

h.run("every_picker: 2 cases", function()
	h.fixture({ ["a.txt"] = "a" })

	-- Case 1: :Telescope find_files typed first thing opens the file picker.
	local ok, err = pcall(vim.cmd, "Telescope find_files")
	if not ok then
		h.fail("case 1: " .. tostring(err))
	end
	h.wait_prompt("case 1")
	h.close()

	-- Case 2: <leader>fa lists every picker.
	h.press("<leader>fa")
	local picker = h.wait_prompt("case 2")
	local listed = #h.results(picker, 30)
	if listed < 30 then
		h.fail(("case 2: %d pickers listed, want 30 or more"):format(listed))
	end
	h.close()
end)
