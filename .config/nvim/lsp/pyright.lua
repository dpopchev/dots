return {
	cmd = { "pyright-langserver", "--stdio" },
	filetypes = { "python" },
	root_markers = { "pyproject.toml", "setup.py", "setup.cfg", "requirements.txt", ".git" },
	settings = {
		python = {
			pythonPath = vim.g.project_python, -- track config/python.lua detection (.venv / venv / poetry)
			venvPath = ".",
			venv = ".venv", -- harmless fallback when pythonPath is nil
			analysis = {
				autoSearchPaths = true,
				useLibraryCodeForTypes = true,
				diagnosticMode = "workspace",
				typeCheckingMode = "standard",
				diagnosticSeverityOverrides = {
					reportUnusedImport = "none", -- Ruff owns F401
					reportUnusedVariable = "none", -- Ruff owns F841
					reportUnusedFunction = "none", -- Ruff owns ARG001
					reportUnusedExpression = "none",
					-- Optional: silence things you find noisy
					-- reportPrivateImportUsage = "none",
					-- reportMissingTypeStubs   = "none",
				},
				inlayHints = {
					variableTypes = true,
					functionReturnTypes = true,
					callArgumentNames = true,
					pytestParameters = true,
				},
			},
		},
	},
}
