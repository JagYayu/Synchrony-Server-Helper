local SARUtilities = {}

local Enum = require("system.utils.Enum")
local RenderTimestep = require("necro.render.RenderTimestep")
local TextPool = require("necro.config.i18n.TextPool")
local Utilities = require("system.utils.Utilities")

function SARUtilities.arrayFindIf(tbl, equals, ...)
	for index, value in ipairs(tbl) do
		if equals(value, ...) then
			return value, index
		end
	end

	return nil, 0
end

function SARUtilities.arrayRemoveIf(tbl, equals, ...)
	for index, value in ipairs(tbl) do
		if equals(value, ...) then
			table.remove(tbl, index)
			return value, index
		end
	end

	return nil, 0
end

function SARUtilities.countFields(tbl)
	local count = 0
	for _ in pairs(tbl) do
		count = count + 1
	end
	return count
end

function SARUtilities.emptyFunction() end

SARUtilities.emptyTable = setmetatable({}, { __newindex = SARUtilities.emptyFunction })

--- Internal use, only work for `Settings`.
function SARUtilities.enumSequenceLocalized(texts)
	local tbl = {}

	do
		local value = 0
		for _, entry in ipairs(texts) do
			value = value + 1
			tbl[entry[1]] = entry[3] or value
		end
	end

	local enum = Enum.sequence(tbl)

	local fallbackNames = Utilities.arrayCopy(enum.prettyNames)
	Utilities.clearTable(enum.prettyNames)
	setmetatable(enum.prettyNames, {
		__index = function(_, k)
			local entry = texts[k]
			if entry and type(entry[2]) == "string" then
				local name = TextPool.get(entry[2])
				if name then
					return name
				end
			end

			local v = enum.indices[k]
			if v and fallbackNames[v] then
				return tostring(fallbackNames[v])
			end

			return ""
		end,
	})

	return enum
end

function SARUtilities.lerpFixed(a, b, f)
	f = 1 - f ^ RenderTimestep.getDeltaTime()
	return Utilities.lerp(a, b, f * f)
end

function SARUtilities.settingFormatSeconds(value)
	return value .. "s"
end

return SARUtilities
