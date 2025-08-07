local SARSharedVote = require("SAR.SharedVote")
local SARUtilities = require("SAR.Utilities")

local Menu = require("necro.menu.Menu")
local Settings = require("necro.config.Settings")
local SettingsStorage = require("necro.config.SettingsStorage")
local TextFormat = require("necro.config.i18n.TextFormat")
local TextPool = require("necro.config.i18n.TextPool")
local Utilities = require("system.utils.Utilities")

SettingServer = Settings.user.group({
	id = "server",
	name = "Server",
})

SettingServerTakeover = Settings.user.bool({
	id = "server.takeover",
	name = "Takeover immediately",
	desc = "ServerAutoRunner will manage your server.",
	order = 1,
	default = false,
})

SettingServerIdleTime = Settings.user.number({
	id = "server.idleTime",
	name = "Maximum idle time",
	desc = "ServerAutoRunner will manage your server once you're in spectator mode and has no inputs for some time.",
	order = 2,
	default = 60,
	minimum = 0,
	sliderMinimum = 5,
	sliderMaximum = 300,
	step = 5,
	smoothStep = 1,
	format = SARUtilities.settingFormatSeconds,
	enableIf = function()
		return not SettingServerTakeover
	end,
})

SettingServerIdleIgnoreSpectate = Settings.user.bool({
	id = "server.idleIgnoreSpectate",
	name = "Idle time ignore spectating",
	desc = "Change the idle time count condition, increase timer even when you're not in spectator mode.",
	order = 3,
	default = true,
	enableIf = function()
		return not SettingServerTakeover
	end,
})

SettingServerVotes = Settings.user.group({
	id = "server.votes",
	name = "Edit allowed votes",
	order = 4,
})

--- NOT SUPPORT YET
SettingServerVoteMax = Settings.user.number({
	id = "server.voteMax",
	name = "Ongoing votes limit",
	order = 5,
	default = 1,
	visibility = Settings.Visibility.HIDDEN,
	minimum = 1,
	sliderMaximum = 4,
})

SettingServerVotePercent = Settings.user.percent({
	id = "server.votePercent",
	name = "Vote pass minimum percentage",
	order = 6,
	default = 0.67,
})

SettingServerVoteTime = Settings.user.number({
	id = "server.voteTime",
	name = "Vote time duration",
	order = 7,
	default = 30,
	minimum = 0,
	sliderMinimum = 5,
	sliderMaximum = 60,
	step = 5,
	smoothStep = 1,
	format = SARUtilities.settingFormatSeconds,
})

SettingServerVotesDisable = Settings.user.bool({
	id = "server.votes.disable",
	name = "Disallow all votes",
	order = 0,
	default = false,
	setter = Menu.update,
})

local defaultServerVoteAllowedList = {
	SARSharedVote.VoteType.Restart,
	SARSharedVote.VoteType.Start,
	SARSharedVote.VoteType.Kick,
	SARSharedVote.VoteType.Spectate,
	SARSharedVote.VoteType.OverrideSetting,
}

SettingServerVoteAllowedList = Settings.user.table({
	id = "server.votes.allowedList",
	default = defaultServerVoteAllowedList,
})

local function menuEntriesFindEntryWithID(entries, id)
	for index, entry in ipairs(entries) do
		if entry.id == id then
			return entry, index
		end
	end

	return nil, 0
end

event.menu.add("addVoteEntries", {
	order = "settings",
	sequence = 1,
}, function(ev)
	if not (ev.arg and ev.arg.prefix == "mod.SAR.server.votes") then
		return
	end

	local _, index = menuEntriesFindEntryWithID(ev.menu.entries, "mod.SAR.server.votes.disable")
	if index == 0 then
		return
	end

	table.insert(ev.menu.entries, index + 1, { height = 0 })

	local voteAllowedList = SettingsStorage.get("mod.SAR.server.votes.allowedList")

	for i, value in ipairs(SARSharedVote.VoteType.valueList) do
		local data = SARSharedVote.VoteType.data[value]
		if data.hidden then
			goto continue
		end

		local defaultName = SARSharedVote.VoteType.prettyNames[value]
		local allowed = Utilities.arrayFind(voteAllowedList, value)

		local id = "mod.SAR.server.vote.GENERATED_" .. value
		local label = ("%s %s"):format(
			data.textKey and TextPool.get(data.textKey) or defaultName,
			allowed and TextFormat.Symbol.CHECKBOX_ON or TextFormat.Symbol.CHECKBOX_OFF
		)
		local action
		local specialAction

		if not SettingsStorage.get("mod.SAR.server.votes.disable") then
			action = function()
				if not Utilities.arrayRemove(voteAllowedList, value) then
					voteAllowedList[#voteAllowedList + 1] = value
				end
				Menu.update()
			end
			specialAction = function()
				local default = Utilities.arrayFind(defaultServerVoteAllowedList, value)
				if Utilities.arrayFind(voteAllowedList, value) then
					if not default then
						Utilities.arrayRemove(voteAllowedList, value)
					end
				else
					if default then
						voteAllowedList[#voteAllowedList + 1] = value
					end
				end
				Menu.update()
			end
		end

		table.insert(ev.menu.entries, index + i, {
			id = id,
			label = label,
			action = action,
			specialAction = specialAction,
		})

		::continue::
	end
end)
