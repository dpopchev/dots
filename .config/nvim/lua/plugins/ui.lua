return {
	{
		"ojroques/nvim-hardline",
		dependencies = { "sainnhe/sonokai" },
		config = function()
			-- Statusline and bufferline follow vim.g.sonokai_style (lua/plugins/colorscheme.lua).
			local p = vim.fn["sonokai#get_palette"](vim.g.sonokai_style or "shusia", vim.empty_dict())
			local function color(key)
				return { gui = p[key][1], cterm = p[key][2], cterm16 = "NONE" }
			end
			require("hardline").setup({
				bufferline = true, -- Show open tabs at the top!
				theme = "custom",
				custom_theme = {
					text = color("bg0"),
					normal = color("green"),
					insert = color("blue"),
					replace = color("orange"),
					visual = color("purple"),
					command = color("yellow"),
					warning = color("orange"),
					alt_text = color("fg"),
					inactive_comment = color("grey"),
					inactive_cursor = color("bg1"),
					inactive_menu = color("bg3"),
				},
			})
		end,
	},
}
