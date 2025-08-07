local SARClientCommandCheckPlayerID = {
	key = "checkpid",
	args = "<player_index_or_name>",
	name = "SAR.cmd.name.checkpid",
	desc = "SAR.cmd.desc.checkpid",
}

local ChatBadge = require("necro.client.ChatBadge")
local PlayerList = require("necro.client.PlayerList")
local TextFormat = require("necro.config.i18n.TextFormat")

local function checkText(index, playerID)
	local badge = ChatBadge.getBadgeForPlayer(playerID)
	local icon = TextFormat.icon(ChatBadge.getIcon(badge, 1))
	return ("Player: platform: %s, name: %s, index: %d, id: %d"):format(
		icon,
		PlayerList.getName(playerID),
		index,
		playerID
	)
end

function SARClientCommandCheckPlayerID.func(_, args)
	local output = type(args.output) == "function" and args.output or require("SAR.ClientConsole").output

	local playerIDList = PlayerList.getPlayerList()

	for index, playerID in ipairs(playerIDList) do
		local name = PlayerList.getName(playerID)
		if name == args then
			output(checkText(index, playerID))

			return
		end
	end

	local index = tonumber(args)
	if index then
		local playerID = playerIDList[index]
		if playerID then
			output(checkText(index, playerID))
		end
	end
end

SARClientCommandCheckPlayerID.rawTable = SARClientCommandCheckPlayerID

return SARClientCommandCheckPlayerID
