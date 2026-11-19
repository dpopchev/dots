-- lua/plugins/git.lua
-- Gitsigns: signs, hunks, blame, conflict detection + resolution
return {
	{
		"lewis6991/gitsigns.nvim",
		event = { "BufReadPre", "BufNewFile" },
		opts = {
			worktrees = {

				{
					toplevel = vim.env.HOME,
					gitdir = vim.env.HOME .. "/.dotfiles.cfg",
				},
			},

			-- Signs for added/changed/deleted lines
			signs = {
				add = { text = "│" },
				change = { text = "│" },
				delete = { text = "_" },
				topdelete = { text = "‾" },
				changedelete = { text = "~" },
				untracked = { text = "┆" },
			},

			-- Conflict marker highlighting (the headline feature)

			signs_staged_enable = true,
			attach_to_untracked = false,
			current_line_blame = false, -- toggle with <leader>gb if you want it
			update_debounce = 200,

			-- Word-level diff inside hunks (nice for code review)
			word_diff = false,

			-- Per-buffer keymaps registered when gitsigns attaches
			on_attach = function(bufnr)
				local gs = require("gitsigns")

				local map = function(mode, lhs, rhs, desc)
					vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, desc = desc })
				end

				-- HUNK NAVIGATION: in a diff window the native change jump, else the
				-- next hunk (conflict markers count as hunks). A plain callback: a
				-- returned "]c" is discarded without expr = true, so it is run instead.
				map("n", "]h", function()
					if vim.wo.diff then
						vim.cmd.normal({ "]c", bang = true })
					else
						gs.nav_hunk("next")
					end
				end, "Next hunk / change")

				map("n", "[h", function()
					if vim.wo.diff then
						vim.cmd.normal({ "[c", bang = true })
					else
						gs.nav_hunk("prev")
					end
				end, "Prev hunk / change")

				-- HUNK ACTIONS (normal & visual) --
				map({ "n", "x" }, "<leader>gs", ":Gitsigns stage_hunk<CR>", "Stage hunk")
				map({ "n", "x" }, "<leader>gr", ":Gitsigns reset_hunk<CR>", "Reset hunk")
				map("n", "<leader>gS", gs.stage_buffer, "Stage buffer")
				map("n", "<leader>gR", gs.reset_buffer, "Reset buffer")
				map("n", "<leader>gp", gs.preview_hunk, "Preview hunk")
				-- Every hunk of every modified file in the repository as a quickfix
				-- checklist (:help quickfix-flow); "all" scans the working tree.
				map("n", "<leader>gq", function()
					gs.setqflist("all")
				end, "Hunks of every modified file -> quickfix")

				map("n", "<leader>gb", function()
					gs.blame_line({ full = true })
				end, "Blame line")
				map("n", "<leader>gB", gs.toggle_current_line_blame, "Toggle line blame")
				map("n", "<leader>gd", gs.diffthis, "Diff vs index")
				map("n", "<leader>gD", function()
					gs.diffthis("HEAD")
				end, "Diff vs last commit")

				-- CONFLICT RESOLUTION (the new layer)   --
				-- Jump to next / prev conflict marker explicitly
				map("n", "]x", function()
					require("config.git").next_conflict()
				end, "Next conflict")
				map("n", "[x", function()
					require("config.git").prev_conflict()
				end, "Prev conflict")

				-- Resolve: take OURS (HEAD, current branch)
				map("n", "<leader>gco", function()
					require("config.git").take("ours")
				end, "Conflict: take ours")

				-- Resolve: take THEIRS (incoming branch)
				map("n", "<leader>gct", function()
					require("config.git").take("theirs")
				end, "Conflict: take theirs")
				-- Resolve: keep BOTH sides

				map("n", "<leader>gcb", function()
					require("config.git").take("both")
				end, "Conflict: take both")
				-- Resolve: discard both, leave empty
				map("n", "<leader>gcn", function()
					require("config.git").take("none")
				end, "Conflict: take none")

				-- TEXT OBJECT: in/around hunk
				map({ "o", "x" }, "ih", ":<C-U>Gitsigns select_hunk<CR>", "Inner hunk")
			end,
		},
	},
}
