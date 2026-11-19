return {
	cmd = { "lua-language-server" },
	filetypes = { "lua" },
	root_markers = { ".luarc.json", ".luarc.jsonc", ".stylua.toml", ".git" },
	settings = {
		Lua = {
			codeLens = {
				enable = true,
			},
			runtime = { version = "LuaJIT" },
			diagnostics = {
				globals = { "vim" },
				neededFileStatus = {
					["undefined-global"] = "Any",
					["newfield-call"] = "Any",
					["newline-call"] = "Any",
				},
			},

			workspace = {
				library = vim.api.nvim_get_runtime_file("", true),
				checkThirdParty = false,
			},
			telemetry = { enable = false },
		},
	},
}
