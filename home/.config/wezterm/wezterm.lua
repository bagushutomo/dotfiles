-- WezTerm runs on WINDOWS, not in WSL.
-- Source of truth: ~/.dotfiles/home/.config/wezterm/wezterm.lua (in WSL).
-- home.nix copies it to C:\Users\bagushutomo\.wezterm.lua on every ./rebuild.sh,
-- so edit the repo copy, then rebuild. Edits made on the Windows side get overwritten.
--
-- macOS blur -> Windows Acrylic backdrop,
-- and every new tab opens straight into the Ubuntu WSL distro.

local wezterm = require("wezterm")

local config = wezterm.config_builder()
local act = wezterm.action
local is_windows = wezterm.target_triple:find("windows") ~= nil
local is_mac = wezterm.target_triple:find("darwin") ~= nil

-- ---- Open into WSL ---------------------------------------------------------
-- Picks the first installed distro whose name contains this, e.g. "Ubuntu" or "Ubuntu-24.04".
-- Run `wsl.exe -l` in PowerShell if your distro isn't named "Ubuntu".
local DISTRO_MATCH = "ocean"



-- Hack Nerd Font must be installed on Windows (see README). WezTerm falls back to
-- its bundled JetBrains Mono + Nerd Font Symbols if it isn't.
config.color_scheme = "rose-pine-moon"
config.font = wezterm.font_with_fallback({ "Hack Nerd Font", "JetBrains Mono" })
config.window_background_opacity = 0.8

if is_mac then
	config.font_size = 15.0
	config.macos_window_background_blur = 50
	config.window_decorations = "RESIZE"
	config.hide_tab_bar_if_only_one_tab = true
elseif is_windows then
	config.font_size = 10
	config.win32_system_backdrop = "Acrylic"
	-- Keep min/max/close in the tab bar, and keep the bar visible so the window can be dragged.
	config.window_decorations = "INTEGRATED_BUTTONS|RESIZE"
	config.hide_tab_bar_if_only_one_tab = true

	-- Start new WSL tabs in the Linux home, not /mnt/c/Users/...
	local wsl_domains = wezterm.default_wsl_domains()
	for _, dom in ipairs(wsl_domains) do
		dom.default_cwd = "~"
	end
	-- Open WSL if name match, if not open default name
	config.wsl_domains = wsl_domains
	for _, dom in ipairs(wsl_domains) do
		if dom.name:find(DISTRO_MATCH, 1, true) then
			config.default_domain = dom.name
			break
		end
	end

	config.keys = {
		-- Ctrl+V pastes from the Windows clipboard
		{ key = "v", mods = "CTRL", action = act.PasteFrom("Clipboard") },
		-- Ctrl+C copies if text is selected, otherwise sends a normal Ctrl+C (interrupt)
		{
			key = "c",
			mods = "CTRL",
			action = wezterm.action_callback(function(window, pane)
				local sel = window:get_selection_text_for_pane(pane)
				if sel and sel ~= "" then
					window:perform_action(act.CopyTo("Clipboard"), pane)
					window:perform_action(act.ClearSelection, pane)
				else
					window:perform_action(act.SendKey({ key = "c", mods = "CTRL" }), pane)
				end
			end),
		},
	}

	config.mouse_bindings = {
		-- Ctrl + left-drag moves the window (normal shell)
		{
			event = { Drag = { streak = 1, button = "Left" } },
			mods = "CTRL",
			action = act.StartWindowDrag,
		},
		-- Same, but while an app like Herdr has captured the mouse
		{
			event = { Drag = { streak = 1, button = "Left" } },
			mods = "CTRL",
			mouse_reporting = true,
			action = act.StartWindowDrag,
		},
		-- Right-click pastes (inside Herdr: Shift+right-click)
		{
			event = { Down = { streak = 1, button = "Right" } },
			mods = "NONE",
			action = act.PasteFrom("Clipboard"),
		},
	}
end

-- Dim unfocused windows so the focused one is obvious at a glance.
local UNFOCUSED_FOREGROUND_TEXT_HSB = { hue = 1.0, saturation = 0.25, brightness = 0.45 }
local UNFOCUSED_WINDOW_BACKGROUND_OPACITY = 0.62

-- get_config_overrides() hands back a copy, so the current value is never the
-- same table we last stored; compare the fields instead of the identity.
local function same_text_hsb(actual, expected)
	if actual == nil or expected == nil then
		return actual == expected
	end
	return actual.hue == expected.hue
		and actual.saturation == expected.saturation
		and actual.brightness == expected.brightness
end

wezterm.on("window-focus-changed", function(window)
	local overrides = window:get_config_overrides() or {}
	local text_hsb, opacity
	if not window:is_focused() then
		text_hsb = UNFOCUSED_FOREGROUND_TEXT_HSB
		opacity = UNFOCUSED_WINDOW_BACKGROUND_OPACITY
	end

	-- Only write when one of the two values we own actually changes; a redundant
	-- set_config_overrides() call would trigger another config reload.
	if same_text_hsb(overrides.foreground_text_hsb, text_hsb) and overrides.window_background_opacity == opacity then
		return
	end

	overrides.foreground_text_hsb = text_hsb
	overrides.window_background_opacity = opacity
	window:set_config_overrides(overrides)
end)

return config
