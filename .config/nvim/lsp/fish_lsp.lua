-- fish-lsp: diagnostics, hover and gr* navigation for fish scripts; fish_indent formats.
---@type vim.lsp.Config
return {
	cmd = { "fish-lsp", "start" },
	filetypes = { "fish" },
	root_markers = { ".git" },
}
