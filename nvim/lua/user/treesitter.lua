local ok, configs = pcall(require, "nvim-treesitter.configs")
if not ok then
  -- Plugin not installed yet (run :Lazy sync) or not loaded
  return
end

-- Compiling a language's highlight queries takes up to ~100 ms (TypeScript), once per session.
-- The file nvim starts with doesn't wait for it: it's drawn with regex syntax first and switches
-- to treesitter right after the first frame. Files opened later use treesitter right away.
local deferred = {}

configs.setup({
	ensure_installed = { "rust", "lua", "typescript", "tsx", "javascript", "kotlin", "go" }, -- installed in the background the first time
	sync_install = false, -- install languages synchronously (only applied to `ensure_installed`)
	ignore_install = { "phpdoc" }, -- List of parsers to ignore installing
	autopairs = {
		enable = true,
	},
	highlight = {
		enable = true, -- false will disable the whole extension
		disable = function(lang, buf)
			if lang == "css" then
				return true
			end
			if vim.v.vim_did_enter == 0 and #vim.api.nvim_list_uis() > 0 then
				deferred[buf] = true
				return true
			end
			return false
		end,
		additional_vim_regex_highlighting = true,
	},
	indent = { enable = true, disable = { "css", "python", "yaml" } },
})

vim.api.nvim_create_autocmd("User", {
	pattern = "VeryLazy",
	once = true,
	callback = function()
		for buf in pairs(deferred) do
			if vim.api.nvim_buf_is_valid(buf) then
				vim.api.nvim_buf_call(buf, function()
					vim.cmd("TSBufEnable highlight")
				end)
			end
		end
	end,
})
