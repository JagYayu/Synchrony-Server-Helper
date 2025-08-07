local SARShared = require("SAR.Shared")
local SARClient = require("SAR.Client")
local SARClientCommandRequests = {}
local SARClientCommands = require("SAR.ClientConsole")
local SARSharedVote = require("SAR.SharedVote")

local GameSession = require("necro.client.GameSession")
local JSON = require("system.utils.serial.JSON")

local function generateImplement(key, args, request)
	local func

	if type(request) == "function" then
		func = function(data, args_1)
			local result = { request(data, args_1) }
			if result[1] ~= nil then
				SARClient.sendRequest(result[1], result[2])
			end
		end
	elseif type(request) == "number" then
		func = function()
			SARClient.sendRequest(request)
		end
	else
		error()
	end

	return {
		key = key,
		args = args,
		name = "SAR.cmd.name." .. key,
		desc = "SAR.cmd.desc." .. key,
		func = func,
	}
end

SARClientCommandRequests.Yes = generateImplement("yes", nil, SARShared.ClientRequest.Yes)

SARClientCommandRequests.No = generateImplement("no", nil, SARShared.ClientRequest.No)

SARClientCommandRequests.Restart = generateImplement("restart", nil, SARShared.ClientRequest.Restart)

local function startSessionRequest(params)
	if not GameSession.Mode.indices[params[SARSharedVote.ParamsKey.Mode]] then
		local msg = ("Invalid mode '%s'"):format(params[SARSharedVote.ParamsKey.Mode])
		SARClientCommands.output(msg, SARClientCommands.OutputType.Error)

		return
	end

	return SARShared.ClientRequest.Start, params
end

SARClientCommandRequests.Start = generateImplement("start", "<mode> [seed] [json_extras]", function(_, args)
	local mode, seed, extras = args:match("(.-)%s+(.-)%s+(.+)")
	if not mode then
		mode, seed = args:match("(.-)%s+(.+)")
	end
	if not mode then
		mode = args
	end

	if extras then
		local success
		success, extras = pcall(JSON.decode, extras)
		if not success then
			return
		end

		extras[SARSharedVote.ParamsKey.Mode] = mode
		extras[SARSharedVote.ParamsKey.Seed] = seed
	else
		extras = {
			[SARSharedVote.ParamsKey.Mode] = mode,
			[SARSharedVote.ParamsKey.Seed] = seed,
		}
	end

	return startSessionRequest(extras)
end)

SARClientCommandRequests.Lobby = generateImplement("lobby", nil, function(_, _)
	return startSessionRequest({ [SARSharedVote.ParamsKey.Mode] = GameSession.Mode.Lobby })
end)

SARClientCommandRequests.AllZones = generateImplement("allzones", "[seed]", function(_, args)
	return startSessionRequest({
		[SARSharedVote.ParamsKey.Mode] = GameSession.Mode.AllZones,
		[SARSharedVote.ParamsKey.Seed] = #args > 0 and args or nil,
	})
end)

return SARClientCommandRequests
