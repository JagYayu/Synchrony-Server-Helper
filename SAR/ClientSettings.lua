local SARClient = require("SAR.Client")
local SARClientSettings = {}
local SARSharedVote = require("SAR.SharedVote")

local SARUtilities = require("SAR.Utilities")

local Enum = require("system.utils.Enum")
local GameSession = require("necro.client.GameSession")
local Settings = require("necro.config.Settings")

SettingClient = Settings.user.group({
	autoRegister = true,
	id = "client",
	name = "Client",
})

Settings.user.string({
	autoRegister = true,
	id = "client.commandPrefix",
	name = "Command prefix",
	order = 1,
	desc = "Change the prefix of command, will disable command if string is empty.",
	default = "/",
})

SARClientSettings.VoteUI = SARUtilities.enumSequenceLocalized({
	{ "Never", "SAR.menu.voteUI.never" },
	{ "Participated", "SAR.menu.voteUI.participated" },
	{ "NotVoted", "SAR.menu.voteUI.unvoted" },
	{ "Always", "SAR.menu.voteUI.always" },
})

Settings.user.enum({
	autoRegister = true,
	id = "client.voteUI",
	name = "Show vote UI",
	order = 2,
	enum = SARClientSettings.VoteUI,
	default = SARClientSettings.VoteUI.Always,
})

SARClientSettings.RequestMenu = SARUtilities.enumSequenceLocalized({
	{ "Hide", "SAR.menu.request.hide" },
	{ "Show", "SAR.menu.request.show" },
	{ "ShowAlways", "SAR.menu.request.showAlways" },
})

Settings.user.enum({
	autoRegister = true,
	id = "client.requestMenu",
	name = "Request menu",
	desc = "Can be found in 'Pause menu > Multiplayer > Request menu'",
	order = 3,
	visibility = Settings.Visibility.ADVANCED,
	enum = SARClientSettings.RequestMenu,
	default = SARClientSettings.RequestMenu.Show,
})

Settings.user.bool({
	autoRegister = true,
	id = "client.quickVoteMenu",
	name = "Quick vote menu",
	desc = "Available on non-pc platforms by default. Will add two vote options in pause menu.",
	order = 4,
	visibility = Settings.Visibility.ADVANCED,
	default = false,
})

SARClientSettings.MessageLevel = SARUtilities.enumSequenceLocalized({
	{ "Info", "SAR.menu.messageLevel.info", SARClient.OutputType.System },
	{ "Warn", "SAR.menu.messageLevel.warn", SARClient.OutputType.Warn },
	{ "Error", "SAR.menu.messageLevel.error", SARClient.OutputType.Error },
})

Settings.user.enum({
	autoRegister = true,
	id = "client.serverResponse",
	name = "Display server response",
	order = 5,
	enum = SARClientSettings.MessageLevel,
	default = SARClientSettings.MessageLevel.System,
})

Settings.user.enum({
	autoRegister = true,
	id = "client.serverPrompt",
	name = "Display server prompt",
	order = 6,
	enum = SARClientSettings.MessageLevel,
	default = SARClientSettings.MessageLevel.System,
})

-- temporarily settings

SettingRequestMenuReason = Settings.user.enum({
	id = "requestMenu.reason",
	name = "Reason",
	visibility = Settings.Visibility.HIDDEN,
	transient = true,
	cloud = Settings.Cloud.OFF,
	association = Settings.Association,
	enum = SARSharedVote.VoteReason,
	default = SARSharedVote.VoteReason.None,
})

SettingRequestMenuCustomReason = Settings.user.string({
	id = "requestMenu.customReason",
	name = "Custom reason",
	visibility = Settings.Visibility.HIDDEN,
	transient = true,
	cloud = Settings.Cloud.OFF,
	association = Settings.Association,
	default = "",
	enableIf = function()
		return not SettingRequestMenuReason or SettingRequestMenuReason == SARSharedVote.VoteReason.None
	end,
	setter = function(value)
		if #value > 0 then
			SettingRequestMenuReason = SARSharedVote.VoteReason.None
		end
	end,
})

SARClientSettings.RequestMenuGameModes = Enum.string({
	AllZones = "AllZones",
	AllZonesSeeded = Enum.entry("AllZonesSeeded", {
		seed = true,
	}),
	Lobby = "Lobby",
	SingleZone = Enum.entry("SingleZone", {
		zone = true,
	}),
	Training = "Training",
	Tutorial = "Tutorial",
	WeeklyChallenge = Enum.entry("WeeklyChallenge", {
		index = true,
	}),
})

SettingRequestMenuGameMode = Settings.user.enum({
	id = "requestMenu.gameMode",
	"Game mode",
	visibility = Settings.Visibility.HIDDEN,
	transient = true,
	cloud = Settings.Cloud.OFF,
	association = Settings.Association,
	enum = SARClientSettings.RequestMenuGameModes,
	default = SARClientSettings.RequestMenuGameModes.Lobby,
})

Settings.user.string({
	autoRegister = true,
	id = "requestMenu.gameModeSeed",
	name = "Seed",
	visibility = Settings.Visibility.HIDDEN,
	transient = true,
	cloud = Settings.Cloud.OFF,
	association = Settings.Association,
	default = "",
	enableIf = function()
		return SettingRequestMenuGameMode == SARClientSettings.RequestMenuGameModes.AllZonesSeeded
	end,
})

Settings.user.number({
	autoRegister = true,
	id = "requestMenu.gameModeZone",
	name = "Zone",
	visibility = Settings.Visibility.HIDDEN,
	transient = true,
	cloud = Settings.Cloud.OFF,
	association = Settings.Association,
	default = 1,
	minimum = 1,
	editAsString = true,
	enableIf = function()
		return SettingRequestMenuGameMode == SARClientSettings.RequestMenuGameModes.SingleZone
	end,
})

Settings.user.number({
	autoRegister = true,
	id = "requestMenu.gameModeIndex",
	name = "Index",
	visibility = Settings.Visibility.HIDDEN,
	transient = true,
	cloud = Settings.Cloud.OFF,
	association = Settings.Association,
	default = 1,
	minimum = 1,
	editAsString = true,
	enableIf = function()
		return SettingRequestMenuGameMode == SARClientSettings.RequestMenuGameModes.WeeklyChallenge
	end,
})

Settings.user.number({
	autoRegister = true,
	id = "requestMenu.playerID",
	name = "Player ID",
	visibility = Settings.Visibility.HIDDEN,
	transient = true,
	cloud = Settings.Cloud.OFF,
	association = Settings.Association,
	default = 1,
	minimum = 1,
	editAsString = true,
})

return SARClientSettings
