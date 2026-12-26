return {
	"gregorias/coerce.nvim",
	tag = "v5.1.1",
	event = "VeryLazy",
	dependencies = {
		"folke/which-key.nvim",
	},
	config = function()
		require("coerce").setup()
		require("coerce").register_case({
			keymap = "l",
			case = function(str)
				return vim.fn.tolower(str)
			end,
			description = "lowercase",
		})
		require("coerce").setup({
			-- If you don’t like the default cases, you can override this.
			cases = require("coerce").default_cases,
		})
		-- local wke = require("coerce.keymaps").which_key_expand
		-- require("which-key").add({
		-- 	{ "cr", group = "+Coerce word", expand = wke.normal_mode, mode = "n" },
		-- 	{ "co", group = "+Coerce word (no LSP)", expand = wke.normal_no_lsp_mode, mode = "n" },
		-- 	{ "gcr", group = "+Coerce motion", expand = wke.motion_mode, mode = "n" },
		-- 	{ "gcr", group = "+Coerce visual", expand = wke.visual_mode, mode = "x" },
		-- })
		vim.keymap.set("n", "cr", "<Plug>(coerce-normal)", { desc = "Coerce word" })
		vim.keymap.set("n", "co", "<Plug>(coerce-normal-no-lsp)", { desc = "Coerce word (no LSP)" })
		vim.keymap.set("n", "<leader>cr", "<Plug>(coerce-motion)", { desc = "Coerce motion" })
		vim.keymap.set("x", "<leader>cr", "<Plug>(coerce-visual)", { desc = "Coerce visual" })
		vim.keymap.set("n", "<leader>ck", function()
			local message = [[
	n: cr coerce-normal
	n: co coerce-normal-no-lsp
	n: <leader>cr coerce-motion
	x: <leader>cr coerce-visual
	camelCase  c
	dot.case   d
	kebab-case k
	n12e       n
	PascalCase p
	snake_case s
	UPPER_CASE u
	path/case  /
	space case <space>
			]]
			vim.notify(message, vim.log.levels.INFO, {
				timeout = 10000,
			})
		end, { desc = "Coerce cases" })
	end,
}
