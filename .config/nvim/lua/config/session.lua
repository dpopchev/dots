-- Per-directory sessions, inside tmux only: the session of the working
-- directory is written on exit and after a save, and sourced only by
-- :SessionRestore (tmux-resurrect starts nvim with +SessionRestore).

if not vim.env.TMUX then
	return
end

local function session_file()
	local dir = vim.fn.stdpath("state") .. "/sessions"
	local name = vim.fn.getcwd():gsub("/", "%%")
	return dir, dir .. "/" .. name .. ".vim"
end

-- A real file buffer: listed, a normal buffer, named, and not under .git.
local function is_real_file(buf)
	if not vim.bo[buf].buflisted or vim.bo[buf].buftype ~= "" then
		return false
	end
	local name = vim.api.nvim_buf_get_name(buf)
	if name == "" or name:find("/%.git/") then
		return false
	end
	return vim.fn.filereadable(name) == 1
end

local function has_real_file()
	for _, buf in ipairs(vim.api.nvim_list_bufs()) do
		if is_real_file(buf) then
			return true
		end
	end
	return false
end

local function save()
	if not has_real_file() then
		return
	end
	local ok, err = pcall(function()
		local dir, file = session_file()
		vim.fn.mkdir(dir, "p")
		local saved = vim.o.sessionoptions
		vim.o.sessionoptions = "buffers,curdir,tabpages,winsize"
		local done, msg = pcall(vim.cmd, "mksession! " .. vim.fn.fnameescape(file))
		vim.o.sessionoptions = saved
		if not done then
			error(msg, 0)
		end
	end)
	if not ok then
		vim.notify("session not saved: " .. tostring(err), vim.log.levels.WARN)
	end
end

local group = vim.api.nvim_create_augroup("DirSession", { clear = true })
vim.api.nvim_create_autocmd({ "VimLeavePre", "BufWritePost" }, {
	group = group,
	desc = "Write the session of the working directory",
	callback = save,
})

vim.api.nvim_create_user_command("SessionRestore", function()
	local _, file = session_file()
	if vim.fn.filereadable(file) ~= 1 then
		return
	end
	local ok, err = pcall(vim.cmd, "source " .. vim.fn.fnameescape(file))
	if ok then
		vim.notify("session restored: " .. file)
	else
		vim.notify("session not restored: " .. tostring(err), vim.log.levels.WARN)
	end
end, { desc = "Restore the session of the working directory" })
