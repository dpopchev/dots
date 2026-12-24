-- A picker rooted at the directory the oil buffer shows, not at the working
-- directory. The float is closed first, so the picked file lands in the window
-- under it.
local function from_here(picker, title)
	return function()
		local oil = require("oil")
		local dir = oil.get_current_dir()
		if vim.api.nvim_win_get_config(0).relative ~= "" then
			oil.close()
		end
		require("telescope.builtin")[picker]({
			cwd = dir,
			prompt_title = dir and ("%s in %s"):format(title, vim.fn.fnamemodify(dir, ":~:.")) or title,
		})
	end
end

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
			-- In a directory the find and grep keys search below it, recursively.
			keymaps = {
				["<leader>ff"] = { callback = from_here("find_files", "Find Files"), desc = "Find files below this directory" },
				["<leader>/"] = { callback = from_here("live_grep", "Live Grep"), desc = "Live grep below this directory" },
			},
		},
	},
}
