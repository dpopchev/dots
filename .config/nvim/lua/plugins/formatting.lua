return {
	{
		"stevearc/conform.nvim",
		event = { "BufWritePre" },
		cmd = { "ConformInfo" },
		keys = {
			{
				"<leader>cf",
				function()
					-- Lint fixes run here, not on save, so :w never deletes a just-typed import.
					if vim.bo.filetype == "python" then
						require("conform").format({
							async = true,
							formatters = { "ruff_fix", "ruff_organize_imports", "ruff_format" },
							timeout_ms = 2000,
						})
					else
						require("conform").format({ async = true })
					end
				end,
				mode = { "n", "x" },
				desc = "Fix + format Buffer/Selection",
			},
			{
				"<leader>ct",
				function()
					if vim.g.disable_autoformat then
						vim.g.disable_autoformat = false
						vim.notify("Format-on-save enabled", vim.log.levels.INFO)
					else
						vim.g.disable_autoformat = true
						vim.notify("Format-on-save disabled", vim.log.levels.WARN)
					end
				end,
				desc = "Toggle Format-on-Save",
			},
		},
		opts = {
			notify_on_error = true,
			default_format_opts = {
				lsp_format = "fallback",
			},
			-- Map languages to their formatters here
			formatters_by_ft = {
				lua = { "stylua" },
				-- javascript = { "prettier" },
				python = { "ruff_organize_imports", "ruff_format" },
				json = { "prettier" },
				yaml = { "prettier" },
				markdown = { "prettier" },
				toml = { "taplo" },
				fish = { "fish_indent" },
				sh = { "shfmt" },
				["_"] = { "trim_whitespace", "trim_newlines" }, -- fallback for unknown types
			},
			format_on_save = function(bufnr)
				if vim.g.disable_autoformat or vim.b[bufnr].disable_autoformat then
					return
				end
				return {
					timeout_ms = 1000,
				}
			end,
		},
	},
}
