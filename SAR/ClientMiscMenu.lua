local SARClientMiscMenu = {}

local ChatBadge = require("necro.client.ChatBadge")
local PlayerList = require("necro.client.PlayerList")
local Menu = require("necro.menu.Menu")
local TextFormat = require("necro.config.i18n.TextFormat")
local UI = require("necro.render.UI")

SARClientMiscMenu.MultiplayerList = "SAR_MultiplayerList"

event.menu.add("multiplayerList", SARClientMiscMenu.MultiplayerList, function(ev)
	local arg = ev.arg or {}
	local actionCallback = arg.action

	ev.menu = {
		label = "Multiplayer list",
		entries = {},
	}
	local entries = ev.menu.entries

	for _, playerID in ipairs(PlayerList.getPlayerList()) do
		local action

		if actionCallback then
			action = function()
				actionCallback(playerID)
			end
		end

		local badge = ChatBadge.getBadgeForPlayer(playerID)
		local icon = TextFormat.icon(ChatBadge.getIcon(badge, 1), 1)
		local label = ("%d. %s %s"):format(playerID, icon, PlayerList.getName(playerID))

		entries[#entries + 1] = {
			id = playerID,
			label = label,
			action = action,
		}
	end

	entries[#entries + 1] = { height = 0 }

	entries[#entries + 1] = {
		label = "Close",
		action = function()
			Menu.closeNamed(SARClientMiscMenu.MultiplayerList)
		end,
	}
end)

return SARClientMiscMenu
