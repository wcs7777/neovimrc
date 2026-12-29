--- @class mc.KeymapManager
--- @field private _keymaps table<number, table>
--- @field private _layers fun(set: mc.KeymapSetterFunc)[]
local keymap_manager = {
	_keymaps = {},
	_layers = {},
}

--- @alias mc.KeymapSetterFunc fun(
---     mode: string | string[],
---     lhs: string,
---     rhs: string | function,
---     opts?: vim.keymap.set.Opts)

--- @param callback fun(set: mc.KeymapSetterFunc)
function keymap_manager:add_layer(callback)
	table.insert(self._layers, callback)
end

--- @param callback fun(set: mc.KeymapSetterFunc)
function keymap_manager:remove_layer(callback)
	self._layers = vim.tbl_filter(function(cb)
		return cb ~= callback
	end, self._layers)
end

--- @param bufnr number
function keymap_manager:apply(bufnr)
	if self._keymaps[bufnr] then
		return
	end
	self._keymaps[bufnr] = {}
	local set = function(mode, lhs, rhs, opts)
		opts = opts or {}
		opts.buffer = bufnr
		table.insert(self._keymaps[bufnr], { mode, lhs })
		vim.keymap.set(mode, lhs, rhs, opts)
	end
	for _, callback in ipairs(self._layers) do
		callback(set)
	end
end

--- @param bufnr? number
function keymap_manager:restore(bufnr)
	for buf, keymaps in pairs(self._keymaps) do
		if bufnr == nil or buf == buf then
			for _, keymap in pairs(keymaps) do
				pcall(vim.keymap.del, keymap[1], keymap[2], { buffer = buf })
			end
			self._keymaps[buf] = nil
			if bufnr ~= nil then
				break
			end
		end
	end
end

return keymap_manager
