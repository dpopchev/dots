return {
	-- CSV / TSV as an aligned table, one color per column; :CsvViewToggle switches it off.
	{
		"hat0uma/csvview.nvim",
		ft = { "csv", "tsv" },
		cmd = { "CsvViewEnable", "CsvViewDisable", "CsvViewToggle" },
		opts = {
			view = { display_mode = "border" }, -- delimiters drawn as a vertical bar
		},

		config = function(_, opts)
			local csvview = require("csvview")
			csvview.setup(opts)

			-- Turn the view on by itself. lazy.nvim fires FileType again once the
			-- plugin is loaded, so the buffer that loaded it is covered here too;
			-- enabling it a second time before the first attach would race.
			vim.api.nvim_create_autocmd("FileType", {
				pattern = { "csv", "tsv" },
				callback = function(args)
					if not csvview.is_enabled(args.buf) then
						csvview.enable(args.buf)
					end
				end,
			})
		end,
	},
}
