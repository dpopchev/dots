-- yaml-language-server: schema validation and structure for YAML; prettier formats.
---@type vim.lsp.Config
return {
	cmd = { "yaml-language-server", "--stdio" },
	filetypes = { "yaml" },
	root_markers = { ".git" },
	settings = {
		redhat = { telemetry = { enabled = false } },
	},
}
