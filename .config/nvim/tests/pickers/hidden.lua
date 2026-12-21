-- S-0012: find and grep reach hidden files and skip .git/. Exits 1 on the first failure.
-- Run from $HOME: nvim --headless -c "luafile .config/nvim/tests/pickers/hidden.lua"
local h = dofile(vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":h") .. "/helpers.lua")

h.run("hidden: 2 cases", function()
	h.fixture({
		["a.txt"] = "hay",
		[".github/x.yml"] = "needle",
		[".git/config"] = "needle",
	})

	-- Case 1: the file picker lists .github/x.yml and nothing under .git/.
	h.press("<leader>ff")
	local paths = h.results(h.wait_prompt("case 1"), 2)
	if not h.any(paths, "%.github/x%.yml$") then
		h.fail("case 1: .github/x.yml is not listed: " .. table.concat(paths, " "))
	end
	if h.any(paths, "%.git/") then
		h.fail("case 1: a path under .git/ is listed: " .. table.concat(paths, " "))
	end
	h.close()

	-- Case 2: live grep of needle lists the match in .github/x.yml and none under .git/.
	h.press("<leader>/")
	local picker = h.wait_prompt("case 2")
	h.press("needle")
	paths = h.results(picker, 1)
	if not h.any(paths, "%.github/x%.yml$") then
		h.fail("case 2: no match in .github/x.yml: " .. table.concat(paths, " "))
	end
	if h.any(paths, "%.git/") then
		h.fail("case 2: a match under .git/: " .. table.concat(paths, " "))
	end
	h.close()
end)
