-- :TableExtract -- copy one table of a delimited file into a scratch buffer shown by csvview.
-- The pure functions (split, parse_args, table_names, extract) hold the rules; the
-- command only reads the source buffer and opens the result. See :help :TableExtract.
local M = {}

local KEYS = { sep = true, table = true, header = true }

--- The sep= word for columns aligned by blanks: split on runs of blanks, written back with tabs.
M.WS = "ws"

--- Split a line on a literal separator, or on runs of blanks for M.WS; quotes are not interpreted.
---@param line string
---@param sep string
---@return string[]
function M.split(line, sep)
	if sep == M.WS then
		return vim.split(vim.trim(line), "%s+", { trimempty = true })
	end
	return vim.split(line, sep, { plain = true })
end

--- The separator the extracted lines are joined with: a tab for M.WS, else sep itself.
---@param sep string
---@return string
local function joiner(sep)
	return sep == M.WS and "\t" or sep
end

--- The first non-empty field of a line: a psv-table's name.
---@param fields string[]
---@return string?
local function first_name(fields)
	for _, f in ipairs(fields) do
		if f ~= "" then
			return f
		end
	end
end

--- Parse the raw argument string: sep=X table=NAME header=N; a table name may hold spaces.
---@param raw string
---@return {sep: string?, table: string?, header: integer?}?, string? error
function M.parse_args(raw)
	local spec = {}
	local text = vim.trim(raw or "")
	if text == "" then
		return spec
	end
	-- Each key starts at the line start or after a space; its value runs to the next key.
	local starts = {}
	local pos = 1
	while true do
		local s, e, key = text:find("%f[%w](%a+)=", pos)
		if not s then
			break
		end
		if KEYS[key] and (s == 1 or text:sub(s - 1, s - 1) == " ") then
			table.insert(starts, { s = s, e = e, key = key })
		end
		pos = e + 1
	end
	if #starts == 0 or starts[1].s ~= 1 then
		return nil, ("unknown argument %s (use sep=, table=, header=)"):format(text:match("^%S+"))
	end
	for i, k in ipairs(starts) do
		local stop = starts[i + 1] and starts[i + 1].s - 1 or #text
		local value = vim.trim(text:sub(k.e + 1, stop))
		if k.key == "header" then
			local n = tonumber(value)
			if not n or n < 1 or n % 1 ~= 0 then
				return nil, ("header=%s is not a line number"):format(value)
			end
			spec.header = n
		elseif k.key == "sep" then
			if value == "" then
				return nil, "sep= needs a separator (sep=\\t for a tab, sep=ws for blank-aligned columns)"
			end
			spec.sep = value == "\\t" and "\t" or value
		else
			spec.table = value
		end
	end
	return spec
end

--- The distinct table names of the lines, in file order.
---@param lines string[]
---@param sep string
---@return string[]
function M.table_names(lines, sep)
	local names, seen = {}, {}
	for _, line in ipairs(lines) do
		local name = first_name(M.split(line, sep))
		if name and not seen[name] then
			seen[name] = true
			table.insert(names, name)
		end
	end
	return names
end

--- Cut a line's fields: the leading empty field, the name field when shared, one trailing empty field.
---@param fields string[]
---@param drop_name boolean
---@return string[]
local function cut(fields, drop_name)
	local out = vim.list_slice(fields, 1)
	if #out > 1 and out[1] == "" then
		table.remove(out, 1)
	end
	if drop_name and #out > 1 then
		table.remove(out, 1)
	end
	if #out > 1 and out[#out] == "" then
		table.remove(out)
	end
	return out
end

--- Build the lines of the extracted table.
---@param rows {lnum: integer, text: string}[] the candidate lines, already limited to the range
---@param opts {sep: string, table: string?, header_text: string?, header: integer?, bang: boolean}
---@return string[]?, string? error
function M.extract(rows, opts)
	local sep = opts.sep
	local taken = {}
	for _, row in ipairs(rows) do
		if row.text ~= "" and row.lnum ~= opts.header then
			local fields = M.split(row.text, sep)
			-- A blank-only line holds no fields under sep=ws.
			if #fields > 0 and (not opts.table or first_name(fields) == opts.table) then
				table.insert(taken, fields)
			end
		end
	end
	if #taken == 0 then
		return nil, opts.table and ("no table %s"):format(opts.table) or "no lines to extract"
	end

	-- The name field is dropped when every line taken shares it, as a psv-table does.
	local shared = first_name(taken[1])
	local drop_name = #taken > 0 and shared ~= nil
	for _, fields in ipairs(taken) do
		if first_name(fields) ~= shared then
			drop_name = false
			break
		end
	end
	-- One line alone that is not a table row keeps all its fields.
	if not opts.table and #taken == 1 then
		drop_name = false
	end

	local out = {}
	for _, fields in ipairs(taken) do
		table.insert(out, cut(fields, drop_name))
	end

	local header
	if opts.bang then
		local width = 0
		for _, fields in ipairs(out) do
			width = math.max(width, #fields)
		end
		header = {}
		for i = 1, width do
			header[i] = "col" .. i
		end
	elseif opts.header_text then
		header = cut(M.split(opts.header_text, sep), drop_name)
	end

	local join = joiner(sep)
	local lines = header and { table.concat(header, join) } or {}
	for _, fields in ipairs(out) do
		table.insert(lines, table.concat(fields, join))
	end
	return lines
end

--- The separator of a buffer when sep= is not given: | for a .psv, else a comma.
---@param bufnr integer
---@return string
local function default_sep(bufnr)
	return vim.api.nvim_buf_get_name(bufnr):match("%.psv$") and "|" or ","
end

local function err(msg)
	vim.notify("TableExtract: " .. msg, vim.log.levels.ERROR)
end

--- Open the lines in a new scratch buffer in the current window and attach csvview.
---@param name string
---@param lines string[]
---@param sep string
local function open(name, lines, sep)
	-- A second extract of the same table replaces the first.
	for _, b in ipairs(vim.api.nvim_list_bufs()) do
		if vim.api.nvim_buf_get_name(b) == name then
			vim.api.nvim_buf_delete(b, { force = true })
		end
	end
	local buf = vim.api.nvim_create_buf(true, true)
	vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
	vim.api.nvim_buf_set_name(buf, name)
	vim.bo[buf].bufhidden = "hide"
	vim.api.nvim_win_set_buf(0, buf)
	require("csvview").enable(buf, {
		parser = { delimiter = sep },
		view = { header_lnum = 1 },
	})
end

--- The :TableExtract command.
---@param cmd vim.api.keyset.create_user_command.command_args
function M.command(cmd)
	local spec, perr = M.parse_args(cmd.args)
	if not spec then
		return err(perr)
	end
	local src = vim.api.nvim_get_current_buf()
	local sep = spec.sep or default_sep(src)
	local total = vim.api.nvim_buf_line_count(src)
	if spec.header and spec.header > total then
		return err(("header=%d is outside the file (%d lines)"):format(spec.header, total))
	end

	local first, last = 1, total
	if cmd.range > 0 then
		first, last = cmd.line1, cmd.line2
	end
	local texts = vim.api.nvim_buf_get_lines(src, first - 1, last, false)
	local rows = {}
	for i, text in ipairs(texts) do
		rows[i] = { lnum = first + i - 1, text = text }
	end

	local file = vim.api.nvim_buf_get_name(src)
	if file == "" then
		file = vim.fn.getcwd() .. "/[No Name]"
	end

	local function finish(table_name)
		-- With no header= and no !, the first line taken is the header, as it stands.
		local header_text = spec.header
			and vim.api.nvim_buf_get_lines(src, spec.header - 1, spec.header, false)[1]
		local lines, xerr = M.extract(rows, {
			sep = sep,
			table = table_name,
			header = spec.header,
			header_text = header_text,
			bang = cmd.bang,
		})
		if not lines then
			return err(xerr)
		end
		local label = table_name or (first .. "-" .. last)
		open(("%s:%s"):format(file, label), lines, joiner(sep))
	end

	if spec.table or cmd.range > 0 then
		return finish(spec.table)
	end
	local names = M.table_names(texts, sep)
	if #names == 0 then
		return err("no tables in this buffer")
	end
	vim.ui.select(names, { prompt = "Table: " }, function(choice)
		if choice then
			finish(choice)
		end
	end)
end

--- Complete the keys, and after table= the table names of the current buffer (names may hold spaces).
---@param arglead string
---@param cmdline string
---@return string[]
function M.complete(arglead, cmdline)
	local typed = cmdline:match("table=(.*)$")
	if typed and not typed:find("%s%a+=") then
		local buf = vim.api.nvim_get_current_buf()
		local spec = M.parse_args(cmdline:match("TableExtract!?%s*(.*)$") or "") or {}
		local sep = spec.sep or default_sep(buf)
		local names = M.table_names(vim.api.nvim_buf_get_lines(buf, 0, -1, false), sep)
		-- Vim replaces only arglead, so return each name from where arglead starts in it.
		local before = typed:sub(1, #typed - #arglead)
		if arglead:find("^table=") then
			before = ""
		end
		local out = {}
		for _, name in ipairs(names) do
			if vim.startswith(name, before .. arglead:gsub("^table=", "")) then
				local rest = name:sub(#before + 1)
				table.insert(out, arglead:find("^table=") and ("table=" .. rest) or rest)
			end
		end
		return out
	end
	return vim.tbl_filter(function(k)
		return vim.startswith(k, arglead)
	end, { "sep=", "table=", "header=" })
end

vim.api.nvim_create_user_command("TableExtract", M.command, {
	nargs = "*",
	range = true,
	bang = true,
	complete = M.complete,
	desc = "Copy one table (table=NAME or a range) into a csvview scratch buffer; :help :TableExtract",
})

return M
