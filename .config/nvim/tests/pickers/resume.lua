-- S-0009: a closed picker reopens where it was left. Exits 1 on the first failure.
-- Run from $HOME: nvim --headless -c "luafile .config/nvim/tests/pickers/resume.lua"
local h = dofile(vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":h") .. "/helpers.lua")

h.run("resume: 2 cases", function()
	h.fixture({ ["a.txt"] = "a", ["b.txt"] = "b", ["c.txt"] = "c" })

	-- Three pickers used, each with a typed prompt, and closed.
	for _, typed in ipairs({ "a", "b", "c" }) do
		h.press("<leader>ff")
		h.wait_prompt("setup " .. typed)
		h.press(typed)
		h.sleep(200)
		h.close()
	end

	-- Case 1: <leader>fl reopens the last picker with its prompt.
	h.press("<leader>fl")
	h.wait_prompt("case 1")
	if h.prompt() ~= "c" then
		h.fail(("case 1: prompt %q, want %q"):format(h.prompt(), "c"))
	end
	h.close()

	-- Case 2: <leader>fL lists the closed pickers, the three among them.
	h.press("<leader>fL")
	local picker = h.wait_prompt("case 2")
	local listed = #h.results(picker, 3)
	if listed < 3 then
		h.fail(("case 2: %d pickers listed, want 3 or more"):format(listed))
	end
	h.close()
end)
