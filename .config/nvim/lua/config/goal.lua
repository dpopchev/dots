-- lua/config/goal.lua
-- ZG ("Z Goal"): in the Claude Code prompt opened with C-g, turn a pasted
-- `board goal` line -- wrapped by tmux into rows, ^M at each break, a
-- "paste:" prefix -- into one line starting at /goal, then write and quit
-- like ZZ so the prompt returns to the chat. Without a /goal it only warns.

local M = {}

---@param lines string[]
---@return string|nil
function M.flatten(lines)
	local text = table.concat(lines, " "):gsub("\r", " ")
	local start = text:find("/goal", 1, true)
	if not start then
		return nil
	end
	return vim.trim((text:sub(start):gsub("%s+", " ")))
end

---@param buf integer
---@return boolean
function M.reformat(buf)
	local line = M.flatten(vim.api.nvim_buf_get_lines(buf, 0, -1, false))
	if not line then
		return false
	end
	vim.api.nvim_buf_set_lines(buf, 0, -1, false, { line })
	-- A prompt read with CRLF endings is fileformat=dos and would be written back with a ^M.
	vim.bo[buf].fileformat = "unix"
	return true
end

function M.apply()
	if not M.reformat(0) then
		vim.notify("[WARN] no /goal in buffer: nothing changed", vim.log.levels.WARN)
		return
	end
	vim.cmd("x")
end

vim.keymap.set("n", "ZG", M.apply, { desc = "Goal: flatten pasted /goal to one line, write + quit" })

return M
