local SARServerVote = {}
local SARShared = require("SAR.Shared")
local SARSharedVote = require("SAR.SharedVote")

local EnumSelector = require("system.events.EnumSelector")
local ModEvent = require("necro.event.ModEvent")
local Netplay = require("necro.network.Netplay")
local ServerClock = require("necro.server.ServerClock")
local ServerLocalCoop = require("necro.server.ServerLocalCoop")
local ServerPlayerList = require("necro.server.ServerPlayerList")
local ServerSocket = require("necro.server.ServerSocket")
local SettingsStorage = require("necro.config.SettingsStorage")
local SortedList = require("system.utils.SortedList")
local Utilities = require("system.utils.Utilities")

--- @param voteType SAR.VoteType
--- @return boolean
function SARServerVote.isAllowed(voteType)
	return not not Utilities.arrayFind(SettingsStorage.get("mod.SAR.server.votes.allowedList"), voteType)
end

--- @type SAR.Vote[]
ServerOngoingVotes = {}

function SARServerVote.getAll()
	return ServerOngoingVotes
end

--- @type table<SAR.Vote, true>
ServerBroadcastVotes = setmetatable({}, { __mode = "k" })

--- @param vote SAR.Vote
--- @param setOrRemove boolean
function SARServerVote.broadcast(vote, setOrRemove)
	ServerBroadcastVotes[vote] = not not setOrRemove
end

local serverVoteApplySelectorFire = EnumSelector.new(event.SAR_serverVoteApply, SARSharedVote.VoteType).fire

event.SAR_serverVoteApply.add("shutdown", SARSharedVote.VoteType.Shutdown, function(_)
	ServerSocket.close()
end)

event.SAR_serverVoteApply.add("kick", SARSharedVote.VoteType.Kick, function(ev)
	local playerID = ev.vote.params[SARSharedVote.ParamsKey.PlayerID]
	if playerID then
		ServerPlayerList.kick(playerID, SARSharedVote.getReason(ev.vote.params[SARSharedVote.ParamsKey.Reason]))
	end
end)

local serverVoteCancelSelectorFire = EnumSelector.new(event.SAR_serverVoteCancel, SARSharedVote.VoteType).fire

local function isAllVoted(vote)
	for _, value in pairs(vote.participators) do
		if not value then
			return false
		end
	end

	return true
end

local function isEnded(vote)
	return ServerClock.getTime() >= vote.expiredTime or isAllVoted(vote)
end

local function handleOngoingVote(vote)
	if not isEnded(vote) then
		return
	end

	local ev = {
		vote = vote,
	}

	local percentage = vote.positives / (vote.positives + vote.negatives)
	local nan = 0 / 0
	if percentage ~= nan and percentage >= SettingsStorage.get("mod.SAR.server.votePercent") then
		serverVoteApplySelectorFire(ev, vote.type)
	else
		serverVoteCancelSelectorFire(ev, vote.type)
	end

	SARServerVote.endVote(vote)
end

local function handleVotesBroadcasting()
	for vote, value in pairs(ServerBroadcastVotes) do
		--- transfer vote table to set vote from client.
		--- transfer vote hash to remove vote from client.
		local arg = value and vote or vote.hash

		ServerSocket.sendReliable(
			SARShared.MessageType_ServerVote,
			arg,
			ServerPlayerList.allPlayers(),
			Netplay.Channel.RESOURCES
		)

		ServerBroadcastVotes[vote] = nil
	end
end

event.serverTick.add("serverOngoingVote", {
	order = "socket",
	sequence = 1,
}, function()
	if SARShared.isActive() then
		for _, vote in ipairs(ServerOngoingVotes) do
			handleOngoingVote(vote)
		end

		handleVotesBroadcasting()
	end
end)

local serverBeginVoteSelectorFire = EnumSelector.new(event.SAR_serverBeginVote, SARSharedVote.VoteType).fire

--- @param voteType SAR.VoteType
--- @param initiator integer
--- @param params table?
function SARServerVote.begin(voteType, initiator, params)
	if params ~= nil and type(params) ~= "table" then
		params = { params }
	end

	local participators = {}
	for _, playerID in ipairs(ServerPlayerList.allPlayers()) do
		if not ServerLocalCoop.getParentPlayer(playerID) then
			participators[playerID] = false
		end
	end

	local time = ServerClock.getTime()

	participators[initiator] = { true, time }

	local vote = {
		time = time,
		type = voteType,
		hash = SARShared.newTransferHash(),
		initiator = tonumber(initiator),
		params = params,
		participators = participators,
		positives = 1,
		negatives = 0,
		expiredTime = time + SettingsStorage.get("mod.SAR.server.voteTime"),
	}
	assert(SARSharedVote.isValidVoteTable(vote))

	local ev = {
		vote = vote,
	}
	serverBeginVoteSelectorFire(ev, voteType)

	SARServerVote.broadcast(vote, true)
	SortedList.insertOrdered(ServerOngoingVotes, vote, SARSharedVote.compareVote)

	return ev
end

local serverEndVoteSelectorFire = EnumSelector.new(event.SAR_serverEndVote, SARSharedVote.VoteType).fire

--- @return table
function SARServerVote.endVote(vote)
	local ev = {
		vote = vote,
	}
	serverEndVoteSelectorFire(ev, vote.type)

	SARServerVote.broadcast(vote, false)
	SortedList.removeOrdered(ServerOngoingVotes, vote, SARSharedVote.compareVote)

	return ev
end

event.SAR_serverClientRequest.add("voteTypeNotAllowed", { sequence = -1 }, function(ev)
	if not ev.responseType and ev.voteType and not SARServerVote.isAllowed(ev.voteType) then
		ev.responseType = SARShared.ServerResponse.VoteDisallowed
	end
end)

event.SAR_serverClientRequest.add("yes", SARShared.ClientRequest.Yes, function(ev)
	if ev.responseType then
		return
	end

	local vote = ServerOngoingVotes[1]

	if vote then
		local state = vote.participators[ev.playerID]
		if state == nil then
			ev.responseType = SARShared.ServerResponse.VoteUnparticipant
		elseif state then
			ev.responseType = SARShared.ServerResponse.VoteAlready
		else
			vote.positives = vote.positives + 1
			vote.participators[ev.playerID] = { true, ServerClock.getTime() }
			SARServerVote.broadcast(vote, true)

			ev.responseType = SARShared.ServerResponse.Accepted
		end
	else
		ev.responseType = SARShared.ServerResponse.VoteOutgoing
	end
end)

event.SAR_serverClientRequest.add("no", SARShared.ClientRequest.No, function(ev)
	if ev.responseType then
		return
	end

	local vote = ServerOngoingVotes[1]

	if vote then
		local state = vote.participators[ev.playerID]
		if state == nil then
			ev.responseType = SARShared.ServerResponse.VoteUnparticipant
		elseif state then
			ev.responseType = SARShared.ServerResponse.VoteAlready
		elseif vote.initiator == ev.playerID then
			SARServerVote.endVote(vote)

			ev.prompt = {
				type = SARShared.ServerPrompt.CanceledByInitiator,
				args = { ServerPlayerList.getName(vote.initiator) },
			}

			ev.responseType = SARShared.ServerResponse.Accepted
		else
			vote.negatives = vote.negatives + 1
			vote.participators[ev.playerID] = { false, ServerClock.getTime() }
			SARServerVote.broadcast(vote, true)

			ev.responseType = SARShared.ServerResponse.Accepted
		end
	else
		ev.responseType = SARShared.ServerResponse.VoteOutgoing
	end
end)

event.SAR_serverClientRequest.add("voteRequest", { sequence = 1 }, function(ev)
	if ev.responseType then
		return
	end

	local vote = ServerOngoingVotes[1]

	if vote then
		ev.responseType = SARShared.ServerResponse.VoteOngoing
	elseif SARSharedVote.VoteType.indices[ev.voteType] then
		SARServerVote.begin(ev.voteType, ev.playerID, ev.requestParams)

		ev.responseType = SARShared.ServerResponse.Accepted
	else
		ev.responseType = SARShared.ServerResponse.Rejected
	end
end)

event.serverLogIn.add("sendVotes", {
	order = "chat",
	sequence = 1,
}, function(ev)
	for _, vote in ipairs(ServerOngoingVotes) do
		ServerSocket.sendReliable(SARShared.MessageType_ServerVote, vote, ev.playerID, Netplay.Channel.RESOURCES)
	end
end)

local function releaseOngoingVotes()
	for _, vote in ipairs(ServerOngoingVotes) do
		SARServerVote.endVote(vote)
	end

	ServerOngoingVotes = {}
end

event.SAR_serverAutoRunningEnd.add("endVotes", "endVote", releaseOngoingVotes)

ModEvent.addUnloadHandler(releaseOngoingVotes)

return SARServerVote
