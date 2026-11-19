-- lua/plugins/snacks.lua
-- Snacks: QoL modules (bigfile, quickfile, notifier, input, words)
-- Each module is lazy-loaded; only listed ones are active.
return {
	{
		"folke/snacks.nvim",
		priority = 1000,
		lazy = false,
		---@type snacks.Config

		opts = {

			-- Auto-disable expensive features (treesitter, LSP, indent guides)
			bigfile = {
				enabled = true,
				notify = true,
				size = 30 * 1024 * 1024, -- 30 MB
			},

			-- Render the file before plugins load: `nvim foo.txt` feels instant.
			quickfile = { enabled = true },

			-- Pretty vim.notify: conform errors, LSP messages, formatter-not-found
			-- finally render legibly instead of flashing across the cmdline.
			notifier = {
				enabled = true,
				timeout = 3000,
				style = "compact", -- "compact" | "fancy" | "minimal"

				top_down = false, -- newest notification at bottom-right
			},

			-- Better vim.ui.input: floating prompt instead of cmdline input.
			-- Used by LSP rename, code actions, etc.
			input = { enabled = true },

			-- LSP reference ghost text: auto-highlights the symbol under cursor
			-- across the buffer; ]r / [r jumps between occurrences.
			words = {
				enabled = true,
				debounce = 200,
			},

			image = {
				enabled = false,
			},
			picker = {
				enabled = false,
			},
		},

		keys = {
			-- Notifier history (where did that error go?)
			{
				"<leader>nh",
				function()
					Snacks.notifier.show_history()
				end,
				desc = "Notification history",
			},
			{
				"<leader>nd",
				function()
					Snacks.notifier.hide()
				end,
				desc = "Dismiss all notifications",
			},

			-- LSP reference navigation (from `words`)
			{
				"]r",
				function()
					Snacks.words.jump(vim.v.count1)
				end,
				desc = "Next reference",
				mode = "n",
			},
			{
				"[r",
				function()
					Snacks.words.jump(-vim.v.count1)
				end,
				desc = "Prev reference",
				mode = "n",
			},
		},

		init = function()
			-- LSP progress (pyright workspace indexing): one notification per client,
			-- one line per progress token, a done mark once every token ended.
			local progress = vim.defaulttable()
			vim.api.nvim_create_autocmd("LspProgress", {
				callback = function(ev)
					local client = vim.lsp.get_client_by_id(ev.data.client_id)
					local value = ev.data.params.value
					if not client or type(value) ~= "table" then
						return
					end
					local p = progress[client.id]
					for i = 1, #p + 1 do
						if i == #p + 1 or p[i].token == ev.data.params.token then
							p[i] = {
								token = ev.data.params.token,
								msg = ("[%3d%%] %s%s"):format(
									value.kind == "end" and 100 or value.percentage or 100,
									value.title or "",
									value.message and (" %s"):format(value.message) or ""
								),
								done = value.kind == "end",
							}
							break
						end
					end
					local msg = {}
					progress[client.id] = vim.tbl_filter(function(v)
						return table.insert(msg, v.msg) or not v.done
					end, p)
					local spinner = { "|", "/", "-", "\\" }
					vim.notify(table.concat(msg, "\n"), vim.log.levels.INFO, {
						id = "lsp_progress_" .. client.id,
						title = client.name,
						opts = function(notif)
							notif.icon = #progress[client.id] == 0 and "[done]"
								or spinner[math.floor(vim.uv.hrtime() / (1e6 * 80)) % #spinner + 1]
						end,
					})
				end,
			})
		end,
	},
}
