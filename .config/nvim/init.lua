vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

vim.g.loaded_perl_provider = 0
vim.g.loaded_ruby_provider = 0

vim.cmd("source ~/.vimrc")

-- Highlight when yanking (copying) text
--  Try it with `yap` in normal mode
--  See `:help vim.hl.hl_op()` (0.13+); falls back to vim.hl.on_yank on 0.11-0.12
vim.api.nvim_create_autocmd("TextYankPost", {

	desc = "Highlight when yanking (copying) text",
	group = vim.api.nvim_create_augroup("kickstart-highlight-yank", { clear = true }),

	callback = function()
		(vim.hl.hl_op or vim.hl.on_yank)()
	end,
})

-- Visible conflict markers (matches git-conflict.nvim's old look)
vim.api.nvim_create_autocmd("ColorScheme", {

	group = vim.api.nvim_create_augroup("ConflictHighlights", { clear = true }),
	callback = function()
		vim.api.nvim_set_hl(0, "DiffAdd", { bg = "#1e3a2a", default = false }) -- ours bg
		vim.api.nvim_set_hl(0, "DiffDelete", { bg = "#3a1e1e", default = false }) -- theirs bg
	end,
})
-- Trigger once for the active colorscheme
vim.cmd("doautocmd ColorScheme")

-- Match conflict markers as syntax (works in any filetype)
vim.api.nvim_create_autocmd({ "BufRead", "BufNewFile" }, {

	group = vim.api.nvim_create_augroup("ConflictSyntax", { clear = true }),
	callback = function()
		if vim.w.conflict_matches then
			return
		end
		vim.w.conflict_matches = true
		vim.fn.matchadd("ErrorMsg", [[^<<<<<<<.*]])
		vim.fn.matchadd("ErrorMsg", [[^=======$]])
		vim.fn.matchadd("ErrorMsg", [[^>>>>>>>.*]])
		vim.fn.matchadd("Comment", [[^|||||||.*]])
	end,
})

require("config.python")
require("config.lsp")
require("config.lazy")
require("config.git")
require("config.checkhealth")
require("config.review")
require("config.templates")
require("config.session")
require("config.goal")
require("config.table_extract")

-- One addressable nvim per tmux session: the fish function `e` opens files in
-- it from any shell pane. The first nvim of a session takes the socket; a
-- second one keeps only its default server. The name is <tmux server pid>-
-- <session id without its $>, so a rename keeps it (config/fish/functions/e.fish
-- computes the same); NVIM_SESSION overrides it.
if vim.env.TMUX then
	local session = vim.env.NVIM_SESSION
	if not session or session == "" then
		local cmd = { "tmux", "display-message", "-p" }
		if vim.env.TMUX_PANE then
			vim.list_extend(cmd, { "-t", vim.env.TMUX_PANE })
		end
		table.insert(cmd, "#{pid}-#{session_id}")
		local name = vim.trim(vim.fn.system(cmd))
		session = vim.v.shell_error == 0 and name:gsub("%$", "") or ""
	end
	if session ~= "" then
		pcall(vim.fn.serverstart, ("/tmp/nvim-%s-%s.sock"):format(vim.env.USER, session))
	end
end

-- which-key labels for the buffer-local diff-mode mappings created in ~/.vimrc.
-- Vimscript :nnoremap carries no description, so attach readable labels here
-- whenever a window enters diff mode (<leader>dp/do/du/dr are buffer-local).
local function label_diff_keys()
	if not vim.wo.diff then
		return
	end
	local ok, wk = pcall(require, "which-key")
	if not ok then
		return
	end
	wk.add({
		{ "<leader>dp", desc = "Diff: put hunk -> other window", mode = { "n", "x" }, buffer = 0 },
		{ "<leader>do", desc = "Diff: get hunk <- other window", mode = { "n", "x" }, buffer = 0 },
		{ "<leader>du", desc = "Diff: undo change in other window", buffer = 0 },
		{ "<leader>dr", desc = "Diff: refresh (diffupdate)", buffer = 0 },
		{ "<leader>dq", desc = "Diff: off + only window" },
	})
end

local diff_wk_group = vim.api.nvim_create_augroup("DiffWhichKey", { clear = true })
vim.api.nvim_create_autocmd("OptionSet", {
	group = diff_wk_group,
	pattern = "diff",
	callback = label_diff_keys,
})
vim.api.nvim_create_autocmd("VimEnter", {
	group = diff_wk_group,
	callback = function()
		if vim.wo.diff then
			label_diff_keys()
		end
	end,
})
