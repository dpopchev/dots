-- bash-language-server: diagnostics through shellcheck, gr* navigation for sh / bash.
---@type vim.lsp.Config
return {
	cmd = { "bash-language-server", "start" },
	filetypes = { "bash", "sh" },
	root_markers = { ".git" },
}
