-- ============================================================================
-- COMPLETION
-- ============================================================================

-- Override .vimrc completeopt for Neovim's native LSP completion
-- completion.lua plugin will handle this for you, but if you want to use native completion, uncomment this line:
-- vim.opt.completeopt = { "menuone", "noselect", "popup" }

-- ============================================================================
-- SERVERS
-- ============================================================================

-- Auto-enable every server that has a config in lsp/
local lsp_dir = vim.fn.stdpath("config") .. "/lsp"
local servers = {}
for name, type in vim.fs.dir(lsp_dir) do
	if type == "file" and name:match("%.lua$") then
		table.insert(servers, (name:gsub("%.lua$", "")))
	end
end

if #servers > 0 then
	vim.lsp.enable(servers)
end

-- ============================================================================
-- DIAGNOSTICS
-- ============================================================================
vim.diagnostic.config({
	virtual_text = {
		spacing = 4,
		prefix = "*",
	},
	signs = {
		text = {
			[vim.diagnostic.severity.ERROR] = "E",
			[vim.diagnostic.severity.WARN] = "W",
			[vim.diagnostic.severity.INFO] = "I",
			[vim.diagnostic.severity.HINT] = "H",
		},
	},
	underline = true,
	update_in_insert = false,

	severity_sort = true,
	float = {
		border = "rounded",
		source = "if_many",
	},
})

vim.keymap.set("n", "<leader>cd", function()
	local enabled = vim.diagnostic.is_enabled()
	vim.diagnostic.enable(not enabled)
	vim.notify(
		"Diagnostics " .. (enabled and "disabled" or "enabled"),
		enabled and vim.log.levels.WARN or vim.log.levels.INFO
	)
end, { desc = "Toggle diagnostics" })

-- ============================================================================
-- GLOBAL LSP CONFIG (applies to ALL servers)
-- ============================================================================

vim.lsp.config("*", {
	capabilities = {
		textDocument = {
			completion = {
				completionItem = {
					snippetSupport = true,
				},
			},
		},
	},
})

vim.keymap.set("n", "<leader>cR", function()
	vim.cmd("lsp restart")
	vim.notify("LSP restarted", vim.log.levels.INFO)
end, { desc = "Restart LSP" })

-- ============================================================================
-- LSP ATTACH
-- ============================================================================

vim.api.nvim_create_autocmd("LspAttach", {
	group = vim.api.nvim_create_augroup("UserLspConfig", { clear = true }),
	callback = function(event)
		local client = vim.lsp.get_client_by_id(event.data.client_id)
		if not client then
			return
		end

		local map = function(mode, keys, func, desc)
			vim.keymap.set(mode, keys, func, { buffer = event.buf, desc = "LSP: " .. desc })
		end

		-- Navigation (NOT built-in — gd/gD are Vim motions natively)
		map("n", "gd", vim.lsp.buf.definition, "Go to Definition")
		map("n", "gD", vim.lsp.buf.declaration, "Go to Declaration")

		-- HANDLED BY formatting.lua plugins
		-- Actions (NOT built-in)
		-- map("n", "<leader>cf", function()
		-- 	vim.lsp.buf.format({ async = true })
		-- end, "Format Buffer")

		-- Built-in defaults (DO NOT remap):
		-- K       -> hover
		-- grn     -> rename
		-- gra     -> code action
		-- grr     -> references
		-- gri     -> implementation
		-- grt     -> type definition
		-- grx     -> codelens run
		-- <C-s>   -> signature help (insert mode)
		-- ]d / [d -> diagnostic jump

		-- HANDLED BY completion.lua and copilot.lua plugins
		-- Native completion;
		-- if client:supports_method("textDocument/completion") then
		-- 	vim.lsp.completion.enable(true, client.id, event.buf, {
		-- 		autotrigger = true,
		-- 	})
		-- end

		-- Inlay hints toggle
		if client:supports_method("textDocument/inlayHint") then
			vim.lsp.inlay_hint.enable(true, { bufnr = event.buf })
			map("n", "<leader>ch", function()
				vim.lsp.inlay_hint.enable(
					not vim.lsp.inlay_hint.is_enabled({ bufnr = event.buf }),
					{ bufnr = event.buf }
				)
			end, "Toggle Inlay Hints")
		end

		-- Document highlight (references under cursor) is handled by snacks.words
		-- (see lua/plugins/snacks.lua), which also adds ]r / [r navigation.
		-- A second CursorHold-based vim.lsp.buf.document_highlight here would be
		-- duplicate work, so it is intentionally omitted.

		-- Codelens
		if client:supports_method("textDocument/codeLens") then
			vim.lsp.codelens.enable(true, { bufnr = event.buf })
		end
	end,
})

-- ============================================================================
-- POPUP / FLOAT DISMISSAL
-- ============================================================================
-- <Esc> dismisses transient UI -- LSP hover/signature/diagnostic floats and
-- snacks notifications -- then clears the search highlight. Under Neovim this
-- supersedes `nnoremap <Esc> :nohlsearch` in ~/.vimrc (that line still serves
-- plain Vim). Telescope and terminals set their own buffer-local <Esc>, so
-- this never fires inside them.
local function close_transient_float(win)
	local cfg = vim.api.nvim_win_get_config(win)
	if cfg.relative == "" then
		return -- not a floating window
	end
	local bt = vim.bo[vim.api.nvim_win_get_buf(win)].buftype
	if bt == "terminal" or bt == "prompt" then
		return -- leave terminal and prompt floats (:terminal, telescope) alone
	end
	pcall(vim.api.nvim_win_close, win, false)
end

vim.keymap.set("n", "<Esc>", function()
	local cur = vim.api.nvim_get_current_win()
	-- close a tooltip we are focused in (e.g. entered a K-hover), plus every
	-- unfocused float (the common case: hover / diagnostic / signature popups).
	close_transient_float(cur)
	for _, win in ipairs(vim.api.nvim_list_wins()) do
		if win ~= cur then
			close_transient_float(win)
		end
	end
	pcall(function()
		Snacks.notifier.hide()
	end)
	vim.cmd("nohlsearch")
end, { desc = "Dismiss popups + clear search highlight" })
