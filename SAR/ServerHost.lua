local SARClient = require("SAR.Client")
local SARServerHost = {}
local SARServerVote = require("SAR.ServerVote")
local SARShared = require("SAR.Shared")
local SARSharedVote = require("SAR.SharedVote")

local Action = require("necro.game.system.Action")
local EnumSelector = require("system.events.EnumSelector")
local GameInput = require("necro.client.Input")
local GameSession = require("necro.client.GameSession")
local LocalCoop = require("necro.client.LocalCoop")
local SettingsStorage = require("necro.config.SettingsStorage")
local Spectator = require("necro.game.character.Spectator")
local WeeklyChallenge = require("necro.game.data.modifier.WeeklyChallenge")
local Utilities = require("system.utils.Utilities")

SARServerHost.isServerOwner = require("necro.server.GameServer").isOpen

event.SAR_serverCheckHostIdling.add("resultFromClient", "client", function(ev)
	if ev.result == nil then
		ev.result = SARClient.isIdling()
	end
end)

event.SAR_serverCheckHostIdling.add("spectating", "spectate", function(ev)
	if ev.result ~= nil and not SettingsStorage.get("mod.SAR.server.idleIgnoreSpectate") then
		for _, playerID in ipairs(LocalCoop.getLocalPlayerIDs()) do
			if not Spectator.isSpectating(playerID) then
				ev.result = nil

				break
			end
		end
	end
end)

event.SAR_serverAutoRunningBegin.add("spectateLocalPlayers", "spectate", function()
	if not SettingsStorage.get("mod.SAR.server.takeover") then
		local args = { SAR_tag = true }

		for _, playerID in ipairs(LocalCoop.getLocalPlayerIDs()) do
			GameInput.add(Action.System.SPECTATE, playerID, args)
		end
	end
end)

event.SAR_serverVoteApply.add("restart", SARSharedVote.VoteType.Restart, function(ev)
	GameSession.restart()
end)

local serverStartGameSessionSelectorFire = EnumSelector.new(event.SAR_serverStartGameSession).fire

event.SAR_serverStartGameSession.add("allZones", "AllZones", function(ev)
	ev.options = {
		modeID = GameSession.Mode.AllZones,
	}
end)

event.SAR_serverStartGameSession.add("lobby", "Lobby", function(ev)
	ev.options = {
		lobby = true,
		modeID = GameSession.Mode.Lobby,
	}
end)

event.SAR_serverStartGameSession.add("singleZone", "SingleZone", function(ev)
	ev.options = {
		modeID = GameSession.Mode.SingleZone,
		zone = tonumber(ev.vote.params[SARSharedVote.ParamsKey.Zone]) or 1,
	}
end)

event.SAR_serverStartGameSession.add("weeklyChallenge", "WeeklyChallenge", function(ev)
	local index = tonumber(ev.vote.params[SARSharedVote.ParamsKey.Index]) or 1

	-- TODO not available right now :(

	WeeklyChallenge.updateMetadata(true)
	if WeeklyChallenge.isReady(index) then
		WeeklyChallenge.start(index)
	elseif not WeeklyChallenge.isDownloaded(index) then
		WeeklyChallenge.download(index)
	else
	end

	ev.suppressed = true
end)

event.SAR_serverVoteApply.add("start", SARSharedVote.VoteType.Start, function(ev)
	local params = type(ev.vote.params) == "table" and ev.vote.params or nil
	if params then
		serverStartGameSessionSelectorFire(ev, ev.vote.params[SARSharedVote.ParamsKey.Mode])

		if ev.suppressed then
			return
		end
	end

	ev.options = type(ev.options) == "table" and ev.options or {}
	if params and type(params[SARSharedVote.ParamsKey.Custom]) == "table" then
		Utilities.mergeTables(ev.options, params[SARSharedVote.ParamsKey.Custom])
	end

	GameSession.start(ev.options)
end)

event.gameStateReset.add("dismissSessionVote", "runSummary", function(ev)
	if SARShared.isActive() and SARServerHost.isServerOwner() then
		for _, vote in ipairs(SARServerVote.getAll()) do
			if vote.type == SARSharedVote.VoteType.Start or vote.type == SARSharedVote.VoteType.Restart then
				SARServerVote.endVote(vote)
			end
		end
	end
end)

return SARServerHost
