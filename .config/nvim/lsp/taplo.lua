-- taplo: TOML validation and schemas (pyproject.toml, ruff.toml); also the conform formatter.
---@type vim.lsp.Config
return {
	cmd = { "taplo", "lsp", "stdio" },
	filetypes = { "toml" },
	root_markers = { "pyproject.toml", ".git" },
}
