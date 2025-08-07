local SARServer = {}
local SARShared = require("SAR.Shared")

local EnumSelector = require("system.events.EnumSelector")
local ModEvent = require("necro.event.ModEvent")
local Netplay = require("necro.network.Netplay")
local OrderedSelector = require("system.events.OrderedSelector")
local ServerClock = require("necro.server.ServerClock")
local ServerPlayerList = require("necro.server.ServerPlayerList")
local ServerSocket = require("necro.server.ServerSocket")
local SettingsStorage = require("necro.config.SettingsStorage")
local Tick = require("necro.cycles.Tick")

ServerClientLatestTimestamps = {}

event.serverConnect.add("clientLatestInputTimestamp", "localCoop", function(ev)
	if ev.playerID then
		ServerClientLatestTimestamps[ev.playerID] = 0
	end
end)

event.serverMessage.add("clientLatestInputTimestamp", SARShared.MessageType_ClientLatestInputTimestamp, function(ev)
	local playerID = ev.playerID
	local timestamp = tonumber(ev.message) or 0
	if timestamp > ServerClock.getTime() + 1e-5 then -- timestamp is not supposed to exceed server clock time.
		return
	end

	local latest = tonumber(ServerClientLatestTimestamps[playerID]) or 0
	if timestamp > latest then
		ServerClientLatestTimestamps[playerID] = timestamp
	end
end)

event.serverDisconnect.add("clientLatestInputTimestamp", "playerList", function(ev)
	ServerClientLatestTimestamps[ev.playerID] = nil
end)

--- @type number
ServerHostIdleTime = 0
--- @type boolean
ServerIsAutoRunning = false

function SARServer.isAutoRunning()
	return ServerIsAutoRunning
end

local serverCheckHostIdlingSelectorFire = OrderedSelector.new(event.SAR_serverCheckHostIdling, {
	"client",
	-- unused
	"input",
	"mouse",
	"default",
	"spectate",
}).fire

local function isIdling()
	if SettingsStorage.get("mod.SAR.server.takeover") then
		return true
	end

	local ev = {}
	serverCheckHostIdlingSelectorFire(ev)
	return not not ev.result
end

local function sendAutoRunStatus(value)
	ServerSocket.sendReliable(
		SARShared.MessageType_ServerAutoRunStatus,
		{ value, ServerClock.getTime() },
		ServerPlayerList.allPlayers(),
		Netplay.Channel.CHAT
	)
end

local serverAutoRunningBeginSelectorFire = OrderedSelector.new(event.SAR_serverAutoRunningBegin, {
	"spectate",
}).fire

local function beginAutoRun()
	ServerIsAutoRunning = true
	sendAutoRunStatus(true)
	serverAutoRunningBeginSelectorFire()
end

local serverAutoRunningEndSelectorFire = OrderedSelector.new(event.SAR_serverAutoRunningEnd, {
	"prompt",
	"endVote",
}).fire

local function endAutoRun()
	ServerIsAutoRunning = false
	sendAutoRunStatus(false)
	serverAutoRunningEndSelectorFire()
end

local function handleServerAutoRunningActivity()
	if isIdling() then
		ServerHostIdleTime = ServerHostIdleTime + Tick.getDeltaTime()

		if
			not ServerIsAutoRunning
			and (
				SettingsStorage.get("mod.SAR.server.takeover")
				or ServerHostIdleTime > SettingsStorage.get("mod.SAR.server.idleTime")
			)
		then
			beginAutoRun()
		end
	else
		ServerHostIdleTime = 0

		if ServerIsAutoRunning then
			endAutoRun()
		end
	end
end

event.serverTick.add("serverAutoRunning", {
	order = "socket",
	sequence = 1,
}, function()
	if not SARShared.isActive() then
		return
	end

	handleServerAutoRunningActivity()
end)

local serverClientRequestSelectorFire = EnumSelector.new(event.SAR_serverClientRequest, SARShared.ClientRequest).fire

local function handleClientRequest(playerID, requestType, transferHash, requestParams)
	if type(playerID) ~= "number" then
		return
	elseif
		not ServerIsAutoRunning
		or type(transferHash) ~= "number"
		or not SARShared.ClientRequest.indices[requestType]
	then
		ServerSocket.sendReliable(SARShared.MessageType_ServerResponse, {
			SARShared.ServerResponse.Rejected,
			tonumber(transferHash) or -1,
			nil,
		}, playerID, Netplay.Channel.RESOURCES)

		return
	end

	local requestData = SARShared.ClientRequest.data[requestType]

	local ev = {
		playerID = playerID,
		requestType = requestType,
		transferHash = transferHash,
		requestParams = requestParams,
		voteType = type(requestData) == "table" and requestData.vote or nil,
	}
	serverClientRequestSelectorFire(ev, requestType)

	if type(ev.responseType) ~= "number" then
		log.warn("Bad `ev` result 'responseType': expect number, got %s", type(ev.responseType))
	end

	ServerSocket.sendReliable(SARShared.MessageType_ServerResponse, {
		ev.responseType,
		ev.transferHash,
		ev.responseParams,
	}, playerID, Netplay.Channel.RESOURCES)
end

event.serverMessage.add("handleClientRequest", SARShared.MessageType_ClientRequest, function(ev)
	handleClientRequest(ev.playerID, ev.message[1], ev.message[2], ev.message[3])
end)

ModEvent.addUnloadHandler(function()
	SARServer.endVote()
	endAutoRun()
end)

return SARServer
