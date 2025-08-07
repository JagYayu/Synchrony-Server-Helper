local SARClient = require("SAR.Client")
local SARClientMiscMenu = require("SAR.ClientMiscMenu")
local SARClientVote = require("SAR.ClientVote")
local SARClientRequestMenu = {}
local SARClientSettings = require("SAR.ClientSettings")
local SARShared = require("SAR.Shared")
local SARSharedVote = require("SAR.SharedVote")

local PlayerList = require("necro.client.PlayerList")
local SettingsMenu = require("necro.menu.settings.SettingsMenu")
local SettingsStorage = require("necro.config.SettingsStorage")
local TextPool = require("necro.config.i18n.TextPool")
local Menu = require("necro.menu.Menu")

local function sendRequest(requestType, params)
	return SARClient.sendRequest(requestType, params, error)
end

event.menu.add("addQuickVote", {
	key = "pause",
	sequence = 1,
}, function(ev)
	if not SARShared.isActive() or PlayerList.isHost() then
		return
	end

	if SARClientVote.getAll() and SettingsStorage.get("mod.SAR.client.quickVoteMenu") then
		local i = 4

		table.insert(ev.menu.entries, i, {
			label = "Vote > Yes <",
			action = function()
				sendRequest(SARShared.ClientRequest.Yes)
			end,
		})

		table.insert(ev.menu.entries, i + 1, {
			label = "Vote > No <",
			action = function()
				sendRequest(SARShared.ClientRequest.No)
			end,
		})
	end
end)

event.SAR_clientVoteChanged.add("updatePauseMenu", "menu", function()
	local menu = Menu.getCurrent()
	if menu and menu.name == "pause" then
		Menu.update()
	end
end)

SARClientRequestMenu.Root = "SAR_Request"

event.menu.add("addRequestMenu", {
	key = "networkMultiplayer",
	sequence = 1,
}, function(ev)
	if not SARShared.isActive() or PlayerList.isHost() then
		return
	end

	if
		SARClientSettings.RequestMenu.ShowAlways
		or (SARClientSettings.RequestMenu.Show and SARClient.isServerAutoRunning())
	then
		table.insert(ev.menu.entries, 4, {
			label = TextPool.get("SAR.menu.request") or "Client request",
			action = function()
				Menu.open(SARClientRequestMenu.Root)
			end,
		})
	end
end)

SARClientRequestMenu.Prepare = "SAR_RequestPrepare"

event.menu.add("requestRoot", SARClientRequestMenu.Root, function(ev)
	ev.menu = {
		entries = {},
		label = "Request",
	}
	local entries = ev.menu.entries

	local function addEntry(requestType, subEntries, func)
		local label = ""
		do
			local data = SARShared.ClientRequest.data[requestType]
			data = type(data) == "table" and SARSharedVote.VoteType.data[data.vote]
			if type(data) == "table" and type(data.textKey) == "string" then
				label = TextPool.get(data.textKey)
			end
		end

		entries[#entries + 1] = {
			label = label,
			action = function()
				Menu.open(SARClientRequestMenu.Prepare, {
					requestType = requestType,
					label = label,
					entries = subEntries,
					func = func,
				})
			end,
		}
	end

	addEntry(SARShared.ClientRequest.Restart)

	addEntry(SARShared.ClientRequest.Start, {
		"mod.SAR.requestMenu.gameMode",
		"mod.SAR.requestMenu.gameModeSeed",
		"mod.SAR.requestMenu.gameModeZone",
		"mod.SAR.requestMenu.gameModeIndex",
	}, function(params, valueGetter)
		local mode = valueGetter(1)
		params[SARSharedVote.ParamsKey.Mode] = mode

		local data = SARClientSettings.RequestMenuGameModes.data[mode] or {}

		if data.seed then
			local seed = valueGetter(2)
			if type(seed) == "string" and #seed > 0 then
				params[SARSharedVote.ParamsKey.Seed] = seed
			end
		end

		if data.zone then
			local zone = valueGetter(3)
			if zone then
				params[SARSharedVote.ParamsKey.Zone] = zone
			end
		end

		if data.index then
			local index = valueGetter(4)
			if index then
				params[SARSharedVote.ParamsKey.Index] = index
			end
		end
	end)

	local function entryActionChoosePlayer()
		Menu.open(SARClientMiscMenu.MultiplayerList, {
			action = function(playerID)
				SettingsStorage.set("mod.SAR.requestMenu.playerID", playerID)
				Menu.close()
			end,
		})
	end

	addEntry(SARShared.ClientRequest.Kick, {
		{
			label = "Choose player",
			action = entryActionChoosePlayer,
		},
		"mod.SAR.requestMenu.playerID",
	}, function(params, valueGetter)
		local playerID = tonumber(valueGetter(2))
		if playerID then
			params[SARSharedVote.ParamsKey.PlayerID] = playerID
		end
	end)

	entries[#entries + 1] = { height = 0 }

	entries[#entries + 1] = {
		label = "Back",
		action = function()
			Menu.closeNamed(SARClientRequestMenu.Root)
		end,
	}
end)

event.menu.add("requestPrepare", SARClientRequestMenu.Prepare, function(ev)
	local args = type(ev.arg) == "table" and ev.arg or {}
	ev.menu = {
		entries = {},
		label = tostring(args.label),
	}

	if not args.requestType then
		return
	end

	local entries = ev.menu.entries

	if type(args.entries) == "table" then
		for _, entry in ipairs(args.entries) do
			if type(entry) == "string" then
				entries[#entries + 1] = SettingsMenu.createEntry(entry)
			elseif type(entry) == "function" then
				entries[#entries + 1] = entry()
			elseif type(entry) == "table" then
				entries[#entries + 1] = entry
			end
		end
	end

	entries[#entries + 1] = SettingsMenu.createEntry("mod.SAR.requestMenu.reason")
	entries[#entries + 1] = SettingsMenu.createEntry("mod.SAR.requestMenu.customReason")

	entries[#entries + 1] = { height = 0 }

	entries[#entries + 1] = {
		label = "Send",
		action = function()
			local reason = SettingsStorage.get("mod.SAR.requestMenu.reason")
			local customReason = SettingsStorage.get("mod.SAR.requestMenu.customReason")
			if reason == SARSharedVote.VoteReason.None and #customReason > 0 then
				reason = customReason
			end

			local requestParams = {
				[SARSharedVote.ParamsKey.Reason] = reason,
			}
			if args.func then
				args.func(requestParams, function(index)
					local entry = args.entries[index]
					return type(entry) == "string" and SettingsStorage.get(entry) or nil
				end)
			end

			sendRequest(args.requestType, requestParams)
			Menu.closeAll()
		end,
	}

	entries[#entries + 1] = {
		label = "Back",
		action = function()
			Menu.closeNamed(SARClientRequestMenu.Prepare)
		end,
	}
end)

return SARClientRequestMenu
