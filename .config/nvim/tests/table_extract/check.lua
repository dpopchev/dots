-- Headless check of :TableExtract: runs every case on sample.psv, exits 1 on the first failure.
-- Run: nvim --headless -c "luafile ~/.config/nvim/tests/table_extract/check.lua"
local dir = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h")
local sample = dir .. "/sample.psv"

local function fail(msg)
	io.stderr:write("FAIL " .. msg .. "\n")
	vim.cmd("cquit 1")
end

local function eq(case, got, want)
	if not vim.deep_equal(got, want) then
		fail(("%s\n  want %s\n  got  %s"):format(case, vim.inspect(want), vim.inspect(got)))
	end
end

local notes = {}
vim.notify = function(msg, level)
	table.insert(notes, { msg = msg, level = level })
end

-- The buffer :TableExtract opened: its name, its lines, and csvview attached with its delimiter.
local function result(case, name_suffix, lines, sep)
	local buf = vim.api.nvim_get_current_buf()
	local name = vim.api.nvim_buf_get_name(buf)
	if name:sub(-#name_suffix) ~= name_suffix then
		fail(("%s: buffer name %q does not end with %q"):format(case, name, name_suffix))
	end
	eq(case .. " lines", vim.api.nvim_buf_get_lines(buf, 0, -1, false), lines)
	eq(case .. " buftype", vim.bo[buf].buftype, "nofile")
	local csvview = require("csvview")
	if not vim.wait(3000, function()
		return csvview.is_enabled(buf)
	end, 20) then
		fail(case .. ": csvview is not enabled")
	end
	eq(case .. " delimiter", vim.b[buf].csvview_info.delimiter.text, sep)
end

local function open(path)
	vim.cmd("edit " .. vim.fn.fnameescape(path))
end

local function run()
	if vim.fn.exists(":TableExtract") ~= 2 then
		fail("no :TableExtract command")
	end

	-- 1 table=NAME on a .psv: only that table, leading empty and name fields and one trailing | dropped
	open(sample)
	vim.cmd("TableExtract table=Table B")
	result("table=", "sample.psv:Table B", { "Rule|Description", "B1|one, two", "B2|three" }, "|")

	-- 2 no range, no table: a picker of the table names
	open(sample)
	local offered
	vim.ui.select = function(items, _, on_choice)
		offered = items
		on_choice(items[3])
	end
	vim.cmd("TableExtract")
	eq("picker items", offered, { "Table A", "Table B", "Table C" })
	result("picker", "sample.psv:Table C", { "x|y|z", "p|q|r" }, "|")

	-- 3 range: the first line taken is the header
	open(sample)
	vim.cmd("1,3TableExtract")
	result("range", "sample.psv:1-3", { "Rule|Notes|Value", "R1|-|1", "R2|n|2" }, "|")

	-- 4 range with !: generated header
	open(sample)
	vim.cmd("2,3TableExtract!")
	result("bang", "sample.psv:2-3", { "col1|col2|col3", "R1|-|1", "R2|n|2" }, "|")

	-- 5 header=N: line N of the file is the header, its columns cut like the rows
	open(sample)
	vim.cmd("TableExtract table=Table C header=1")
	result("header=", "sample.psv:Table C", { "Rule|Notes|Value", "x|y|z", "p|q|r" }, "|")

	-- 6 sep=X, and , by default outside a .psv
	local semi = vim.fn.tempname() .. ".txt"
	vim.fn.writefile({ "a;b", "1;2" }, semi)
	open(semi)
	vim.cmd("%TableExtract sep=;")
	result("sep=", ".txt:1-2", { "a;b", "1;2" }, ";")
	local comma = vim.fn.tempname() .. ".txt"
	vim.fn.writefile({ "a,b", "1,2" }, comma)
	open(comma)
	vim.cmd("%TableExtract")
	result("default sep", ".txt:1-2", { "a,b", "1,2" }, ",")

	-- 7 unknown table: an error and no new buffer
	open(sample)
	local before = vim.api.nvim_get_current_buf()
	local count = #vim.api.nvim_list_bufs()
	notes = {}
	vim.cmd("TableExtract table=NOSUCH")
	eq("unknown table buffer", vim.api.nvim_get_current_buf(), before)
	eq("unknown table buffers", #vim.api.nvim_list_bufs(), count)
	eq("unknown table message", notes[1], { msg = "TableExtract: no table NOSUCH", level = vim.log.levels.ERROR })

	-- 8 the help page
	vim.cmd("help :TableExtract")
	eq("help page", vim.fn.expand("%:t"), "table-extract.txt")

	-- 9 sep=ws: columns aligned by blanks, trailing blanks, written back with tabs
	local ws = vim.fn.tempname() .. ".txt"
	vim.fn.writefile({
		"RX                                    drawing             2         0         ",
		"RX_CDSNET                             drawing             2         19        ",
		"   ",
		"RXCRITEXCL                            drawing             2         4373      ",
	}, ws)
	open(ws)
	vim.cmd("%TableExtract! sep=ws")
	result("sep=ws", ".txt:1-4", {
		"col1\tcol2\tcol3\tcol4",
		"RX\tdrawing\t2\t0",
		"RX_CDSNET\tdrawing\t2\t19",
		"RXCRITEXCL\tdrawing\t2\t4373",
	}, "\t")
end

local ok, err = pcall(run)
if not ok then
	fail(tostring(err))
end
print("PASS table_extract: 9 cases")
vim.cmd("qa!")
