local M = {}

---@param text string   Keymap description
function M.desc(text)
	return { noremap = true, silent = true, desc = text }
end

---@param command string   Command to be executed
function M.cmd(command)
	return function()
		vim.cmd(command)
	end
end

M.kkp_enabled = vim.env.KITTY_KEYBOARD_PROTOCOL == "true"
vim.g.kitty_keyboard_protocol_enabled = M.kkp_enabled

---@param key_with_kkp string   key if kitty keyboard protocol enabled
---@param fallback string   key if kitty keyboard protocol disabled
---@return string
function M.ifkkp(key_with_kkp, fallback)
	return M.kkp_enabled and key_with_kkp or fallback
end

---@param s string
---@return string
function M.trim(s)
	return s:match("^%s*(.-)%s*$")
end

---@param s string
---@return string
function M.ltrim(s)
	return s:match("^%s*(.-)$")
end

---@param s string
---@return string
function M.rtrim(s)
	return s:match("^(.-)%s*$")
end

---@param input string?
---@param opts {
---   only_number?: boolean,
---   ltrim?: boolean,
---   rtrim?: boolean,
--- }?
---@return boolean
function M.is_input_valid(input, opts)
	opts = opts or {}
	local only_number = opts.only_number ~= nil and opts.only_number or false
	local ltrim = opts.ltrim ~= nil and opts.ltrim or true
	local rtrim = opts.rtrim ~= nil and opts.rtrim or true
	input = input and input or ""

	if ltrim then
		input = M.ltrim(input)
	end

	if rtrim then
		input = M.rtrim(input)
	end

	if input ~= "" and (not only_number or string.match(input, "^%d+$")) then
		return true
	end

	if input ~= "" then
		vim.notify("Invalid input " .. input, vim.log.levels.WARN)
	end

	return false
end

M.keymap_manager = require("user.utils.keymap_manager")

return M
