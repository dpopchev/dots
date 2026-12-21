return {
	{
		"nvim-telescope/telescope.nvim",
		version = "*",
		dependencies = {
			"nvim-lua/plenary.nvim",
			{ "nvim-telescope/telescope-fzf-native.nvim", build = "make" },
			"debugloop/telescope-undo.nvim",
		},
		-- :Telescope typed by hand loads it too, not only a picker key
		cmd = "Telescope",
		keys = {
			-- Every picker, the 40 or so with no key of their own included
			{ "<leader>fa", "<cmd>Telescope builtin<cr>", desc = "All pickers" },
			-- Emulating VS Code's Ctrl+P (Find Files)
			{ "<leader>ff", "<cmd>Telescope find_files<cr>", desc = "Find Files" },

			-- Vim's grep keys (~/.vimrc) taken over in nvim: <leader>/ opens live grep,
			-- <leader>* puts the word under the cursor or the selection in its prompt,
			-- matched as written, as the quickfix grep of the vimrc does.
			{ "<leader>/", "<cmd>Telescope live_grep<cr>", desc = "Live grep" },
			{
				"<leader>*",
				function()
					require("telescope.builtin").live_grep({
						default_text = vim.fn.expand("<cword>"),
						additional_args = { "--fixed-strings" },
					})
				end,
				mode = "n",
				desc = "Live grep the word under the cursor",
			},
			{
				"<leader>*",
				function()
					local text = vim.fn.getregion(vim.fn.getpos("v"), vim.fn.getpos("."), { type = vim.fn.mode() })[1]
						or ""
					vim.cmd("normal! \27")
					require("telescope.builtin").live_grep({
						default_text = text,
						additional_args = { "--fixed-strings" },
					})
				end,
				mode = "x",
				desc = "Live grep the selection",
			},

			-- Emulating VS Code's recent files
			{ "<leader>fr", "<cmd>Telescope oldfiles<cr>", desc = "Recent Files" },

			-- The Neovim "Command Palette"
			{ "<leader>fc", "<cmd>Telescope commands<cr>", desc = "Command Palette" },

			-- Quickfix flow (:help quickfix-flow): fuzzy-find in the list, past lists
			{ "<leader>fq", "<cmd>Telescope quickfix<cr>", desc = "Search Quickfix" },
			{ "<leader>fQ", "<cmd>Telescope quickfixhistory<cr>", desc = "Quickfix history" },
			{ "<leader>fh", "<cmd>Telescope help_tags<cr>", desc = "Help tags" },
			{ "<leader>fu", "<cmd>Telescope undo<cr>", desc = "Search Undo History" },
			{ "<leader>fb", "<cmd>Telescope buffers<cr>", desc = "Buffers" },
			-- Only files git considers changed (staged, unstaged, untracked)
			{ "<leader>fg", "<cmd>Telescope git_status<cr>", desc = "Changed Files (git status)" },
			-- Files tracked by the bare dotfiles repository
			{
				"<leader>f.",
				function()
					local git = vim.deepcopy(require("config.dot").git)
					table.insert(git, "ls-files")
					require("telescope.builtin").find_files({
						prompt_title = "Dotfiles",
						cwd = vim.env.HOME,
						find_command = git,
					})
				end,
				desc = "Dotfiles (tracked by dot)",
			},
			-- A closed picker comes back with its prompt, results and selection.
			{ "<leader>fl", "<cmd>Telescope resume<cr>", desc = "Last picker (resume)" },
			{ "<leader>fL", "<cmd>Telescope pickers<cr>", desc = "Last 10 pickers" },
			{ "<leader>fd", "<cmd>Telescope diagnostics<cr>", desc = "Diagnostics" },
			{ "<leader>fs", "<cmd>Telescope lsp_document_symbols<cr>", desc = "Document Symbols" },
			{ "<leader>fS", "<cmd>Telescope lsp_workspace_symbols<cr>", desc = "Workspace Symbols" },
		},
		config = function()
			local telescope = require("telescope")
			local actions = require("telescope.actions")
			local action_state = require("telescope.actions.state")
			local from_entry = require("telescope.from_entry")
			local make_entry = require("telescope.make_entry")

			-- <CR> with entries marked by <Tab>: send them to quickfix and open the first,
			-- so ]q walks the rest. With none marked, or marks that are no file location
			-- (commands, help tags), it opens the entry under the cursor as usual.
			local function open_marked(prompt_bufnr)
				local marked = action_state.get_current_picker(prompt_bufnr):get_multi_selection()
				local located = #marked > 0
				for _, entry in ipairs(marked) do
					located = located and from_entry.path(entry, false, false) ~= nil
				end
				if not located then
					return actions.select_default(prompt_bufnr)
				end
				actions.send_selected_to_qflist(prompt_bufnr)
				vim.cmd("cfirst")
			end

			-- Rank the basename before the directory. gen_from_file sets the fzf
			-- `ordinal` to the raw path, so a query scores the whole path and short
			-- test_*.py names beat deep src/... paths on the length tiebreak. Leading
			-- the ordinal with the basename makes filename matches win; " " + path
			-- keeps directory text still searchable.
			local function filename_first_maker(opts)
				local gen = make_entry.gen_from_file(opts or {})
				return function(line)
					local entry = gen(line)
					if entry then
						entry.ordinal = vim.fn.fnamemodify(entry.value, ":t") .. " " .. entry.value
					end
					return entry
				end
			end

			telescope.setup({
				defaults = {
					layout_strategy = "horizontal",
					layout_config = { prompt_position = "top" },
					sorting_strategy = "ascending",
					-- Show basename first, dim the directory after it (display only).
					path_display = { "filename_first" },
					winblend = -1,
					-- <leader>fL lists this many closed pickers
					cache_picker = { num_pickers = 10 },
					-- Grep reaches dotfiles (.github/, .config/), never the inside of .git/
					vimgrep_arguments = {
						"rg",
						"--color=never",
						"--no-heading",
						"--with-filename",
						"--line-number",
						"--column",
						"--smart-case",
						"--hidden",
						"--glob=!**/.git/*",
					},
					mappings = {
						i = {
							-- smart send: selected if any, otherwise all
							["<C-q>"] = actions.smart_send_to_qflist + actions.open_qflist,
							["<CR>"] = open_marked,
							-- one <Esc> closes; kj (~/.vimrc) still leaves for normal mode
							["<Esc>"] = actions.close,
						},
						n = {
							["<C-q>"] = actions.smart_send_to_qflist + actions.open_qflist,
							["<CR>"] = open_marked,
						},
					},
				},
				extensions = {
					undo = {
						side_by_side = true,
						layout_strategy = "vertical",
						layout_config = {
							preview_height = 0.8,
						},
					},
				},
				pickers = {
					find_files = {
						entry_maker = filename_first_maker(),
						-- dotfiles too, never the inside of .git/
						find_command = { "rg", "--files", "--color=never", "--hidden", "--glob=!**/.git/*" },
					},
					git_files = { entry_maker = filename_first_maker() },
					oldfiles = { entry_maker = filename_first_maker() },
				},
			})
			telescope.load_extension("fzf")
			telescope.load_extension("undo")
		end,
	},
}
