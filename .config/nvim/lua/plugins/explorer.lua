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
		},
		opts = {
			default_file_explorer = true,
			view_options = { show_hidden = true },
		},
	},
}
