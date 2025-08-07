--- @class SAR.Vote
--- @field time number
--- @field type SAR.VoteType
--- @field params table?
--- @field hash integer
--- @field initiator integer
--- @field participators table<integer, false | { [1]: boolean, [2]: number }>
--- @field positives integer
--- @field negatives integer
--- @field expiredTime number

--- @class SAR.SharedVote
local SARSharedVote = {}

local Enum = require("system.utils.Enum")
local TextPool = require("necro.config.i18n.TextPool")

local type = type

--- @class SAR.VoteReason
SARSharedVote.VoteReason = Enum.sequence({
	None = Enum.entry(0, {
		textKey = "SAR.voteReason.none",
	}),
	FalseInformation = Enum.data({
		textKey = "settings.modLoader.io.reportReason.value.falseInformation",
	}),
	IllegalContent = Enum.data({
		textKey = "settings.modLoader.io.reportReason.value.illegalContent",
	}),
	NotWorking = Enum.data({
		textKey = "settings.modLoader.io.reportReason.value.notWorking",
	}),
	RudeContent = Enum.data({
		textKey = "settings.modLoader.io.reportReason.value.rudeContent",
	}),
	StolenContent = Enum.data({
		textKey = "settings.modLoader.io.reportReason.value.stolenContent",
	}),
})

--- @class SAR.VoteType
--- [data fields]
--- textKey: string
--- hidden: boolean @Hidden from `Edit allowed votes` menu.
SARSharedVote.VoteType = Enum.protocol({
	None = Enum.entry(0, {
		hidden = true,
		textKey = "SAR.vote.none",
	}),
	Shutdown = Enum.entry(1, {
		textKey = "SAR.vote.shutdown",
	}),
	Restart = Enum.entry(2, {
		textKey = "SAR.vote.restart",
	}),
	Start = Enum.entry(3, {
		textKey = "SAR.vote.start",
	}),
	Kick = Enum.entry(4, {
		textKey = "SAR.vote.kick",
	}),
	Spectate = Enum.entry(5, {
		textKey = "SAR.vote.spectate",
	}),
	OverrideSetting = Enum.entry(6, {
		textKey = "SAR.vote.overrideSetting",
	}),
})

--- @class SARSharedVote.ParamsKey
SARSharedVote.ParamsKey = Enum.sequence({
	Reason = Enum.data({}),
	Mode = Enum.data({ name = "mode" }),
	Seed = Enum.data({ name = "seed" }),
	Zone = Enum.data({ name = "zone" }),
	Index = Enum.data({ name = "index" }),
	Name = Enum.data({ name = "name" }),
	PlayerID = Enum.data({ name = "playerID" }),
	Custom = Enum.data({ name = "custom" }),
})

--- @param voteReason SAR.VoteReason
function SARSharedVote.getReason(voteReason)
	return TextPool.get(voteReason)
end

function SARSharedVote.getReasonFromVote(vote)
	local params = vote.params
	if type(params) == "table" then
		local reason = params[SARSharedVote.ParamsKey.Reason]
		local data = SARSharedVote.VoteReason.data[reason]
		if type(data) == "table" and next(data) ~= nil then
			return TextPool.get(tostring(data.textKey)) or tostring(SARSharedVote.VoteReason.prettyNames[reason])
		else
			return tostring(reason)
		end
	else
		return TextPool.get(tostring(SARSharedVote.Reason.data[SARSharedVote.Reason.None].textKey))
	end
end

--- @param vote SAR.Vote | table
--- @return boolean
function SARSharedVote.isValidVoteTable(vote)
	return type(vote.time) == "number"
		and type(vote.type) == "number"
		and (vote.params == nil or type(vote.params) == "table")
		and type(vote.hash) == "number"
		and type(vote.initiator) == "number"
		and type(vote.participators) == "table"
		and type(vote.positives) == "number"
		and type(vote.negatives) == "number"
		and type(vote.expiredTime) == "number"
end

--- @param l SAR.Vote
--- @param r SAR.Vote
--- @return boolean
function SARSharedVote.compareVote(l, r)
	if l.time ~= r.time then
		return l.time < r.time
	else
		return l.hash < r.hash
	end
end

--- @param vote SAR.Vote
--- @param voteHash number
--- @return boolean
function SARSharedVote.voteHashEquals(vote, voteHash)
	return vote.hash == voteHash
end

return SARSharedVote
