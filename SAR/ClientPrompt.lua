local SARShared = require("SAR.Shared")

local EnumSelector = require("system.events.EnumSelector")
local PlayerList = require("necro.client.PlayerList")

local clientServerPromptSelectorFire =
	EnumSelector.new(event.SAR_clientServerPrompt, SARShared.MessageType_ServerPrompt).fire

event.clientMessage.add("handleServerPrompt", SARShared.MessageType_ServerPrompt, function(ev)
	if
		PlayerList.isHost(ev.playerID)
		and type(ev.message) == "table"
		and SARShared.ServerPrompt.indices[ev.message[1]]
	then
		clientServerPromptSelectorFire(ev.message, ev.message[1])
	end
end)
