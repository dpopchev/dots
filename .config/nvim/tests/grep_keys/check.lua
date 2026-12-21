-- Headless check of the grep keys: each case presses a key in a scratch buffer, then reads the
-- prompt line of the picker that opens. Exits 1 on the first failure, 0 when every case passes.
-- Run from $HOME: nvim --headless -c "luafile .config/nvim/tests/grep_keys/check.lua"
local function fail(msg)
	io.stderr:write("FAIL " .. msg .. "\n")
	vim.cmd("cquit 1")
end

local function press(keys)
	vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(keys, true, false, true), "mx", false)
end

-- A scratch buffer holding one line, the cursor on the word "beta".
local function scratch()
	vim.cmd("enew!")
	vim.api.nvim_buf_set_lines(0, 0, -1, false, { "alpha beta gamma" })
	vim.api.nvim_win_set_cursor(0, { 1, 6 })
end

-- Wait for the picker, read its prompt line, close it.
local function prompt_after(case)
	if not vim.wait(3000, function()
		return vim.bo.filetype == "TelescopePrompt"
	end, 20) then
		fail(case .. ": no Telescope prompt opened")
	end
	-- the first line of the prompt buffer is the prompt prefix "> " then the typed text
	local line = vim.api.nvim_buf_get_lines(0, 0, 1, false)[1]:gsub("^> ", "", 1)
	require("telescope.actions").close(vim.api.nvim_get_current_buf())
	vim.wait(3000, function()
		return vim.bo.filetype ~= "TelescopePrompt"
	end, 20)
	return line
end

-- Case 1: <leader>/ in normal mode opens live grep with an empty prompt.
scratch()
press("<leader>/")
local got = prompt_after("case 1")
if got ~= "" then
	fail(("case 1: prompt %q, want empty"):format(got))
end

-- Case 2: <leader>* in normal mode, cursor on a word, opens live grep with that word.
scratch()
press("<leader>*")
got = prompt_after("case 2")
if got ~= "beta" then
	fail(("case 2: prompt %q, want %q"):format(got, "beta"))
end

-- Case 3: <leader>* in visual mode, a selection inside one line, opens live grep with the selection.
scratch()
press("v3l<leader>*")
got = prompt_after("case 3")
if got ~= "beta" then
	fail(("case 3: prompt %q, want %q"):format(got, "beta"))
end

-- Case 4: <leader>fw and <leader>fW answer to no mapping.
for _, lhs in ipairs({ vim.g.mapleader .. "fw", vim.g.mapleader .. "fW" }) do
	if next(vim.fn.maparg(lhs, "n", false, true)) ~= nil then
		fail(("case 4: %q is still mapped in normal mode"):format(lhs))
	end
end

print("PASS grep_keys: 4 cases")
vim.cmd("qa!")
