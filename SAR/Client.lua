local SARClient = {}
local SARClientConsole = require("SAR.ClientConsole")
local SARShared = require("SAR.Shared")

local Config = require("necro.config.Config")
local EnumSelector = require("system.events.EnumSelector")
local GameClient = require("necro.client.GameClient")
local Input = require("system.game.Input")
local LocalCoop = require("necro.client.LocalCoop")
local ModEvent = require("necro.event.ModEvent")
local NetClock = require("necro.client.NetClock")
local Netplay = require("necro.network.Netplay")
local OrderedSelector = require("system.events.OrderedSelector")
local SettingsStorage = require("necro.config.SettingsStorage")
local Spectator = require("necro.game.character.Spectator")
local Timer = require "system.utils.Timer"

ClientServerAutoRunStatus = {
	time = -1,
	value = 0,
}

function SARClient.isServerAutoRunning()
	return ClientServerAutoRunStatus.value
end

event.clientMessage.add("serverAutoRunStatus", SARShared.MessageType_ServerAutoRunStatus, function(status)
	if type(status) == "table" then
		local time = tonumber(status[2])
		if time and time >= ClientServerAutoRunStatus.time then
			ClientServerAutoRunStatus.time = time
			ClientServerAutoRunStatus.value = status[1]
		end
	end
end)

SARClient.OutputType = SARClientConsole.OutputType

function SARClient.output(...)
	return SARClientConsole.output(...)
end

ClientIdleState = {
	value = false,
	timestamp = 0,
}

--- @return boolean?
function SARClient.isIdling()
	if SARShared.isActive() then
		return ClientIdleState.value
	end
end

--- @param value boolean
--- @param timestamp number
function SARClient.setIdleState(value, timestamp)
	ClientIdleState.value = not not value
	ClientIdleState.timestamp = tonumber(timestamp) or ClientIdleState.timestamp
end

event.clientMessage.add("clientIdleState", SARShared.MessageType_ServerClientIdleState, function(state)
	if type(state) == "table" then
		local value = state[1]
		local timestamp = tonumber(state[2])
		if timestamp then
			ClientIdleState.value = not not value
			ClientIdleState.timestamp = timestamp
		end
	end
end)

local clientCheckIdlingSelectorFire = OrderedSelector.new(event.SAR_clientCheckIdling, {
	"input",
	"mouse",
	"default",
	"spectate",
}).fire

event.SAR_clientCheckIdling.add("input", "input", function(ev)
	if ev.result == nil and Input.anyKeyPressed() then
		ev.result = false
	end
end)

if Config.osDesktop then
	local previousMousePosition = { 0, 0 }

	event.SAR_clientCheckIdling.add("mouse", "mouse", function(ev)
		if previousMousePosition and ev.result == nil then
			local x = math.floor(Input.mouseX())
			local y = math.floor(Input.mouseY())
			if previousMousePosition[1] ~= x or previousMousePosition[2] ~= y then
				previousMousePosition[1] = x
				previousMousePosition[2] = y

				ev.result = false
			end
		end
	end)
end

event.SAR_clientCheckIdling.add("default", "default", function(ev)
	if ev.result == nil then
		ev.result = true
	end
end)

event.SAR_clientCheckIdling.add("spectating", "spectate", function(ev)
	if ev.result ~= nil and not SettingsStorage.get("mod.SAR.server.idleIgnoreSpectate") then
		for _, playerID in ipairs(LocalCoop.getLocalPlayerIDs()) do
			if not Spectator.isSpectating(playerID) then
				ev.result = nil

				break
			end
		end
	end
end)

event.tick.add("clientSendLatestInputTimestamp", "networkClient", function()
	local ev = {}
	clientCheckIdlingSelectorFire(ev)
	if not not ev.result then
		return
	end

	GameClient.sendUnreliable(SARShared.MessageType_ClientLatestInputTimestamp, NetClock.getTime())
end)

--- @class SAR.ClientOngoingRequest
--- @field type SAR.ClientRequest
--- @field hash integer
--- @field params any?
--- @type SAR.ClientOngoingRequest?
ClientOngoingRequest = nil

function SARClient.getOngoingRequest()
	return ClientOngoingRequest
end

function SARClient.setOngoingRequest(clientRequest)
	ClientOngoingRequest = clientRequest
end

local function defaultSendRequestOnFail(text)
	SARClient.output(text, SARClient.OutputType.Error)
end

local clientRequestValidationSelectorFire =
	EnumSelector.new(event.SAR_clientRequestValidation, SARShared.ClientRequest).fire

function SARClient.sendRequest(requestType, params, onInvalidHandler)
	onInvalidHandler = onInvalidHandler or defaultSendRequestOnFail

	if SARShared.ClientRequest.data[requestType] == nil then
		return onInvalidHandler("Invalid request type.") -- TODO localization
	elseif ClientOngoingRequest then
		return onInvalidHandler("Has an ongoing request, waiting for server response.")
	elseif not SARClient.isServerAutoRunning() then
		return onInvalidHandler("Server is currently not auto running.")
	else
		local ev = {
			requestType = requestType,
			params = params,
			onFailHandler = onInvalidHandler,
		}
		clientRequestValidationSelectorFire(ev, requestType)

		if ev.fail then
			return onInvalidHandler(tostring(ev.fail))
		end
	end

	local transferHash = SARShared.newTransferHash()

	ClientOngoingRequest = {
		type = requestType,
		hash = transferHash,
		params = params,
	}

	GameClient.sendReliable(SARShared.MessageType_ClientRequest, {
		requestType,
		transferHash,
		params,
	}, Netplay.Channel.RESOURCES)
end

local clientServerResponseSelectorFire = EnumSelector.new(event.SAR_clientServerResponse, SARShared.ServerResponse).fire

local function handleServerResponse(responseType, transferHash, params)
	if
		not ClientOngoingRequest
		or ClientOngoingRequest.hash ~= transferHash
		or not SARShared.ServerResponse.indices[responseType]
	then
		return
	end

	local ev = {
		responseType = responseType,
		request = ClientOngoingRequest,
		params = params,
	}
	clientServerResponseSelectorFire(ev, responseType)

	if not ev.preserve then
		ClientOngoingRequest = nil
	end
end

event.clientMessage.add("handleServerResponse", SARShared.MessageType_ServerResponse, function(message)
	handleServerResponse(message[1], message[2], message[3])
end)

local function releaseOngoingRequest()
	ClientOngoingRequest = nil
end

event.clientDisconnect.add("releaseOngoingRequest", "reset", releaseOngoingRequest)

ModEvent.addUnloadHandler(releaseOngoingRequest)

return SARClient
