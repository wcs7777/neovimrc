local desc = require("user.utils").desc
local cmd = require("user.utils").cmd

local trash_history = {}

-- Helper to move to trash and record the original path
local function move_to_trash(path)
	local real_path = vim.uv.fs_realpath(path) or path
	local out = vim.fn.system({ "trash-put", real_path })
	if vim.v.shell_error ~= 0 then
		vim.notify("Trash failed: " .. out, vim.log.levels.ERROR)
		return false
	end
	table.insert(trash_history, real_path)
	return true
end

return {
	"nvim-neo-tree/neo-tree.nvim",
	branch = "v3.x",
	dependencies = {
		"nvim-lua/plenary.nvim",
		"nvim-tree/nvim-web-devicons", -- not strictly required, but recommended
		"MunifTanjim/nui.nvim",
		"s1n7ax/nvim-window-picker",
	},
	lazy = false, -- neo-tree will lazily load itself
	---@module "neo-tree"
	---@type neotree.Config?
	opts = {
		sources = {
			"filesystem",
			"buffers",
			"git_status",
			"document_symbols",
		},
		close_if_last_window = true,
		window = {
			mappings = {
				["<cr>"] = "open_with_window_picker",
				["w"] = "open",
				["gf"] = "focus_filesystem",
				["gb"] = "focus_buffers",
				["gg"] = "focus_git_status",
				["gs"] = "focus_document_symbols",
				["Z"] = "expand_all_nodes",
				["h"] = "go_up",
				["l"] = "go_down",
				["d"] = "trash_put",
				["u"] = "trash_undo",
				["T"] = "delete",
			},
		},
		commands = {
			focus_filesystem = cmd("Neotree focus filesystem left"),
			focus_buffers = cmd("Neotree focus buffers left"),
			focus_git_status = cmd("Neotree focus git_status left"),
			focus_document_symbols = cmd("Neotree focus document_symbols left"),
			trash_put = function(state)
				local inputs = require("neo-tree.ui.inputs")
				local node = state.tree:get_node()
				local _, name = require("neo-tree.utils").split_path(node.path)
				inputs.confirm(string.format("Trash '%s'?", name), function(confirmed)
					if not confirmed then
						return
					end
					if move_to_trash(node.path) then
						require("neo-tree.sources.manager").refresh(state.name)
					end
				end)
			end,
			trash_put_visual = function(state, selected_nodes)
				local inputs = require("neo-tree.ui.inputs")
				inputs.confirm(string.format("Trash %d selected items?", #selected_nodes), function(confirmed)
					if not confirmed then
						return
					end
					for _, node in ipairs(selected_nodes) do
						move_to_trash(node.path)
					end
					require("neo-tree.sources.manager").refresh(state.name)
				end)
			end,
			trash_undo = function(state)
				local last_path = table.remove(trash_history)
				if not last_path then
					vim.notify("Nothing to undo in trash history", vim.log.levels.INFO)
					return
				end
				-- Pass "0\n" to trash-restore filtered to the exact file path
				local out = vim.fn.system({ "trash-restore", last_path }, "0\n")
				if vim.v.shell_error ~= 0 then
					-- Put it back in history if restore failed
					table.insert(trash_history, last_path)
					vim.notify("Undo failed: " .. out, vim.log.levels.ERROR)
					return
				end
				local _, name = require("neo-tree.utils").split_path(last_path)
				vim.notify(string.format("Restored '%s'", name), vim.log.levels.INFO)
				require("neo-tree.sources.manager").refresh(state.name)
			end,
			go_up = function(state)
				local node = state.tree:get_node()
				if node.type == "directory" and node:is_expanded() then
					require("neo-tree.sources.filesystem").toggle_directory(state, node)
				else
					require("neo-tree.ui.renderer").focus_node(state, node:get_parent_id())
				end
			end,
			go_down = function(state)
				local node = state.tree:get_node()
				if node.type == "directory" then
					if not node:is_expanded() then
						require("neo-tree.sources.filesystem").toggle_directory(state, node)
					elseif node:has_children() then
						require("neo-tree.ui.renderer").focus_node(state, node:get_child_ids()[1])
					end
				end
			end,
		},
	},
	config = function(_, opts)
		pcall(function()
			local function on_add(path)
				vim.cmd("Neotree focus reveal left " .. path)
			end
			local function on_move(data)
				Snacks.rename.on_rename_file(data.source, data.destination)
				on_add(data.destination)
			end
			local events = require("neo-tree.events")
			opts.event_handlers = opts.event_handlers or {}
			vim.list_extend(opts.event_handlers, {
				{ event = events.FILE_ADDED, handler = on_add },
				{ event = events.FILE_MOVED, handler = on_move },
				{ event = events.FILE_RENAMED, handler = on_move },
			})
		end)
		require("neo-tree").setup(opts)
		vim.keymap.set("n", "-", cmd("Neotree toggle reveal left"), desc("Neotree toggle"))
		vim.keymap.set("n", "<C-_>", cmd("Neotree focus reveal left"), desc("Neotree focus"))
		local hl_names = {
			"NeoTreeGitUntracked",
			"NeoTreeRootName",
		}
		for _, name in ipairs(hl_names) do
			local hl = vim.api.nvim_get_hl(0, { name = name })
			if hl.italic then
				vim.api.nvim_set_hl(0, name, vim.tbl_extend("force", hl, { italic = false }))
			end
		end
	end,
}
