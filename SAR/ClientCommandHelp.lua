local ClientCommandHelp = {
	key = "help",
	args = "<page_or_command>",
	name = "SAR.cmd.name.help",
	desc = "SAR.cmd.desc.help",
}

local SettingsStorage = require("necro.config.SettingsStorage")
local StringUtilities = require("system.utils.StringUtilities")
local TextPool = require("necro.config.i18n.TextPool")
local Theme = require("necro.config.Theme")
local Utilities = require("system.utils.Utilities")

local function helpText(command, index)
	local desc = TextPool.get(command.desc) or tostring(TextPool.get("SAR.cmd.desc"))
	if index then
		return ("%d. %s: %s"):format(index, command.key, desc)
	else
		return ("%s %s: %s"):format(command.key, command.args, desc)
	end
end

function ClientCommandHelp.func(_, args)
	local page
	if #args == 0 then
		page = 1
	else
		page = tonumber(args)
	end

	local clientCommands, clientCommandCount
	if type(args.commandCount) == "number" and type(args.commands) == "table" then
		clientCommandCount = args.commandCount
		clientCommands = args.commands
	else
		clientCommands, clientCommandCount = require("SAR.ClientConsole").getCommands()
	end
	local output = type(args.output) == "function" and args.output or require("SAR.ClientConsole").output

	if page then
		local entriesPerPage = Utilities.clamp(1, SettingsStorage.get("chat.history.size") - 1, 10)
		page = Utilities.clamp(1, page, math.ceil(clientCommandCount / entriesPerPage))

		local index = 1
		for _, command in Utilities.sortedPairs(clientCommands) do
			local commandPage = math.ceil(index / entriesPerPage)
			if commandPage > page then
				break
			end

			if commandPage == page then
				output(helpText(command, index))
			end

			index = index + 1
		end
	else
		local command = clientCommands[args]
		if command then
			output(helpText(command))
		else
			local didYouMean = StringUtilities.didYouMean(args, Utilities.getKeyList(clientCommands))
			local good = didYouMean:match("Did you mean (.+)?")
			local text = ("Unknown command key '%s', did you mean '%s'?"):format(args, good)

			output(text)
		end
	end
end

ClientCommandHelp.rawTable = ClientCommandHelp

return ClientCommandHelp
