vim.opt.follow = true
vim.api.nvim_set_hl(0, "MCursor", { reverse = true })
local mc_ns = vim.api.nvim_create_namespace("nvim.multicursor")

local desc = require("user.utils").desc
local keymap_manager = require("user.utils").keymap_manager

---@param limit? number
local function get_extmarks(limit)
	return vim.api.nvim_buf_get_extmarks(0, mc_ns, 0, -1, { limit = limit })
end

---@param limit? number
local function has_extmarks(limit)
	limit = limit or 1
	return #get_extmarks(1) > limit - 1
end

local function exit()
	vim.api.nvim_buf_clear_namespace(0, mc_ns, 0, -1)
end

local function search_multicursor()
	local marks = get_extmarks()
	if #marks < 1 then
		return
	end
	local pattern = vim.fn.input("(mc)/")
	if pattern == "" then
		return
	end
	local follow = vim.bo.follow
	vim.bo.follow = false
	vim.fn.setreg("/", pattern)
	for _, mark in ipairs(marks) do
		local id, row, col = unpack(mark)
		vim.api.nvim_win_set_cursor(0, { row + 1, col })
		local match = vim.fn.searchpos(pattern, "cnW")
		if match[1] > 0 then
			local line = match[1] - 1
			local column = match[2] - 1
			vim.api.nvim_buf_set_extmark(0, mc_ns, line, column, { id = id })
		end
	end
	vim.cmd.normal({ "]C", bang = true })
	vim.bo.follow = follow
end

---@param direction "k"|"j"
local function line_add_cursor(direction)
	return function()
		if not has_extmarks() then
			vim.cmd.normal({ "Q", bang = true })
		end
		vim.cmd.normal({ direction .. "Q", bang = true })
		vim.bo.follow = true
	end
end

---@param direction "n"|"N"
local function search_add_cursor(direction)
	return function()
		vim.cmd.normal({ "Q" .. direction, bang = true })
		vim.bo.follow = false
	end
end

local function align_width_by_col(pos)
	pos.width = pos.col
end

local function align_width_by_display(pos)
	local line = vim.api.nvim_buf_get_lines(0, pos.row, pos.row + 1, false)[1] or ""
	local prefix = line:sub(1, pos.col)
	pos.width = vim.api.nvim_strwidth(prefix)
end

---@param by "col"|"display"
local function align_cursors(by)
	return function()
		local marks = get_extmarks()
		if #marks < 1 then
			return
		end
		local positions = {}
		for _, mark in ipairs(marks) do
			local id, row, col = unpack(mark)
			table.insert(positions, {
				row = row,
				col = col,
				id = id,
				width = 0,
			})
		end
		local align_width = by == "col" and align_width_by_col or align_width_by_display
		local max_width = 0
		for _, pos in ipairs(positions) do
			align_width(pos)
			max_width = math.max(max_width, pos.width)
		end
		-- Sort bottom → top so later insertions don’t shift earlier positions
		table.sort(positions, function(a, b)
			if a.row == b.row then
				return a.col > b.col
			end
			return a.row > b.row
		end)
		for _, pos in ipairs(positions) do
			local id, row, col, width = pos.id, pos.row, pos.col, pos.width
			local padding = max_width - width
			if padding > 0 then
				vim.api.nvim_buf_set_text(0, row, col, row, col, { string.rep(" ", padding) })
				vim.api.nvim_buf_set_extmark(0, mc_ns, row, max_width, { id = id })
			end
		end
	end
end

vim.keymap.set("n", "<C-Up>", line_add_cursor("k"), desc("Multicursor add above"))
vim.keymap.set("n", "<C-Down>", line_add_cursor("j"), desc("Multicursor add below"))
vim.keymap.set("n", "<M-Up>", search_add_cursor("N"), desc("Multicursor add previous match"))
vim.keymap.set("n", "<M-Down>", search_add_cursor("n"), desc("Multicursor add next match"))

keymap_manager:add_layer(function(set)
	set("n", "/", search_multicursor, desc("Multicursor search forward"))
	set("n", "#", align_cursors("col"), desc("Multicursor align"))
	set("n", "<leader>ac", align_cursors("col"), desc("Multicursor align"))
	set("n", "<leader>ad", align_cursors("display"), desc("Multicursor align by display column"))
	set("n", "<C-Left>", "[C", desc("Multicursor previous cursor"))
	set("n", "<C-Right>", "]C", desc("Multicursor previous cursor"))
	set("n", "<Esc>", exit, desc("Multicursor exit"))
end)

vim.api.nvim_create_autocmd("SafeState", {
	pattern = "*",
	callback = function(e)
		if has_extmarks() then
			keymap_manager:apply(e.buf)
		else
			keymap_manager:restore(e.buf)
		end
	end,
})
