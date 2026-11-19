-- lua/config/git.lua
-- Conflict-marker navigation and resolution helpers for gitsigns workflow.

-- Standard markers (git default conflictStyle = merge):

--   <<<<<<< HEAD            -- ours
--   …ours content…

--   =======
--   …theirs content…
--   >>>>>>> branch-name     -- theirs
--
-- For diff3 / zdiff3 style, there's also a "|||||||" base section
-- between ours and =======.

local M = {}

---@class ConflictRange
---@field ours_start integer    line of "<<<<<<<"
---@field base_start integer?   line of "|||||||" (diff3 style; nil for merge style)
---@field mid integer           line of "======="
---@field theirs_end integer    line of ">>>>>>>"

---Find the next conflict starting at or after `from_lnum`.
---@param from_lnum integer 1-indexed line number
---@return ConflictRange|nil
local function find_next(from_lnum)
	local buf = vim.api.nvim_get_current_buf()
	local last = vim.api.nvim_buf_line_count(buf)
	for lnum = from_lnum, last do
		local line = vim.api.nvim_buf_get_lines(buf, lnum - 1, lnum, false)[1] or ""

		if line:match("^<<<<<<<") then
			local r = { ours_start = lnum }
			for j = lnum + 1, last do
				local l = vim.api.nvim_buf_get_lines(buf, j - 1, j, false)[1] or ""
				if l:match("^|||||||") and not r.base_start then
					r.base_start = j
				elseif l:match("^=======") and not r.mid then
					r.mid = j
				elseif l:match("^>>>>>>>") then
					r.theirs_end = j
					if r.mid then
						return r
					end
				end
			end
			return nil -- malformed
		end
	end
	return nil
end

---Find the conflict the cursor is inside, else the next one at or below it.
---Walks up to the nearest "<<<<<<<" at/above the cursor; if that conflict's
---span still contains the cursor, it is the target. Otherwise (cursor sits
---between conflicts) fall through to the next conflict at/below the cursor.
---@param cur integer 1-indexed cursor line
---@return ConflictRange|nil
local function find_at_cursor(cur)
	local buf = vim.api.nvim_get_current_buf()
	for lnum = cur, 1, -1 do
		local line = vim.api.nvim_buf_get_lines(buf, lnum - 1, lnum, false)[1] or ""
		if line:match("^<<<<<<<") then
			local r = find_next(lnum)
			if r and r.ours_start <= cur and cur <= r.theirs_end then
				return r
			end
			break -- marker above is stale (its conflict ends before the cursor)
		end
	end
	return find_next(cur)
end

function M.next_conflict()
	local cur = vim.api.nvim_win_get_cursor(0)[1]
	local r = find_next(cur + 1)
	if not r then
		vim.notify("No more conflicts below", vim.log.levels.INFO)
		return
	end
	vim.api.nvim_win_set_cursor(0, { r.ours_start, 0 })
end

function M.prev_conflict()
	local cur = vim.api.nvim_win_get_cursor(0)[1]
	local buf = vim.api.nvim_get_current_buf()

	local last_match
	for lnum = 1, cur - 1 do
		local line = vim.api.nvim_buf_get_lines(buf, lnum - 1, lnum, false)[1] or ""
		if line:match("^<<<<<<<") then
			last_match = lnum
		end
	end
	if not last_match then
		vim.notify("No conflicts above", vim.log.levels.INFO)
		return
	end
	vim.api.nvim_win_set_cursor(0, { last_match, 0 })
end

---Resolve the conflict at or below the cursor.
---@param choice "ours" | "theirs" | "both" | "none"
function M.take(choice)
	local cur = vim.api.nvim_win_get_cursor(0)[1]
	local r = find_at_cursor(cur)
	if not r then
		vim.notify("No conflict at cursor", vim.log.levels.WARN)
		return
	end

	local buf = vim.api.nvim_get_current_buf()
	-- 0-indexed, end-exclusive for nvim_buf_get_lines
	local ours_body_end = (r.base_start or r.mid) - 1
	local theirs_body_beg = r.mid + 1

	-- nvim_buf_get_lines end is exclusive + 0-indexed; ours_body_end is already the
	-- last "ours" line (1-indexed), so it is the correct exclusive end. (Was `- 1`,
	-- which dropped the final line of the ours block.)
	local ours_body = vim.api.nvim_buf_get_lines(buf, r.ours_start, ours_body_end, false)

	local theirs_body = vim.api.nvim_buf_get_lines(buf, theirs_body_beg - 1, r.theirs_end - 1, false)

	local replacement

	if choice == "ours" then
		replacement = ours_body
	elseif choice == "theirs" then
		replacement = theirs_body
	elseif choice == "both" then
		replacement = {}
		vim.list_extend(replacement, ours_body)
		vim.list_extend(replacement, theirs_body)
	elseif choice == "none" then
		replacement = {}
	end

	vim.api.nvim_buf_set_lines(buf, r.ours_start - 1, r.theirs_end, false, replacement)
	vim.notify("Conflict resolved: " .. choice, vim.log.levels.INFO)
end

return M
