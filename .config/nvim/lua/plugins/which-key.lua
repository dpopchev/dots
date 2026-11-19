-- A read-only vertical scratch split holding what cmd prints (the tmux and sway key sheets).
local function scratch_sheet(cmd)
	local lines = vim.fn.systemlist(cmd)
	vim.cmd("vnew")
	vim.bo.buftype = "nofile"
	vim.bo.bufhidden = "wipe"
	vim.bo.swapfile = false
	vim.api.nvim_buf_set_lines(0, 0, -1, false, lines)
	vim.bo.modifiable = false
end

-- The sway sheet key exists only where sway is installed.
local has_sway = vim.uv.fs_stat("/usr/bin/sway") ~= nil

return {
	{
		"folke/which-key.nvim",
		event = "VeryLazy",

		opts = {
			preset = "classic", -- 'classic', 'modern', or 'helix'
			delay = 200,
			win = {
				height = { max = 0.4 },
			},
			spec = {
				-- Groups (prefixes with sub-mappings)
				{ "<leader>c", group = "code" },
				{ "<leader>d", group = "diff" },
				{ "<leader>e", group = "explore" },
				{ "<leader>f", group = "find" },
				{ "<leader>g", group = "Git" },
				{ "<leader>gc", group = "Conflict" },
				{ "<leader>h", group = "help" },
				{ "<leader>n", group = "Notifications" },
				{ "<leader>s", group = "swap" },
				{ "<leader>t", group = "Test" },
				{ "<leader>x", group = "diagnostics" },
				{ "gb", group = "buffer" },
				{ "gm", group = "quickfix" },
				{ "gr", group = "lsp (built-in)" },
				{ "]", group = "next" },
				{ "[", group = "prev" },

				-- Leader leaves defined in ~/.vimrc (Vimscript maps carry no desc)
				{ "<leader>w", proxy = "<c-w>", group = "windows" },
				-- Preset lacks <c-w>p; label it so <leader>wp (bounce to last window) shows.
				{ "<c-w>p", desc = "Go to previous (last-used) window" },
				{ "Zc", desc = "Close: window / buffer / quit (smart)" },
				{ "ZC", desc = "Close: force (smart)" },
				{ "ZA", desc = "Quit nvim (all windows, prompts on unsaved)" },
				{ "ZW", desc = "Write file (save, no quit)" },
				{ "ZZ", desc = "Write if changed + close window/quit (native)" },
				{ "ZQ", desc = "Quit window, discard changes (native)" },
				{ "ZG", desc = "Goal: flatten pasted /goal to one line, write + quit" },
				{ "<leader>z", desc = "Toggle fold" },
				{ "<leader>j", desc = "Blank line below" },
				{ "<leader>k", desc = "Blank line above" },
				{ "<leader>/", desc = "Grep (ripgrep) -> quickfix" },
				{ "<leader>dc", desc = "Diff buffer vs clipboard", mode = { "n", "x" } },

				-- `g`-prefixed leaves from ~/.vimrc
				{ "gj", desc = "Delete blank lines below" },
				{ "gk", desc = "Delete blank lines above" },
				{ "g/", desc = "Search + replace word under cursor", mode = { "n", "x" } },

				-- Buffer management (gb...) from ~/.vimrc
				{ "gbd", desc = "Delete buffer (keep window)" },
				{ "gbl", desc = "List buffers" },
				{ "gbb", desc = "List + jump to buffer" },
				{ "gbf", desc = "Open all buffers as tabs" },
				{ "gbn", desc = "New empty vertical split" },
				{ "gbo", desc = "Close other buffers (keep unsaved)" },
				{ "gbO", desc = "Close other buffers (discard unsaved)" },
				{ "gbD", desc = "Close all -> fresh buffer (keep unsaved)" },
				{ "gbX", desc = "Close all -> fresh buffer (discard unsaved)" },

				-- Quickfix manipulation (gm...) from ~/.vimrc
				{ "gmo", desc = "Toggle quickfix window" },
				{ "gmn", desc = "Next entry (wraps)" },
				{ "gmp", desc = "Prev entry (wraps)" },
				{ "gm[", desc = "Older quickfix list" },
				{ "gm]", desc = "Newer quickfix list" },
				{ "gms", desc = "Substitute in all quickfix files (cfdo)", mode = { "n", "x" } },
				{ "gmr", desc = "Remove entry under cursor" },
				{ "gmd", desc = "Mark entry [DONE]" },
				{ "gmD", desc = "Unmark entry [DONE]" },
				{ "gmR", desc = "Clear all [DONE] entries" },

				-- Toggles from ~/.vimrc
				{ "++", desc = "Toggle 'paste'" },
				{ "--", desc = "Toggle 'readonly'" },

				-- Label-only hints: these single-key maps execute on press and never
				-- open a which-key popup, but they show in :WhichKey and
				-- :checkhealth which-key listings.
				{ "H", desc = "Previous buffer" },
				{ "L", desc = "Next buffer" },
				{ "J", desc = "Move selection down", mode = "x" },
				{ "K", desc = "Move selection up", mode = "x" },
				{ "p", desc = "Paste over without yanking", mode = "x" },
				{ "<", desc = "Indent left (keep selection)", mode = "x" },
				{ ">", desc = "Indent right (keep selection)", mode = "x" },
				{ "s", desc = "Insert N chars before cursor" },
				{ "S", desc = "Append N chars after cursor" },
			},

			icons = {
				mappings = false, -- no Nerd Font icons in mappings
			},
		},

		keys = {
			{
				"<leader>?",
				function()
					require("which-key").show({ global = false })
				end,
				desc = "Buffer-local keymaps",
			},

			-- Personal help, the nvim twin of the tmux M-? sheet (:help flows)
			{
				"<leader>hh",
				function()
					vim.cmd("help flows")
					require("config.tools").warn() -- like the tmux saves popup's [WARN] lines
				end,
				desc = "Flows + missing tools",
			},
			{ "<leader>hq", "<cmd>help quickfix-flow<cr>", desc = "Quickfix flow" },
			{
				"<leader>ht",
				function()
					-- the sheet M-? shows, generated by keyhelp from ~/.tmux.conf
					local home = vim.env.HOME
					scratch_sheet({ home .. "/.dpopchev/bin/keyhelp", home .. "/.tmux.conf" })
				end,
				desc = "tmux keys (M-?)",
			},
			-- Last on purpose: where sway is not installed the entry is nil and the list ends before it.
			has_sway and {
				"<leader>hs",
				function()
					-- the sheet Win+? shows, without its less
					scratch_sheet({ vim.env.HOME .. "/.config/sway/scripts/help.sh", "--print" })
				end,
				desc = "sway keys (Win+?)",
			} or nil,
		},
	},
}
