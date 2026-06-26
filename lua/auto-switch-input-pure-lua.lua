local M = {}

function M.setup()
	print("auto ======================")
	if vim.fn.has("win32") == 0 then
		error("This plugin only works on windows OS")
		return
	end

	local ffi = require("ffi")

	-- 1. 定義 Windows Win32 API
	ffi.cdef([[
    typedef void* HANDLE;
    typedef HANDLE HWND;
    typedef unsigned int UINT;
    typedef unsigned long DWORD;
    typedef long long LONG_PTR;
    typedef LONG_PTR LRESULT;
    typedef LONG_PTR WPARAM;
    typedef LONG_PTR LPARAM;

    typedef struct tagRECT { long left; long top; long right; long bottom; } RECT;

    typedef struct tagGUITHREADINFO {
      DWORD cbSize;
      DWORD flags;
      HWND  hwndActive;
      HWND  hwndFocus;
      HWND  hwndCapture;
      HWND  hwndMenuOwner;
      HWND  hwndMoveSize;
      HWND  hwndCaret;
      RECT  rcCaret;
    } GUITHREADINFO;

    HWND GetForegroundWindow(void);
    int GetGUIThreadInfo(DWORD idThread, GUITHREADINFO *lpgti);
    HWND ImmGetDefaultIMEWnd(HWND unnamedParam1);
    LRESULT SendMessageA(HWND hWnd, UINT Msg, WPARAM wParam, LPARAM lParam);
]])

	local imm32 = ffi.load("imm32.dll")
	local user32 = ffi.C

	-- 獲取當前核心的 HWND 焦點
	local function get_focus_hwnd()
		local hwnd = user32.GetForegroundWindow()
		if hwnd == nil then
			return nil
		end

		local gti = ffi.new("GUITHREADINFO")
		gti.cbSize = ffi.sizeof(gti)
		if user32.GetGUIThreadInfo(0, gti) ~= 0 and gti.hwndFocus ~= nil then
			hwnd = gti.hwndFocus
		end
		return imm32.ImmGetDefaultIMEWnd(hwnd)
	end

	--- 【新增】獲取當前輸入法開關狀態 (0: 英文, 1: 中文)
	local function imc_get_open_status()
		local ime_wnd = get_focus_hwnd()
		if ime_wnd == nil then
			return 0
		end
		-- WM_IME_CONTROL = 0x0283, IMC_GETOPENSTATUS = 0x0005
		return tonumber(user32.SendMessageA(ime_wnd, 0x0283, 0x0005, 0))
	end

	--- 設定輸入法開關狀態
	local function imc_set_open_status(set_sts)
		local ime_wnd = get_focus_hwnd()
		if ime_wnd == nil then
			return false
		end
		-- WM_IME_CONTROL = 0x0283, IMC_SETOPENSTATUS = 0x0006
		user32.SendMessageA(ime_wnd, 0x0283, 0x0006, set_sts)
	end

	-- 4. 取得微軟拼音轉換模式 (對應 IMC_GetConversionMode)
	local function imc_get_conversion_mode()
		local ime_wnd = get_focus_hwnd()
		if ime_wnd == nil then
			return false
		end
		return tonumber(user32.SendMessageA(ime_wnd, 0x0283, 0x0001, 0))
	end

	-- 5. 設定微軟拼音轉換模式 (對應 IMC_SetConversionMode)
	-- lang: 1024 - 繁中/簡中 , 1025 - 英數
	local function imc_set_conversion_mode(lang)
		local ime_wnd = get_focus_hwnd()
		if ime_wnd == nil then
			return false
		end
		-- WM_IME_CONTROL = 0x0283, IMC_SETOPENSTATUS = 0x0006
		user32.SendMessageA(ime_wnd, 0x0283, 0x0002, lang)
	end

	-- 全域變數：儲存離開 Insert 模式時的輸入法狀態（預設 0 = 英文）
	vim.g.last_ime_open_status = 0
	vim.g.last_ime_conversion_mode = 1025

	local function SwitchInputToOrigin()
		imc_set_open_status(vim.g.last_ime_open_status) -- 恢復之前的輸入法狀態
		imc_set_conversion_mode(vim.g.last_ime_conversion_mode)
	end

	local function SwitchInputToEnglish()
		vim.g.last_ime_open_status = imc_get_open_status() -- 紀錄當前是中文(1)還是英文(0)
		vim.g.last_ime_conversion_mode = imc_get_conversion_mode() -- 紀錄當前是中文(1)還是英文(0)
		imc_set_open_status(0) -- 關閉輸入法，確保 Normal 模式是英文
		imc_set_conversion_mode(1025)
	end

	-- =============================================================================
	-- 2. 輸入法狀態記憶與恢復邏輯
	-- =============================================================================

	local group = vim.api.nvim_create_augroup("IME_Memory_Control", { clear = true })

	-- 離開 Insert 模式：先記住當前狀態，再強行切換為英文
	vim.api.nvim_create_autocmd("InsertLeave", {
		group = group,
		callback = function()
			SwitchInputToEnglish()
			print("InsertLeave and last status is " .. vim.g.last_ime_open_status)
		end,
	})

	-- 進入 Insert 模式：恢復上一次記錄的狀態
	vim.api.nvim_create_autocmd("InsertEnter", {
		group = group,
		callback = function()
			SwitchInputToOrigin()
			print("enter and last status is " .. vim.g.last_ime_open_status)
		end,
	})
end

return M
