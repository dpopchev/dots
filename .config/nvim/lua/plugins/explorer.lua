return {
	{
		-- The directory as a buffer: edit names and lines, :w applies the change.
		"stevearc/oil.nvim",
		lazy = false, -- `nvim <dir>` must open in oil from the start
		dependencies = {
			"nvim-tree/nvim-web-devicons", -- Requires a Nerd Font installed on your system!
		},
		keys = {
			-- vim-vinegar's key: up to the directory of this file, the cursor on it
			{ "-", "<cmd>Oil<cr>", desc = "Directory of this file" },
			-- the same view over the code, a second press closes it
			{
				"<leader>-",
				function()
					require("oil").toggle_float()
				end,
				desc = "Directory of this file (float)",
			},
		},
		opts = {
			default_file_explorer = true,
			view_options = { show_hidden = true },
		},
	},
}
