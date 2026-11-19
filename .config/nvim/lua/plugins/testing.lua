return {
	{
		"nvim-neotest/neotest",
		dependencies = {
			"nvim-neotest/nvim-nio",
			"nvim-lua/plenary.nvim",
			"nvim-treesitter/nvim-treesitter",
			"nvim-neotest/neotest-python",
		},
		keys = {
			-- (Group label "<leader>t = Test" lives in which-key.lua's spec.)

			-- Run
			{
				"<leader>tn",
				function()
					require("neotest").run.run()
				end,
				desc = "Run nearest",
			},
			{
				"<leader>tf",
				function()
					require("neotest").run.run(vim.fn.expand("%"))
				end,
				desc = "Run file",
			},
			{
				"<leader>tl",
				function()
					require("neotest").run.run_last()
				end,
				desc = "Re-run last",
			},
			{
				"<leader>ts",
				function()
					require("neotest").run.stop()
				end,
				desc = "Stop",
			},

			-- View
			{
				"<leader>tS",
				function()
					require("neotest").summary.toggle()
				end,
				desc = "Toggle summary",
			},
			{
				"<leader>to",
				function()
					require("neotest").output.open({ enter = true })
				end,
				desc = "Output (popup)",
			},
			{
				"<leader>tp",
				function()
					require("neotest").output_panel.toggle()
				end,
				desc = "Output panel",
			},

			-- Navigate (unchanged — `]t` / `[t` don't collide)
			{
				"]t",
				function()
					require("neotest").jump.next({ status = "failed" })
				end,
				desc = "Next failed test",
			},
			{
				"[t",
				function()
					require("neotest").jump.prev({ status = "failed" })
				end,
				desc = "Prev failed test",
			},
		},

		config = function()
			require("neotest").setup({
				adapters = {
					require("neotest-python")({
						runner = "pytest",
						python = function()
							return vim.g.project_python or "python"
						end,
						args = { "-vv", "--tb=short" },
					}),
				},
				status = { virtual_text = true },
				output = { open_on_run = false },
				-- A failed run fills quickfix and opens it (called from a nio task, so scheduled).
				quickfix = {
					enabled = true,
					open = function()
						vim.schedule(function()
							vim.cmd("copen")
						end)
					end,
				},
			})
		end,
	},
}
