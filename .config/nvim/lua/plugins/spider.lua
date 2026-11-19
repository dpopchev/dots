-- lua/plugins/spider.lua
return {
	{
		"chrisgrieser/nvim-spider",
		lazy = true,
		keys = {
			{
				"w",
				function()
					require("spider").motion("w")
				end,
				mode = { "n", "o", "x" },
				desc = "Spider-w (subword)",
			},
			{
				"e",
				function()
					require("spider").motion("e")
				end,
				mode = { "n", "o", "x" },
				desc = "Spider-e (subword)",
			},
			{
				"b",
				function()
					require("spider").motion("b")
				end,
				mode = { "n", "o", "x" },
				desc = "Spider-b (subword)",
			},

			{
				"ge",
				function()
					require("spider").motion("ge")
				end,
				mode = { "n", "o", "x" },
				desc = "Spider-ge (subword)",
			},
		},
		opts = {
			skipInsignificantPunctuation = true, -- set false if you ONLY want subword motion
			consistentOperatorPending = false,
			subwordMovement = true,
			customPatterns = {}, -- see "Advanced" below
		},
		config = function(_, opts)
			require("spider").setup(opts)
		end,
	},
}
