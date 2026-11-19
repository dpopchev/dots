return {
	cmd = { "vscode-json-language-server", "--stdio" },
	filetypes = { "json", "jsonc" },
	root_markers = { ".git" },
	-- Structural diagnostics (missing commas, trailing tokens) come for free.
	-- prettier owns formatting (see lua/plugins/formatting.lua), so disable the
	-- server's own formatter to avoid two sources fighting over the buffer.
	init_options = {
		provideFormatter = false,
	},
	settings = {
		json = {
			validate = { enable = true },
		},
	},
}
