-- lua/plugins/copilot.lua
return {
	{
		"zbirenbaum/copilot.lua",
		cmd = "Copilot",
		event = "InsertEnter",

		opts = {
			suggestion = {
				enabled = true,
				auto_trigger = true,
				-- Hide copilot when blink menu is visible
				hide_during_completion = true,

				keymap = {
					-- Fish-style bindings
					-- Whole-suggestion accept is handled by a "smart <C-e>" in
					-- blink.cmp (see completion.lua): accept Copilot if a suggestion
					-- is visible, else cancel the blink menu. Disabled here so the two
					-- keymap systems don't both grab a key.
					accept = false,
					accept_word = "<M-f>", -- accept next word (fish: forward-word)
					accept_line = "<M-e>", -- accept next line
					next = "<M-n>", -- cycle to next suggestion
					prev = "<M-p>", -- cycle to previous
					dismiss = "<C-]>", -- dismiss suggestion
				},
			},

			-- Disable copilot's panel (we use blink for menu completion)
			panel = { enabled = false },

			-- Disable copilot's own completion source (blink handles popup)
			-- copilot_model = "gpt-41-copilot",

			-- Never attach to secret files; otherwise the plugin's default rule.
			should_attach = function(bufnr, bufname)
				if require("config.secrets").is_secret(bufname) then
					return false
				end
				return require("copilot.config.should_attach").default(bufnr, bufname)
			end,

			filetypes = {
				yaml = true,
				markdown = true,
				gitcommit = true,
				["*"] = true,
			},
		},
	},
}
