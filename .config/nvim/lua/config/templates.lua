-- New-file skeletons: opening a new file whose name matches a registered
-- pattern pre-fills the empty buffer from templates/<file>.
-- Add a template by dropping a file in ~/.config/nvim/templates and adding a
-- pattern -> filename row below.

local template_dir = vim.fn.stdpath("config") .. "/templates"

-- BufNewFile glob -> template filename under template_dir
local templates = {
	["*.a3.md"] = "a3.md",
}

local function loader(path)
	return function(args)
		local buf = args.buf
		-- Only fill a genuinely empty buffer, never clobber existing content.
		local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
		if #lines > 1 or (lines[1] and lines[1] ~= "") then
			return
		end
		if vim.fn.filereadable(path) ~= 1 then
			vim.notify("template not found: " .. path, vim.log.levels.WARN)
			return
		end
		vim.api.nvim_buf_set_lines(buf, 0, -1, false, vim.fn.readfile(path))
		vim.api.nvim_win_set_cursor(0, { 1, 0 })
	end
end

local group = vim.api.nvim_create_augroup("FileTemplates", { clear = true })
for pattern, file in pairs(templates) do
	vim.api.nvim_create_autocmd("BufNewFile", {
		group = group,
		pattern = pattern,
		desc = "Load template for " .. pattern,
		callback = loader(template_dir .. "/" .. file),
	})
end
