local SARShared = {}
local SARSharedVote = require("SAR.SharedVote")

local Enum = require("system.utils.Enum")
local Netplay = require("necro.network.Netplay")
local OrderedSelector = require("system.events.OrderedSelector")
local SinglePlayer = require("necro.client.SinglePlayer")

local math_random = math.random

SARShared.MessageType_ClientLatestInputTimestamp = Netplay.MessageType.extend("SAR_LatestClientInputTimestamp")
SARShared.MessageType_ClientRequest = Netplay.MessageType.extend("SAR_ClientRequest")
SARShared.MessageType_ServerAutoRunStatus = Netplay.MessageType.extend("SAR_ServerAutoRunStatus")
SARShared.MessageType_ServerClientIdleState = Netplay.MessageType.extend("SAR_ServerClientIdleState")
SARShared.MessageType_ServerResponse = Netplay.MessageType.extend("SAR_ServerResponse")
SARShared.MessageType_ServerPrompt = Netplay.MessageType.extend("SAR_ServerPrompt")
SARShared.MessageType_ServerVote = Netplay.MessageType.extend("SAR_ServerVote")

--- @deprecated unused?
SARShared.RoomAttribute_ServerAutoRun = Netplay.RoomAttribute.extend("SAR_ServerAutoRun")

--- @class SAR.ClientRequest
SARShared.ClientRequest = Enum.protocol({
	Yes = 1,
	No = 2,
	Restart = Enum.entry(3, {
		vote = SARSharedVote.VoteType.Restart,
	}),
	Start = Enum.entry(4, {
		vote = SARSharedVote.VoteType.Start,
	}),
	Kick = Enum.entry(5, {
		vote = SARSharedVote.VoteType.Kick,
	}),
	Spectate = Enum.entry(6, {
		vote = SARSharedVote.VoteType.Spectate,
	}),
})

--- Server response to client request.
--- @class SAR.ServerResponse
SARShared.ServerResponse = Enum.protocol({
	Accepted = 0,
	Rejected = Enum.entry(1, {
		textKey = "SAR.response.rejected",
		isError = true,
	}),
	VoteDisallowed = Enum.entry(2, {
		textKey = "SAR.response.voteDisallowed",
		isError = true,
	}),
	VoteAlready = Enum.entry(3, {
		textKey = "SAR.response.voteAlready",
		isError = true,
	}),
	VoteOngoing = Enum.entry(4, {
		textKey = "SAR.response.voteOngoing",
		isError = true,
	}),
	VoteOutgoing = Enum.entry(5, {
		textKey = "SAR.response.voteOutgoing",
		isError = true,
	}),
	VoteUnparticipant = Enum.entry(6, {
		textKey = "SAR.response.voteUnparticipant",
		isError = true,
	}),
})

--- @class SAR.ServerPrompt
SARShared.ServerPrompt = Enum.protocol({
	Reset = -1,
	Custom = 0,
	VoteInitiatedBy = Enum.entry(1, {
		textKey = "SAR.prompt.voteInitiatedBy",
	}),
	CanceledByInitiator = Enum.entry(2, {
		textKey = "SAR.prompt.canceledByInitiator",
	}),
})

local checkActivitySelectorFire = OrderedSelector.new(event.SAR_checkActivity, {
	"multiplayerOnly",
}).fire

event.SAR_checkActivity.add("disableInSingleplayer", "multiplayerOnly", function(ev)
	if ev.active and SinglePlayer.isActive() then
		ev.active = false
	end
end)

function SARShared.isActive()
	local ev = { active = true }
	checkActivitySelectorFire(ev)
	return not not ev.active
end

function SARShared.newTransferHash()
	return math_random(2 ^ 31 - 1)
end

return SARShared
