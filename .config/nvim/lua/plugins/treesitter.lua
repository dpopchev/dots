-- lua/plugins/treesitter.lua
return {
	-- Parser management + query files
	{
		"nvim-treesitter/nvim-treesitter",
		branch = "main", -- the 0.12-compatible rewrite (master is frozen)
		lazy = false, -- must not be lazy-loaded
		build = ":TSUpdate",

		config = function()
			require("nvim-treesitter").setup({
				install_dir = vim.fn.stdpath("data") .. "/site",
			})

			-- Install parsers you need (no-op if already present)
			local parsers = {
				"bash",
				"csv",
				"diff",
					"fish",
					"git_rebase",
					"gitcommit",
				"json",
				"lua",
				"luadoc",
				"markdown",
				"markdown_inline",
				"python",
				"query",
				"regex",
					"toml",
				"vim",
				"vimdoc",
				"yaml",
			}
			require("nvim-treesitter").install(parsers)

			-- Deduped set of languages we have already warned about, so a
			-- missing parser produces at most one message per session.
			local warned = {}
			vim.api.nvim_create_autocmd("FileType", {
				callback = function(args)
					local buf = args.buf

					--skip special buffers like NvimTree, Telescope, etc.
					local bt = vim.bo[buf].buftype
					if bt ~= "" then
						return
					end

					--skip empty filetypes
					local ft = vim.bo[buf].filetype
					if ft == "" then
						return
					end

					-- Start treesitter defensively: a missing parser or a broken
					-- query must never unwind into the FileType/BufReadPost autocmd
					-- chain, where Neovim reports it as an opaque "Autocommands for
					-- *" error (e.g. opening .csv without the csv parser). On
					-- failure we warn once per language with an actionable hint,
					-- but only for a language nvim-treesitter defines a parser for.
					local lang = vim.treesitter.language.get_lang(ft) or ft

					-- A language nvim-treesitter defines no parser for (tmux, say)
					-- keeps vim's own syntax: nothing to install, nothing to warn.
					if require("nvim-treesitter.parsers")[lang] == nil then
						return
					end

					local ok, err = pcall(vim.treesitter.start, buf, lang)
					if not ok and not warned[lang] then
						warned[lang] = true
						vim.notify(
							("treesitter: no working parser for %q -- syntax features off for this filetype.\n"):format(
								lang
							)
								.. ("Fix: add %q to the parsers list in lua/plugins/treesitter.lua, then run :TSUpdate.\n"):format(
									lang
								)
								.. tostring(err),
							vim.log.levels.WARN,
							{ title = "treesitter" }
						)
					end
				end,
			})

			-- Treesitter-based folding (replaces .vimrc foldmethod=indent)
			vim.opt.foldmethod = "expr"
			vim.opt.foldexpr = "v:lua.vim.treesitter.foldexpr()"
			vim.opt.foldlevelstart = 99 -- start with all folds open
		end,
	},
	-- Textobjects: select/move/swap functions, classes, etc.
	{
		"nvim-treesitter/nvim-treesitter-textobjects",
		event = "VeryLazy",
		dependencies = { "nvim-treesitter/nvim-treesitter" },

		config = function()
			-- Branch main: setup() takes only these options. Every key is an
			-- explicit vim.keymap.set; the master-branch keymaps tables are ignored.
			require("nvim-treesitter-textobjects").setup({
				select = { lookahead = true },
				move = { set_jumps = true }, -- motions add to the jumplist
			})
			local ts_select = require("nvim-treesitter-textobjects.select")
			local ts_move = require("nvim-treesitter-textobjects.move")
			local ts_swap = require("nvim-treesitter-textobjects.swap")

			-- Text objects: a/i + f function, c class, a argument, i conditional, l loop.
			local objects = {
				{ "af", "@function.outer", "outer function" },
				{ "if", "@function.inner", "inner function" },
				{ "ac", "@class.outer", "outer class" },
				{ "ic", "@class.inner", "inner class" },
				{ "aa", "@parameter.outer", "outer argument" },
				{ "ia", "@parameter.inner", "inner argument" },
				{ "ai", "@conditional.outer", "outer conditional" },
				{ "ii", "@conditional.inner", "inner conditional" },
				{ "al", "@loop.outer", "outer loop" },
				{ "il", "@loop.inner", "inner loop" },
			}
			for _, o in ipairs(objects) do
				vim.keymap.set({ "x", "o" }, o[1], function()
					ts_select.select_textobject(o[2], "textobjects")
				end, { desc = o[3] })
			end

			-- Motions: ]f [f function start, ]F [F function end, ]c [c class start,
			-- ]C [C class end, ]a [a argument. In a diff window ]c / [c keep the
			-- native change jump.
			local function motion(fn, query, native)
				return function()
					if native and vim.wo.diff then
						vim.cmd.normal({ native, bang = true })
						return
					end
					fn(query, "textobjects")
				end
			end
			local motions = {
				{ "]f", ts_move.goto_next_start, "@function.outer", "next function start" },
				{ "[f", ts_move.goto_previous_start, "@function.outer", "prev function start" },
				{ "]F", ts_move.goto_next_end, "@function.outer", "next function end" },
				{ "[F", ts_move.goto_previous_end, "@function.outer", "prev function end" },
				{ "]c", ts_move.goto_next_start, "@class.outer", "next class start / diff change", "]c" },
				{ "[c", ts_move.goto_previous_start, "@class.outer", "prev class start / diff change", "[c" },
				{ "]C", ts_move.goto_next_end, "@class.outer", "next class end" },
				{ "[C", ts_move.goto_previous_end, "@class.outer", "prev class end" },
				{ "]a", ts_move.goto_next_start, "@parameter.inner", "next argument" },
				{ "[a", ts_move.goto_previous_start, "@parameter.inner", "prev argument" },
			}
			for _, m in ipairs(motions) do
				vim.keymap.set({ "n", "x", "o" }, m[1], motion(m[2], m[3], m[5]), { desc = m[4] })
			end

			-- Swap the argument under the cursor with its neighbour.
			vim.keymap.set("n", "<leader>sa", function()
				ts_swap.swap_next("@parameter.inner")
			end, { desc = "swap argument right" })
			vim.keymap.set("n", "<leader>sA", function()
				ts_swap.swap_previous("@parameter.inner")
			end, { desc = "swap argument left" })
		end,
	},
}
