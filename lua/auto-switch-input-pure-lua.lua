local M = {}

function M.setup()
	if vim.fn.has("win32") == 0 then
		error("This plugin only works on windows OS")
		return
	end

	local I = require("ime-ops")

	local group = vim.api.nvim_create_augroup("IME_Memory_Control", { clear = true })

	-- 離開 Insert 模式：先記住當前狀態，再強行切換為英文
	vim.api.nvim_create_autocmd("InsertLeave", {
		group = group,
		callback = function()
			I.SwitchInputToEnglish()
		end,
	})

	-- 進入 Insert 模式：恢復上一次記錄的狀態
	vim.api.nvim_create_autocmd("InsertEnter", {
		group = group,
		callback = function()
			I.SwitchInputToOrigin()
		end,
	})
end

return M
