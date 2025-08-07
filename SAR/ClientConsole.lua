local SARClientCommandCheckPlayerID = require("SAR.ClientCommandCheckPlayerID")
local SARClientCommandKick = require("SAR.ClientCommandKick")
local SARClientCommandHelp = require("SAR.ClientCommandHelp")
local SARClientCommandRequests = require("SAR.ClientCommandRequests")
local SARClientConsole = {}
local SARShared = require("SAR.Shared")
local SARUtilities = require("SAR.Utilities")

local Action = require("necro.game.system.Action")
local Chat = require("necro.client.Chat")
local CurrentLevel = require("necro.game.level.CurrentLevel")
local Enum = require("system.utils.Enum")
local EnumSelector = require("system.events.EnumSelector")
local GFX = require("system.gfx.GFX")
local GameClient = require("necro.client.GameClient")
local GameInput = require("necro.client.Input")
local GameServer = require("necro.server.GameServer")
local GameState = require("necro.client.GameState")
local GameWindow = require("necro.config.GameWindow")
local HUD = require("necro.render.hud.HUD")
local IndicatorHUD = require("necro.render.hud.IndicatorHUD")
local Input = require("system.game.Input")
local LocalCoop = require("necro.client.LocalCoop")
local Menu = require("necro.menu.Menu")
local MultiInstance = require("necro.client.MultiInstance")
local Netplay = require("necro.network.Netplay")
local OrderedSelector = require("system.events.OrderedSelector")
local PlayerList = require("necro.client.PlayerList")
local Render = require("necro.render.Render")
local Room = require("necro.client.Room")
local ServerSocket = require("necro.server.ServerSocket")
local Settings = require("necro.config.Settings")
local SettingsStorage = require("necro.config.SettingsStorage")
local SinglePlayer = require("necro.client.SinglePlayer")
local Spectator = require("necro.game.character.Spectator")
local StringUtilities = require("system.utils.StringUtilities")
local TextPool = require("necro.config.i18n.TextPool")
local Theme = require("necro.config.Theme")
local Tick = require("necro.cycles.Tick")
local UI = require("necro.render.UI")
local Utilities = require("system.utils.Utilities")

SARClientConsole.OutputType = Enum.immutable({
	System = 1,
	Warn = 2,
	Error = 3,
})

local previousTickOutputType

function SARClientConsole.output(text, outputType)
	outputType = tonumber(outputType) or SARClientConsole.OutputType.System
	previousTickOutputType = math.max(previousTickOutputType or 0, outputType)

	local color
	if outputType == SARClientConsole.OutputType.System then
		color = Theme.getSystemMessageColor()
	elseif outputType == SARClientConsole.OutputType.Warn then
		color = Theme.Color.STATUS_WARNING
	elseif outputType == SARClientConsole.OutputType.Error then
		color = Theme.getErrorMessageColor()
	end

	Chat.addMessage({
		SAR_output = outputType,
		text = tostring(text),
		color = color,
	})
end

event.tick.add("commandOutputSound", "sound", function()
	if previousTickOutputType then
		if previousTickOutputType == SARClientConsole.OutputType.System then
			-- Sound.playUI()
		elseif previousTickOutputType == SARClientConsole.OutputType.Warn then
			-- Sound.playUI()
		elseif previousTickOutputType == SARClientConsole.OutputType.Error then
			-- Sound.playUI()
		end

		previousTickOutputType = nil
	end
end)

local clientCommandCount = 0
local clientCommands = {}

function SARClientConsole.getCommands()
	return Utilities.deepCopy(clientCommands), clientCommandCount
end

function SARClientConsole.getCommandsRawTable()
	return clientCommands
end

function SARClientConsole.setCommands(commands)
	clientCommands = commands

	clientCommandCount = 0
	for _ in pairs(commands) do
		clientCommandCount = clientCommandCount + 1
	end
end

local clientCommandSelectorFire = EnumSelector.new(event.SAR_clientCommand).fire

do
	local data = Chat.Prompt.data[Chat.Prompt.CHAT]
	if type(data.SAR_func) == "function" then
		data.func = data.SAR_func
	end

	local func = data.func
	data.SAR_func = func

	local function tryProcessCommand(message)
		local prefix = SettingsStorage.get("mod.SAR.client.commandPrefix")
		if #prefix == 0 or not StringUtilities.startsWith(message, prefix) then
			return false
		end

		local cmd, args = message:sub(#prefix + 1):match("^([^%s]+)%s*(.*)$")
		local ev = {
			cmd = cmd,
			args = args,
			prefix = prefix,
		}
		clientCommandSelectorFire(ev, cmd)

		if not ev.success then
			local didYouMean = StringUtilities.didYouMean(tostring(cmd), Utilities.getKeyList(clientCommands))
			local good = didYouMean:match("Did you mean (.+)?")
			local text = ("Unknown command '%s', did you mean '%s'?"):format(cmd, good)

			SARClientConsole.output(text, SARClientConsole.OutputType.Error)
		end

		return not ev.suppressed
	end

	data.func = function(message)
		if not tryProcessCommand(message) then
			func(message)
		end
	end
end

function SARClientConsole.suppressChatboxOverriding(newOutputHandler)
	SARClientConsole.suppressChatboxOverriding = SARUtilities.emptyFunction

	local data = Chat.Prompt.data[Chat.Prompt.CHAT]
	if type(data.SAR_func) == "function" then
		data.func = data.SAR_func
		data.SAR_func = false
	end

	local old = SARClientConsole.output
	SARClientConsole.output = newOutputHandler
	return old
end

event.SAR_clientServerResponse.add("output", { sequence = 1 }, function(ev)
	local data = SARShared.ServerResponse.data[ev.responseType]
	if data then
		local text = type(data.textKey) == "string" and TextPool.get(data.textKey) or data.text
		if type(text) == "string" then
			SARClientConsole.output(text, data.isError and SARClientConsole.OutputType.Error or nil)
		end
	end
end)

local function registerCommandInternal(command)
	event.SAR_clientCommand.add(command.key, command.key, function(ev)
		if ev.success == nil and command.func(command, ev.args) ~= false then
			ev.success = true
		end
	end)
end

for _, command in ipairs({
	SARClientCommandCheckPlayerID.rawTable,
	SARClientCommandHelp.rawTable,
	-- SARClientCommandKick.rawTable,
	SARClientCommandRequests.No,
	SARClientCommandRequests.Restart,
	SARClientCommandRequests.Start,
	SARClientCommandRequests.Yes,
}) do
	clientCommands[command.key] = command
	registerCommandInternal(command)
end

--- @param key string
--- @param args string?
--- @param name string
--- @param desc string?
--- @param func fun(data: table, args: string): boolean?
function SARClientConsole.registerCommand(key, args, name, desc, func)
	clientCommands[key] = {
		key = key,
		args = args,
		name = name,
		desc = desc,
		func = func,
	}

	registerCommandInternal(clientCommands[key])
end

return SARClientConsole
