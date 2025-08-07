local SARClientVote = {}
local SARShared = require("SAR.Shared")
local SARSharedVote = require("SAR.SharedVote")
local SARUtilities = require("SAR.Utilities")

local ModEvent = require("necro.event.ModEvent")
local OrderedSelector = require("system.events.OrderedSelector")
local SortedList = require("system.utils.SortedList")
local Utilities = require("system.utils.Utilities")

--- @type SAR.Vote[]
ClientVotesSnapshot = {}

function SARClientVote.getAll()
	return ClientVotesSnapshot
end

function SARClientVote.setAll(votes)
	for _, vote in ipairs(votes) do
		if not SARSharedVote.isValidVoteTable(vote) then
			error("Invalid vote table", 2)
		end
	end

	ClientVotesSnapshot = votes
end

local clientVoteChangedSelectorFire = OrderedSelector.new(event.SAR_clientVoteChanged, {
	"menu",
	"cache",
}).fire

ClientAdvancedVoteRemoveHashes = {}

local function tryRemoveVote(hash, enqueue)
	local vote = SARUtilities.arrayRemoveIf(ClientVotesSnapshot, SARSharedVote.voteHashEquals, hash)
	if vote then
		clientVoteChangedSelectorFire({
			old = vote,
			new = hash,
		})
	elseif enqueue then
		ClientAdvancedVoteRemoveHashes[#ClientAdvancedVoteRemoveHashes + 1] = hash
	end

	return vote
end

event.clientMessage.add("receiveServerVoteSnapshot", SARShared.MessageType_ServerVote, function(arg)
	if type(arg) == "number" then
		tryRemoveVote(arg, true)
	elseif type(arg) == "table" and SARSharedVote.isValidVoteTable(arg) then
		local vote, voteIndex = SARUtilities.arrayFindIf(ClientVotesSnapshot, SARSharedVote.voteHashEquals, arg.hash)
		if vote then
			local old = vote
			ClientVotesSnapshot[voteIndex] = arg
			clientVoteChangedSelectorFire({
				old = old,
				new = arg,
			})
		else
			SortedList.insertOrdered(ClientVotesSnapshot, arg, SARSharedVote.compareVote)
			clientVoteChangedSelectorFire({
				old = nil,
				new = arg,
			})
		end
	end
end)

local warnClientAdvancedVoteRemoveHashes

event.tick.add("clientVotesSnapshotProcess", "networkServer", function()
	Utilities.removeIfArg(ClientAdvancedVoteRemoveHashes, tryRemoveVote, false)

	if not warnClientAdvancedVoteRemoveHashes and #ClientAdvancedVoteRemoveHashes > 9 then
		warnClientAdvancedVoteRemoveHashes = true
		log.warn("Too many advanced vote remove pendings: %d", #warnClientAdvancedVoteRemoveHashes)

		table.remove(ClientAdvancedVoteRemoveHashes, 9)
	end
end)

local function releaseVotesSnapshot()
	ClientVotesSnapshot = {}
end

event.clientDisconnect.add("releaseVotesSnapshot", "reset", releaseVotesSnapshot)

ModEvent.addUnloadHandler(releaseVotesSnapshot)

return SARClientVote
