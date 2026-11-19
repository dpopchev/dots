return {
	{
		"windwp/nvim-autopairs",
		event = "InsertEnter",
		opts = {
			check_ts = true,
		},
		-- That's it. No cmp integration needed.
		-- blink.cmp handles post-accept brackets natively.
	},
}
