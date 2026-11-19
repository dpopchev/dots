-- lua/config/checkhealth.lua
-- Suppress leaking .vimrc options inside :checkhealth and other read-only views.
local group = vim.api.nvim_create_augroup("FixCheckhealth", { clear = true })

vim.api.nvim_create_autocmd("FileType", {
	group = group,
	pattern = { "checkhealth", "help", "qf", "lspinfo", "man" },
	callback = function()
		vim.opt_local.colorcolumn = "" -- kill the red bar
		vim.opt_local.cursorline = false -- no row highlight
		vim.opt_local.list = false -- no listchars rendering
		vim.opt_local.conceallevel = 0 -- show everything literally
		vim.opt_local.concealcursor = ""
		vim.opt_local.textwidth = 0 -- no autowrap
		vim.opt_local.wrap = true -- wrap visually (don't cut)
		vim.opt_local.linebreak = true -- wrap at word boundary

		vim.opt_local.spell = false -- no spell underlines

		vim.opt_local.foldenable = false -- no fold markers
		vim.opt_local.signcolumn = "no" -- no signcolumn drift
		vim.opt_local.relativenumber = false
		vim.opt_local.number = false

		vim.opt_local.cursorlineopt = "line" -- safe even when disabled
	end,
})
