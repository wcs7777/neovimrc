vim.api.nvim_create_autocmd("TextYankPost", {
	group = vim.api.nvim_create_augroup("user-highlight-yank", { clear = true }),
	pattern = "*",
	callback = function()
		local event = vim.v.event
		if not event.visual then
			vim.highlight.on_yank({ higroup = "IncSearch", timeout = 200 })
		end
	end,
})
vim.api.nvim_create_autocmd("VimEnter", {
	group = vim.api.nvim_create_augroup("user-change-cwd", { clear = true }),
	pattern = "*",
	callback = function()
		vim.cmd("cd " .. vim.fn.expand("%:h"))
	end,
})

vim.api.nvim_create_autocmd("FileType", {
	group = vim.api.nvim_create_augroup("user-indent-by-file-type", { clear = true }),
	pattern = { "sql" },
	callback = function()
		vim.opt_local.tabstop = 2
		vim.opt_local.shiftwidth = 2
		vim.opt_local.expandtab = true
	end,
})

vim.api.nvim_create_autocmd("BufReadPre", {
	callback = function(args)
		local max_file_size_mb = 10
		local max_file_size = max_file_size_mb * 1024 * 1024
		local stat = vim.uv.fs_stat(args.file)
		if not stat or stat.type ~= "file" or stat.size <= max_file_size then
			return
		end
		local size_mb = stat.size / 1024 / 1024
		local name = args.file
		local message = string.format(
			"%s: %s %.1f MiB exceeded %.1f MiB limit",
			vim.g.allow_large_files and "Allowed" or "Disallowed",
			name,
			size_mb,
			max_file_size_mb
		)
		vim.notify(message)
		if not vim.g.allow_large_files then
			vim.api.nvim_buf_delete(args.buf, { force = true })
		else
		end
	end,
})
