local SARTexts = {}

local TextPool = require("necro.config.i18n.TextPool")
local Translation = require("necro.config.i18n.Translation")

SARTexts.Pool = {
	[Translation.Language.ENGLISH] = {
		["cmd.desc"] = "No description given.",
		["cmd.desc.checkpid"] = "Check a player's id, parameter is the index corresponding to player list.",
		["cmd.desc.help"] = "List available commands or check on how to specific command.",
		["cmd.desc.kick"] = "Initiate a vote to kick someone out.",
		["cmd.desc.no"] = "React 'Yes' to current vote.",
		["cmd.desc.yes"] = "React 'Yes' to current vote.",
		["cmd.name"] = "Unknown command",
		["cmd.name.checkpid"] = "Check player id",
		["cmd.name.help"] = "Help",
		["cmd.name.kick"] = "Kick player",
		["cmd.name.no"] = "Vote 'No'",
		["cmd.name.yes"] = "Vote 'Yes'",
		["cui.initiate"] = "%s initiated a vote",
		["cui.none"] = "None",
		["cui.parameters"] = "Params: %s",
		["cui.reason"] = "Reason: %s",
		["cui.request"] = "Request: %s",
		["cui.timeRemain"] = "Remaining: %ds",
		["cui.title"] = "Vote",
		["cui.vote.no"] = "N",
		["cui.vote.yes"] = "Y",
		["indicator"] = "Srv auto run",
		["indicator.idle"] = "Idle",
		["menu.request.hide"] = "Hide",
		["menu.request.reason"] = "Reason",
		["menu.request.send"] = "Send",
		["response.rejected"] = "Request rejected.",
		["response.voteAlready"] = "Request rejected: you've already voted.",
		["response.voteDisallowed"] = "Request rejected: vote type was not allowed.",
		["response.voteOngoing"] = "Request rejected: waiting for current voting to end.",
		["response.voteOutgoing"] = "Request rejected: no voting available currently.",
		["response.voteUnparticipant"] = "Request rejected: you're not participated in voting.",
		["setting.menu.request.show"] = "Show if possible",
		["setting.menu.request.showAlways"] = "Show always",
		["vote.kick"] = "Kick player",
		["vote.restart"] = "Restart game session",
		["vote.shutdown"] = "Shutdown server",
		["vote.spectate"] = "Spectate player",
		["vote.start"] = "Start game session",
		["vote.tutorial"] = "Start tutorial level",
		["vote.weeklyChallenge"] = "Start weekly challenge",
		["voteReason.none"] = "None",
	},
	[Translation.Language.SIMPLIFIED_CHINESE] = {
		["cmd.desc"] = "未提供描述。",
		["cmd.desc.checkpid"] = "查询玩家ID，参数为玩家列表对应序号。",
		["cmd.desc.help"] = "列出可用指令或查询特定指令用法。",
		["cmd.desc.kick"] = "发起踢人投票。",
		["cmd.desc.no"] = "对当前投票选择'否'。",
		["cmd.desc.yes"] = "对当前投票选择'是'。",
		["cmd.name"] = "未知指令",
		["cmd.name.checkpid"] = "查询玩家ID",
		["cmd.name.help"] = "帮助",
		["cmd.name.kick"] = "踢出玩家",
		["cmd.name.no"] = "投票反对",
		["cmd.name.yes"] = "投票赞成",
		["cui.initiate"] = "%s发起了一项投票",
		["cui.none"] = "无",
		["cui.parameters"] = "参数：%s",
		["cui.reason"] = "理由：%s",
		["cui.request"] = "请求：%s",
		["cui.timeRemain"] = "剩余：%d秒",
		["cui.title"] = "投票",
		["cui.vote.no"] = "反对",
		["cui.vote.yes"] = "赞成",
		["indicator"] = "主机自运行",
		["indicator.idle"] = "闲置",
		["menu.request.hide"] = "隐藏",
		["menu.request.reason"] = "理由",
		["menu.request.send"] = "发送",
		["response.rejected"] = "请求被拒绝。",
		["response.voteAlready"] = "请求被拒绝：您已投票。",
		["response.voteDisallowed"] = "请求被拒绝：不允许该投票类型。",
		["response.voteOngoing"] = "请求被拒绝：请等待当前投票结束。",
		["response.voteOutgoing"] = "请求被拒绝：当前无可用投票。",
		["response.voteUnparticipant"] = "请求被拒绝：您未参与投票。",
		["setting.menu.request.show"] = "可能时显示",
		["setting.menu.request.showAlways"] = "始终显示",
		["vote.kick"] = "踢出玩家",
		["vote.restart"] = "重启游戏会话",
		["vote.shutdown"] = "关闭服务器",
		["vote.spectate"] = "观战玩家",
		["vote.start"] = "开始游戏会话",
		["vote.tutorial"] = "开始教程关卡",
		["vote.weeklyChallenge"] = "开始每周挑战",
	},
	[Translation.Language.TRADITIONAL_CHINESE] = {},
}

local textPoolPrefix = "SAR"
TextPool.registerTable(textPoolPrefix, SARTexts.Pool[Translation.Language.ENGLISH])

event.textPoolUpdate.add("localization", "finalize", function(ev)
	local translation = Translation.getSessionTranslation()
	if translation ~= Translation.Language.ENGLISH then
		local data = SARTexts.Pool[translation]
		if data then
			local entries = ev.entries
			local prefix = textPoolPrefix .. "."

			for k, v in pairs(data) do
				entries[prefix .. k] = v
			end
		end
	end
end)

return SARTexts
