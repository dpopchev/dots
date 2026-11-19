-- lua/plugins/completion.lua
return {
	{
		"saghen/blink.cmp",
		version = "1.*",
		dependencies = { "rafamadriz/friendly-snippets" },

		---@module 'blink.cmp'
		---@type blink.cmp.Config
		opts = {
			-- 'default' preset gives you exactly:
			--   C-n / C-p  -> select next/prev
			--   C-y        -> accept
			--   C-e        -> cancel
			--   C-space    -> toggle menu / docs
			--   C-k        -> signature help
			keymap = {
				preset = "default",
				-- Smart <C-e>: accept the whole Copilot suggestion if one is
				-- visible; otherwise fall back to the default 'cancel menu'.
				["<C-e>"] = {
					function()
						local ok, suggestion = pcall(require, "copilot.suggestion")
						if ok and suggestion.is_visible() then
							suggestion.accept()
							return true
						end
					end,
					"hide",
					"fallback",
				},
			},

			appearance = {
				nerd_font_variant = "mono",
			},
			completion = {
				-- Show docs automatically after short delay
				documentation = { auto_show = true, auto_show_delay_ms = 250 },
				-- Ghost text disabled: copilot.lua already draws inline suggestions;
				-- two inline virtual-text sources would compete and flicker.
				ghost_text = { enabled = false },
				-- Don't auto-select first item
				list = { selection = { preselect = false, auto_insert = true } },
			},

			signature = { enabled = true },

			sources = {
				default = { "lsp", "path", "snippets", "buffer" },
			},

			fuzzy = { implementation = "prefer_rust_with_warning" },

			cmdline = {
				keymap = { preset = "cmdline" },
			},
		},
	},
}
