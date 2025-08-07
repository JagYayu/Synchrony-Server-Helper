local ClientCommandKick = {
	key = "kick",
	args = "<player_id> [reason]",
	name = "SAR.cmd.name.kick",
	desc = "SAR.cmd.desc.kick",
}

local SettingsStorage = require("necro.config.SettingsStorage")
local StringUtilities = require("system.utils.StringUtilities")
local TextPool = require("necro.config.i18n.TextPool")
local Theme = require("necro.config.Theme")
local Utilities = require("system.utils.Utilities")

function ClientCommandKick.func(_, args) end

ClientCommandKick.rawTable = ClientCommandKick

return ClientCommandKick
