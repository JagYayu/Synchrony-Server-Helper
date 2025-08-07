local SARServerPrompt = {}
local SARShared = require("SAR.Shared")

local Netplay = require("necro.network.Netplay")
local ServerPlayerList = require("necro.server.ServerPlayerList")
local ServerSocket = require("necro.server.ServerSocket")
local Utilities = require("system.utils.Utilities")

--- @param serverPromptType SAR.ServerPrompt
function SARServerPrompt.broadcast(serverPromptType, text)
	ServerSocket.sendReliable(
		SARShared.ServerPrompt,
		{ serverPromptType, Utilities.inspect(text) },
		ServerPlayerList.allPlayers(),
		Netplay.Channel.RESOURCES
	)
end

event.SAR_serverAutoRunningEnd.add("broadcastServerPrompt", "prompt", function()
	SARServerPrompt.broadcast(SARShared.ServerPrompt)
end)

return SARServerPrompt
