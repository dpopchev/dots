return {
	{
		"nvim-tree/nvim-tree.lua",
		lazy = false, -- its directory hijack must be active when nvim opens a directory
		dependencies = {
			"nvim-tree/nvim-web-devicons", -- Requires a Nerd Font installed on your system!
		},
		keys = {
			-- explorer.lua: add mapping that replaces .vimrc's <leader>ev
			{ "<leader>ee", "<cmd>NvimTreeToggle<CR>", desc = "Toggle Explorer" },
			{ "<leader>ef", "<cmd>NvimTreeFindFile<CR>", desc = "Find Current File" },
		},
		config = function()
			-- Disable netrw at the very start of your init.lua ideally, but this is a safe backup
			vim.g.loaded_netrw = 1
			vim.g.loaded_netrwPlugin = 1
			require("nvim-tree").setup({
				view = {
					width = 30,
					side = "right", -- Just like VS Code
				},
				renderer = {
					group_empty = true, -- Groups empty folders together
				},
				filters = {
					dotfiles = false, -- Set to true if you want to hide .env or .git files
				},
			})
		end,
	},
}
