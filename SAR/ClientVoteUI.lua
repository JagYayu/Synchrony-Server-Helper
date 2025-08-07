local SARClient = require("SAR.Client")
local SARClientSettings = require("SAR.ClientSettings")
local SARClientVoteUI = {}
local SARClientVote = require("SAR.ClientVote")
local SARShared = require("SAR.Shared")
local SARSharedVote = require("SAR.SharedVote")
local SARUtilities = require("SAR.Utilities")

local Color = require("system.utils.Color")
local Config = require("necro.config.Config")
local EnumSelector = require("system.events.EnumSelector")
local GFX = require("system.gfx.GFX")
local HUD = require("necro.render.hud.HUD")
local Input = require("system.game.Input")
local LocalCoop = require("necro.client.LocalCoop")
local NetClock = require("necro.client.NetClock")
local PlayerList = require("necro.client.PlayerList")
local Rectangle = require("system.utils.Rectangle")
local Render = require("necro.render.Render")
local RenderTimestep = require("necro.render.RenderTimestep")
local SettingsStorage = require("necro.config.SettingsStorage")
local TextFormat = require("necro.config.i18n.TextFormat")
local TextPool = require("necro.config.i18n.TextPool")
local Theme = require("necro.config.Theme")
local UI = require("necro.render.UI")
local Utilities = require("system.utils.Utilities")

SARClientVoteUI.ColorUnknown = Color.rgb(180, 100, 100)
SARClientVoteUI.ColorLocal = Color.rgb(180, 200, 250)
SARClientVoteUI.ColorOther = Color.rgb(200, 200, 180)

local function getColoredPlayerName(playerID)
	local name
	local color

	if not PlayerList.isValidPlayerID(playerID) then
		name = "???"
		color = Theme.getErrorNameColor()
	else
		name = PlayerList.getName(playerID)

		if not PlayerList.isConnected(playerID) then
			color = SARClientVoteUI.ColorUnknown
		elseif LocalCoop.isLocal(playerID) then
			color = SARClientVoteUI.ColorOther
		else
			color = SARClientVoteUI.ColorLocal
		end
	end

	return TextFormat.color(name, color)
end

local voteUIArgsSet = setmetatable({}, { __mode = "k" })

event.SAR_clientVoteChanged.add("updateVoteUIVisual", "cache", function(ev)
	for args in pairs(voteUIArgsSet) do
		args.visualVote = Utilities.deepCopy(ev.old)
	end
end)

function SARClientVoteUI.newArgs()
	local args
	args = {
		displayFactor = 0,
		displayExtraLifetime = 0,
		playerVoteListVisualEntries = {},
		buttonYes = nil,
		buttonNo = nil,
		visualVote = nil,

		getVisualVote = function()
			if not args.visualVote then
				args.visualVote = {
					type = SARSharedVote.VoteType.None,
					hash = 0,
					initiator = 0,
					negatives = 0,
					positives = 0,
					participators = {},
					expiredTime = 0,
				}
			end

			return args.visualVote
		end,
	}

	voteUIArgsSet[args] = true
	return args
end

VoteUIArgs = SARClientVoteUI.newArgs()

local function shouldDisplayVoteUI(vote, args)
	local settingVoteUI = SettingsStorage.get("mod.SAR.client.voteUI")
	if settingVoteUI == SARClientSettings.VoteUI.Always then
		args.displayExtraLifetime = 1
		return true
	elseif settingVoteUI == SARClientSettings.VoteUI.Participated then
		if vote.participators[PlayerList.getLocalPlayerID()] ~= nil then
			args.displayExtraLifetime = 1
			return true
		end
	elseif settingVoteUI == SARClientSettings.VoteUI.NotVoted then
		if vote.participators[PlayerList.getLocalPlayerID()] == false then
			args.displayExtraLifetime = 1
			return true
		end
	end

	if args.displayExtraLifetime > 0 then
		args.displayExtraLifetime = args.displayExtraLifetime - (RenderTimestep.getDeltaTime() / 2.5)

		return true
	else
		return false
	end
end

local voteUIPrettyRequestTextSelectorFire =
	EnumSelector.new(event.SAR_voteUIPrettyRequestText, SARSharedVote.VoteType).fire

event.SAR_voteUIPrettyRequestText.add("kick", SARSharedVote.VoteType.Kick, function(ev)
	if type(ev.vote.params) == "table" then
		ev.text = ("%s %s"):format(ev.text, getColoredPlayerName(ev.vote.params[SARSharedVote.ParamsKey.PlayerID]))
	end
end)

local function parseInitiateText(vote)
	local text = TextPool.get("SAR.cui.initiate")
	if text then
		pcall(function()
			text = text:format(getColoredPlayerName(vote.initiator))
		end)

		return text
	end
end

local function parseRequestText(vote)
	local text = TextPool.get("SAR.cui.request")
	if text then
		local data = SARSharedVote.VoteType.data[vote.type]
		local defaultText = type(data.textKey) == "string" and TextPool.get(data.textKey)
			or SARSharedVote.VoteType.prettyNames[vote.type]

		local ev = {
			vote = vote,
			text = defaultText,
		}
		voteUIPrettyRequestTextSelectorFire(ev, vote.type)

		pcall(function()
			text = text:format(ev.text)
		end)

		return text
	end
end

local function parseParametersText(vote)
	local text = TextPool.get("SAR.cui.parameters")
	if text then
		local tblText
		if vote.params then
			pcall(function()
				local params = Utilities.deepCopy(vote.params)
				for _, keyValue in ipairs(SARSharedVote.ParamsKey.valueList) do
					local data = SARSharedVote.ParamsKey.data[keyValue]
					if data then
						if data.name ~= nil then
							params[data.name] = params[keyValue]
						end
						params[keyValue] = nil
					end
				end

				params = Utilities.inspect(params)
				if params:find("\n") then
					tblText = params
					text = text:format("")
				else
					text = text:format(params)
				end
			end)
		else
			pcall(function()
				text = text:format(TextPool.get("SAR.cui.none"))
			end)
		end

		return text, tblText
	end
end

local function parseReasonText(vote)
	local text = TextPool.get("SAR.cui.reason")
	if text then
		pcall(function()
			text = text:format(SARSharedVote.getReasonFromVote(vote))
		end)

		return text
	end
end

local function parseTimeRemainText(vote)
	local text = TextPool.get("SAR.cui.timeRemain")
	if text then
		pcall(function()
			local remaining = vote.expiredTime - NetClock.getTime()
			text = text:format(remaining)
		end)

		return text
	end
end

local function parseVoteRateText(vote)
	local totalCount = 0
	local votedCount = 0
	for _, voted in pairs(vote.participators) do
		totalCount = totalCount + 1
		votedCount = votedCount + (voted and 1 or 0)
	end

	return ("%d / %d"):format(votedCount, totalCount)
end

function SARClientVoteUI.draw(vote, args)
	if vote and shouldDisplayVoteUI(vote, args) then
		if args.displayFactor < 1 then
			args.displayFactor = SARUtilities.lerpFixed(args.displayFactor, 1, 1e-16)
		end
	else
		if args.displayFactor > 0 then
			args.displayFactor = SARUtilities.lerpFixed(args.displayFactor, 0, 1e-14)
		end
	end

	if args.displayFactor <= 1e-15 then
		if next(args.playerVoteListVisualEntries) ~= nil then
			args.playerVoteListVisualEntries = {}
		end
		args.buttonYes = nil
		args.buttonNo = nil

		return
	end

	vote = vote or args.getVisualVote()

	local buffer = Render.getBuffer(Render.Buffer.UI_HUD)
	local scale = HUD.getScaleFactor()
	local margins = HUD.getOverscanMargins()
	local frameW = 280
	local frameH = 360
	local frameX = margins.left
	local frameY = GFX.getHeight() - (margins.bottom + frameH) * args.displayFactor

	local paddingCommon = 16 * scale
	local paddingTop = 24 * scale
	local marginLine = 8 * scale

	local contentW = frameW - paddingCommon * 2
	local contentX = frameX + paddingCommon
	local contentY = frameY + paddingTop

	do
		local function drawLine(text, extraArgs)
			local rect = UI.drawText(Utilities.mergeTables({
				buffer = buffer,
				font = UI.Font.MEDIUM,
				text = tostring(text),
				x = contentX,
				y = contentY,
				z = 1,
				wordWrap = true,
				maxWidth = contentW,
				maxHeight = UI.Font.MEDIUM.size * 2,
			}, extraArgs or SARUtilities.emptyTable))

			contentY = contentY + rect.height + marginLine

			return rect
		end

		drawLine(parseInitiateText(vote))

		drawLine(parseRequestText(vote))

		do
			local text, tblText = parseParametersText(vote)
			local rect = drawLine(text)

			if tblText then
				local tblRect = UI.drawText({
					buffer = buffer,
					font = UI.Font.MONO_SMALL,
					text = tblText,
					x = contentX + rect.width,
					y = contentY - rect.height - marginLine,
					z = 1,
					maxWidth = contentW - rect.width,
					maxHeight = UI.Font.MEDIUM.size * 3,
				})

				local extraHeight = tblRect.height - rect.height
				if extraHeight > 0 then
					contentY = contentY + extraHeight
				end
			end
		end

		drawLine(parseReasonText(vote))

		drawLine(parseTimeRemainText(vote))

		contentY = contentY + paddingCommon * 0.5

		drawLine(parseVoteRateText(vote), {
			x = contentX + contentW * 0.5,
			alignX = 0.5,
		})
	end

	do
		local rect1 = UI.drawText({
			buffer = buffer,
			font = UI.Font.MEDIUM,
			text = ("%s: %d"):format(TextPool.get("SAR.cui.vote.yes"), vote.positives),
			x = contentX + contentW * 0.25,
			y = contentY,
			z = 1,
			alignX = 0.5,
			maxWidth = contentW,
			fillColor = Color.darken(Color.GREEN, 0.8),
		})

		local rect2 = UI.drawText({
			buffer = buffer,
			font = UI.Font.MEDIUM,
			text = ("%s: %d"):format(TextPool.get("SAR.cui.vote.no"), vote.negatives),
			x = contentX + contentW * 0.75,
			y = contentY,
			z = 1,
			alignX = 0.5,
			maxWidth = contentW,
			fillColor = Color.darken(Color.RED, 0.8),
		})

		contentY = contentY + math.max(rect1.height, rect2.height) + marginLine
	end

	do
		local positiveEntries = {}
		local negativeEntries = {}
		for playerID, state in pairs(vote.participators) do
			if state then
				if state[1] then
					positiveEntries[#positiveEntries + 1] = { playerID, state[2] }
				else
					negativeEntries[#negativeEntries + 1] = { playerID, state[2] }
				end
			end
		end

		local function compareEntry(l, r)
			if l[2] ~= r[2] then
				return l[2] > r[2]
			else
				return l[1] < r[1]
			end
		end
		table.sort(positiveEntries, compareEntry)
		table.sort(negativeEntries, compareEntry)

		local padding = UI.Font.MEDIUM.size * 0.5
		local height = frameY + frameH - contentY - paddingCommon

		local function drawList(entries, alignX)
			for index, entry in ipairs(entries) do
				local playerID = entry[1]

				local entryHeight = (index - 1) * UI.Font.MEDIUM.size + index * padding
				local opacity = entryHeight > height and 0 or 1
				local yFactor = entryHeight / height

				local visual = args.playerVoteListVisualEntries[playerID]
				if not args.playerVoteListVisualEntries[playerID] then
					visual = {
						opacity = 0,
						yFactor = yFactor,
					}
					args.playerVoteListVisualEntries[playerID] = visual
				end
				visual.opacity = SARUtilities.lerpFixed(visual.opacity, opacity, 1e-13)
				visual.yFactor = SARUtilities.lerpFixed(visual.yFactor, yFactor, 1e-11)

				UI.drawText({
					buffer = buffer,
					font = UI.Font.MEDIUM,
					text = getColoredPlayerName(playerID),
					x = contentX + contentW * alignX,
					y = contentY + height * visual.yFactor,
					alignX = 0.5,
					maxWidth = contentW * 0.5 - padding,
					z = 2,
					opacity = visual.opacity,
				})
			end
		end

		drawList(positiveEntries, 0.25)
		drawList(negativeEntries, 0.75)
	end

	if (Config.osDesktop or Config.osTouchscreen) and not vote.participators[PlayerList.getLocalPlayerID()] then
		local buttonSize = 48

		local function drawButton(button, alignX, texture)
			button = button or { 0, 0, buttonSize, buttonSize }
			button[1] = contentX + contentW * alignX - buttonSize * 0.5
			button[2] = frameY + frameH - paddingCommon * 2 - buttonSize

			buffer.draw({
				texture = texture,
				rect = button,
				z = 3,
				color = not button.hover and Color.gray(0.75),
			})

			return button
		end

		args.buttonYes = drawButton(args.buttonYes, 0.25, "mods/SAR/gfx/ui_button_yes.png")
		args.buttonNo = drawButton(args.buttonNo, 0.75, "mods/SAR/gfx/ui_button_no.png")
	end

	buffer.draw({
		texture = "mods/SAR/gfx/ui_scan.png",
		rect = {
			contentX,
			contentY - paddingCommon * 0.5,
			contentW * 0.5,
			frameY + frameH - contentY,
		},
		z = 1,
		color = Color.GREEN,
	})

	buffer.draw({
		texture = "mods/SAR/gfx/ui_scan.png",
		rect = {
			contentX + contentW * 0.5,
			contentY - paddingCommon * 0.5,
			contentW * 0.5,
			frameY + frameH - contentY,
		},
		z = 1,
		color = Color.RED,
	})

	UI.drawMenuFrame({
		buffer = buffer,
		rect = { frameX, frameY, frameW, frameH },
		backgroundColor = Color.fade(Color.BLACK, 0.75),
		plain = true,
		headerGap = UI.drawText({
			buffer = buffer,
			text = "Vote",
			font = UI.Font.LARGE,
			x = frameX + frameW * 0.5,
			y = frameY,
			alignX = 0.5,
			backgroundColor = Color.TRANSPARENT,
			z = 1,
		}).width + UI.Font.LARGE.size,
	})
end

event.renderUI.add("renderVoteUI", {
	order = "chat",
	sequence = 1,
}, function()
	SARClientVoteUI.draw(SARClientVote.getAll()[1], VoteUIArgs)
end)

local function handleVoteUIButton(button, callback, ...)
	if not button then
		return
	end

	if Config.osDesktop then
		local x = Input.mouseX()
		local y = Input.mouseY()

		button.hover = Rectangle.contains(button, x, y)
		if button.hover and Input.mousePress(1) then
			callback(...)
		end
	elseif Config.osTouchscreen then
	end
end

event.tick.add("handleVoteUIButtons", "input", function()
	for args in pairs(voteUIArgsSet) do
		handleVoteUIButton(args.buttonYes, SARClient.sendRequest, SARShared.ClientRequest.Yes)
		handleVoteUIButton(args.buttonNo, SARClient.sendRequest, SARShared.ClientRequest.No)
	end
end)

return SARClientVoteUI
