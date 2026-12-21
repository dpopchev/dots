-- S-0011: one <Esc> closes a picker from its insert-mode prompt. Exits 1 on failure.
-- Run from $HOME: nvim --headless -c "luafile .config/nvim/tests/pickers/esc_closes.lua"
local h = dofile(vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":h") .. "/helpers.lua")

h.run("esc_closes: 1 case", function()
	h.fixture({ ["a.txt"] = "a" })
	local origin = vim.api.nvim_get_current_win()
	h.press("<leader>ff")
	h.wait_prompt("open")
	h.press("<Esc>")
	h.wait_closed("one <Esc>")
	if vim.api.nvim_get_current_win() ~= origin then
		h.fail("the cursor is not back in the window the picker was opened from")
	end
end)
