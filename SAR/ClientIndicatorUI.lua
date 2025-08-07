local SARClient = require("SAR.Client")
local SARClientIndicatorUI = {}
local SARShared = require("SAR.Shared")

local CurrentLevel = require("necro.game.level.CurrentLevel")
local GFX = require("system.gfx.GFX")
local GameServer = require("necro.server.GameServer")
local GameWindow = require("necro.config.GameWindow")
local HUD = require("necro.render.hud.HUD")
local IndicatorHUD = require("necro.render.hud.IndicatorHUD")
local Menu = require("necro.menu.Menu")
local MultiInstance = require("necro.client.MultiInstance")
local Render = require("necro.render.Render")
local SettingsStorage = require("necro.config.SettingsStorage")
local TextPool = require("necro.config.i18n.TextPool")
local Theme = require("necro.config.Theme")
local UI = require("necro.render.UI")

local drawIndicatorArgs = {
	alignY = 1,
	buffer = nil,
	text = nil,
	font = UI.Font.SMALL,
	fillColor = nil,
	size = nil,
	x = nil,
	y = nil,
}

event.renderUI.add("renderServerIsTakenOverIndicator", {
	order = "lowPercent",
	sequence = 1,
}, function(ev)
	if ev.showIndicatorHUD == false or not SARShared.isActive() then
		return
	end

	local currentMenu = Menu.getCurrent()
	if currentMenu and not currentMenu.showIndicatorHUD then
		return
	end

	local hasIndicatorMenu = currentMenu and currentMenu.showIndicatorHUD

	local visFunc = IndicatorHUD.DisplayMode.data[SettingsStorage.get("video.hud.indicator.modded")].func
	if visFunc and visFunc(hasIndicatorMenu) then
		local indicatorOffset = tonumber(ev.SAR_indicatorOffset) or 0

		local scale = GameWindow.getEffectiveScale() < 1 and 4 or 3
		local fontSize = drawIndicatorArgs.font.size * scale

		local y = indicatorOffset + GFX.getHeight() - 2 - HUD.getOverscanMargins().bottom
		if not MultiInstance.isDuplicate() then
			y = y - scale * 8
		end
		if CurrentLevel.getMode().lowPercentHUD ~= false then
			y = y - scale * 8
		end

		drawIndicatorArgs.buffer = Menu.isOpen() and Render.Buffer.UI_MENU or Render.Buffer.UI_HUD
		drawIndicatorArgs.size = fontSize
		drawIndicatorArgs.x = math.max(HUD.getOverscanMargins().left + 10, 20)

		ev.SAR_indicatorRects = {}

		if SARClient.isServerAutoRunning() then
			drawIndicatorArgs.text = TextPool.get("SAR.indicator")
			drawIndicatorArgs.fillColor = Theme.Color.STATUS_OK
			drawIndicatorArgs.y = y
			ev.SAR_indicatorRects[#ev.SAR_indicatorRects + 1] = UI.drawText(drawIndicatorArgs)

			y = y - scale * 8
		end

		if GameServer.isOpen() then
			drawIndicatorArgs.text = TextPool.get("SAR.indicator.idle")
			drawIndicatorArgs.fillColor = Theme.Color.STATUS_WARNING
			drawIndicatorArgs.y = y
			ev.SAR_indicatorRects[#ev.SAR_indicatorRects + 1] = UI.drawText(drawIndicatorArgs)
		end
	end
end)

return SARClientIndicatorUI
