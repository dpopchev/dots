-- lua/plugins/tmux.lua
-- One key family across nvim splits and tmux panes: M-hjkl moves between
-- nvim windows and, at an edge, asks tmux for the next pane. The tmux side
-- forwards M-hjkl into a pane running nvim (~/.tmux.conf, FOCUS PANE).
return {
	{
		"christoomey/vim-tmux-navigator",
		init = function()
			vim.g.tmux_navigator_no_mappings = 1 -- the plugin's C-hjkl defaults stay off
		end,
		cmd = { "TmuxNavigateLeft", "TmuxNavigateDown", "TmuxNavigateUp", "TmuxNavigateRight" },
		keys = {
			{ "<M-h>", "<cmd>TmuxNavigateLeft<cr>", mode = { "n", "i", "t" }, desc = "Window / pane left" },
			{ "<M-j>", "<cmd>TmuxNavigateDown<cr>", mode = { "n", "i", "t" }, desc = "Window / pane down" },
			{ "<M-k>", "<cmd>TmuxNavigateUp<cr>", mode = { "n", "i", "t" }, desc = "Window / pane up" },
			{ "<M-l>", "<cmd>TmuxNavigateRight<cr>", mode = { "n", "i", "t" }, desc = "Window / pane right" },
		},
	},
}
