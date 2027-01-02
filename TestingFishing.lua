local AUTO_EXEC_URL = "https://raw.githubusercontent.com/OlOlOlBAKA/Utilities/refs/heads/main/TestingFishing.lua"

local function getEnv()
	return (type(getgenv) == "function" and getgenv()) or _G
end

local function getExecFn(name: string)
	local env = getEnv()
	if type(env[name]) == "function" then
		return env[name]
	end
	return nil
end

local env = getEnv()
local runSessionId = tostring(os.clock()) .. "_" .. tostring(math.random(100000, 999999))
local currentJobMarker = tostring(game.JobId)

if env.Executed == true and env.ExecutedJobId == currentJobMarker and currentJobMarker ~= "" then
	warn("[guard] already executed in this job, skipping duplicate run")
	return
end
env.Executed = true
env.ExecutedJobId = currentJobMarker
env.ExecutedSession = runSessionId

local scriptStartClock = os.clock()
local function fmtElapsed(sinceClock: number?): string
	return string.format("%.2fs", math.max(0, os.clock() - (sinceClock or scriptStartClock)))
end
local function formatDuration(totalSec: number): string
	local elapsed = math.max(0, math.floor(tonumber(totalSec) or 0))
	local hours = math.floor(elapsed / 3600)
	local mins = math.floor((elapsed % 3600) / 60)
	local secs = elapsed % 60
	if hours > 0 then
		return string.format("%dh %02dm %02ds", hours, mins, secs)
	end
	return string.format("%dm %02ds", mins, secs)
end
local function formatSessionTime(): string
	local elapsed = math.max(0, os.clock() - scriptStartClock)
	return string.format("%s (%.1fs)", formatDuration(elapsed), elapsed)
end
local function logLoadElapsed(label: string, sinceClock: number?)
	print(string.format("[load timing] %s ready at +%s", label, fmtElapsed(sinceClock)))
end

if not game:IsLoaded() then
	pcall(function()
		game.Loaded:Wait()
	end)
end
logLoadElapsed("game.Loaded")

local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local TextChatService = game:GetService("TextChatService")
local HttpService = game:GetService("HttpService")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
if not player then
	local pStart = os.clock()
	repeat
		task.wait(0.25)
		player = Players.LocalPlayer
	until player ~= nil
	logLoadElapsed("LocalPlayer", pStart)
else
	logLoadElapsed("LocalPlayer (immediate)")
end

local attrSession = "__FishBridgeSession"
local attrEnabled = "__FishBridgeEnabled"
local attrPulse = "__FishBridgePulse"
local attrHold = "__FishBridgeHold"
local attrActive = "__FishBridgeActive"
local attrClickX = "__FishBridgeClickX"
local attrClickY = "__FishBridgeClickY"
local attrSelling = "__FishBridgeSelling"
local attrStartEpoch = "__FishScriptStartEpoch"
local attrAutoExec = "__FishAutoExecEnabled"
local attrAutoSell = "__FishAutoSellEnabled"
local attrBagMaxLimit = "__FishBagMaxLimit"
local attrQueueSync = "__FishQueueSync"
local attrScanReq = "__FishScanNearestReq"
local attrScanSeq = "__FishScanResultSeq"
local attrScanOk = "__FishScanResultOk"
local attrScanSpotId = "__FishScanResultSpotId"
local attrScanX = "__FishScanResultX"
local attrScanY = "__FishScanResultY"
local attrScanZ = "__FishScanResultZ"
local attrScanMsg = "__FishScanResultMsg"
local attrSavedSpots = "__FishSavedSpotsJson"
local attrSelectedSpot = "__FishSelectedSpot"
local attrForceSellReq = "__FishForceSellReq"
local attrWebhookUrl = "__FishBiomeWebhookUrl"
local attrPrivateServerLink = "__FishPrivateServerLink"
local attrWebhookRoleMapJson = "__FishBiomeRoleMapJson"
local attrWebhookDebounce = "__FishBiomeWebhookDebounce"
local attrWebhookPingJson = "__FishBiomePingJson"
local attrWebhookTestReq = "__FishBiomeWebhookTestReq"
local attrStatsLogEnabled = "__FishStatsLogEnabled"
local attrStatsIntervalMin = "__FishStatsIntervalMinutes"
local attrMerchantDetectEnabled = "__FishMerchantDetectEnabled"
local attrMerchantPingJson = "__FishMerchantPingJson"
local attrMerchantRoleMapJson = "__FishMerchantRoleMapJson"
local attrBiomeCurrent = "__FishCurrentBiome"
local attrBiomeSeq = "__FishBiomeSeq"
local attrBiomeScanEnabled = "__FishBiomeScanEnabled"
local attrBiomeScanInterval = "__FishBiomeScanInterval"
local attrBagStatus = "__FishBagStatusText"
local attrCatchStats = "__FishCatchStatsText"
local attrLastActivity = "__FishLastActivityText"

-- Stats & Sell bridge attributes
local attrTotalCaught = "__FishTotalCaught"
local attrTotalFail = "__FishTotalFail"
local attrBiomeCountsJson = "__FishBiomeCountsJson"
local attrStatsSyncSeq = "__FishStatsSyncSeq"
local attrSellEventSeq = "__FishSellEventSeq"
local attrSellEventJson = "__FishSellEventJson"
local attrMerchantEventSeq = "__FishMerchantEventSeq"
local attrMerchantEventTag = "__FishMerchantEventTag"

-- Item / Auto BR & SC attributes
local attrItemBusy = "__FishItemBusy"
local attrItemBrEnabled = "__FishItemBrEnabled"
local attrItemScEnabled = "__FishItemScEnabled"
local attrItemCycleSec = "__FishItemCycleSec"
local attrItemBetweenSec = "__FishItemBetweenSec"
local attrItemAmount = "__FishItemAmount"
local attrItemProtectedBiomesJson = "__FishItemProtectedBiomesJson"
local attrItemTestReq = "__FishItemTestReq"

local AUTO_SPOT_LABEL = "Auto (Saved First)"

local BIOME_LIST = {
	"NORMAL",
	"WINDY",
	"SNOWY",
	"RAINY",
	"SAND STORM",
	"HELL",
	"STARFALL",
	"HEAVEN",
	"LOST FOREST",
	"CORRUPTION",
	"NULL",
	"GLITCHED",
	"DREAMSPACE",
	"CYBERSPACE",
	"SINGULARITY",
	"THE RADIANT FOREST",
	"AURORA",
	"BLOOD RAIN",
	"GRAVEYARD",
	"PUMPKIN MOON",
	"INCINERATOR",
	"BLAZING SUN",
}

local DEFAULT_PROTECTED_BIOMES = {
	"GLITCHED",
	"DREAMSPACE",
	"CYBERSPACE",
	"SINGULARITY",
	"THE RADIANT FOREST",
	"AURORA",
	"BLOOD RAIN",
}

local EVENT_BIOMES = {
	["AURORA"] = true,
	["BLOOD RAIN"] = true,
	["GRAVEYARD"] = true,
	["PUMPKIN MOON"] = true,
	["INCINERATOR"] = true,
	["BLAZING SUN"] = true,
}

local PERMANENT_BIOME_LIST = {}
local EVENT_BIOME_LIST = {}
for _, b in ipairs(BIOME_LIST) do
	if EVENT_BIOMES[b] then
		table.insert(EVENT_BIOME_LIST, b)
	else
		table.insert(PERMANENT_BIOME_LIST, b)
	end
end

local KNOWN_BIOMES = {}
for _, name in ipairs(BIOME_LIST) do
	KNOWN_BIOMES[name] = true
end

local BIOME_COLORS = {
	["NORMAL"] = 0xFFFFFF,
	["WINDY"] = 0x9AE5FF,
	["SNOWY"] = 0xDCEFF9,
	["RAINY"] = 0x027CBD,
	["SAND STORM"] = 0xFFA500,
	["HELL"] = 0xFB4F29,
	["STARFALL"] = 0x3050D1,
	["HEAVEN"] = 0xE7DB43,
	["LOST FOREST"] = 0x056B20,
	["CORRUPTION"] = 0x540787,
	["NULL"] = 0x3D3D3D,
	["GLITCHED"] = 0x94F525,
	["DREAMSPACE"] = 0xE736FF,
	["CYBERSPACE"] = 0x181ED9,
	["SINGULARITY"] = 0xC23C08,
	["THE RADIANT FOREST"] = 0x9E1FC4,
	["AURORA"] = 0x9F73FF,
	["BLOOD RAIN"] = 0xBA0909,
	["GRAVEYARD"] = 0x737373,
	["PUMPKIN MOON"] = 0xFF5917,
	["INCINERATOR"] = 0xFF9838,
	["BLAZING SUN"] = 0xFFB947,
}

local BIOME_IMAGE_BASES = {
	"https://raw.githubusercontent.com/gustaslaoq/MobileMacro/main/images/",
	"https://raw.githubusercontent.com/OlOlOlBAKA/Sol-s-RNG/refs/heads/main/Images/",
}

local function encodeBiomeFile(fileName: string): string
	return tostring(fileName):gsub(" ", "%%20")
end

local function buildBiomeImageUrl(fileName: string, baseIndex: number?): string
	if type(fileName) ~= "string" or fileName == "" then
		return ""
	end
	if fileName:match("^https?://") then
		return fileName
	end

	local encoded = encodeBiomeFile(fileName)
	local idx = tonumber(baseIndex)
	if idx and BIOME_IMAGE_BASES[idx] then
		return BIOME_IMAGE_BASES[idx] .. encoded
	end

	return BIOME_IMAGE_BASES[1] .. encoded
end

local BIOME_THUMBNAILS = {
	["NORMAL"] = buildBiomeImageUrl("template.png", 1),
	["WINDY"] = buildBiomeImageUrl("Windy.png", 1),
	["SNOWY"] = buildBiomeImageUrl("Snowy.png", 1),
	["RAINY"] = buildBiomeImageUrl("Rainy.png", 1),
	["SAND STORM"] = buildBiomeImageUrl("Sand Storm.png", 1),
	["HELL"] = buildBiomeImageUrl("Hell.png", 1),
	["STARFALL"] = buildBiomeImageUrl("Starfall.png", 1),
	["HEAVEN"] = buildBiomeImageUrl("Heaven.png", 1),
	["LOST FOREST"] = buildBiomeImageUrl("LOST FOREST.png", 2),
	["CORRUPTION"] = buildBiomeImageUrl("Corruption.png", 1),
	["NULL"] = buildBiomeImageUrl("Null.png", 1),
	["GLITCHED"] = buildBiomeImageUrl("Glitched.png", 1),
	["DREAMSPACE"] = buildBiomeImageUrl("Dreamspace.png", 1),
	["CYBERSPACE"] = buildBiomeImageUrl("Cyberspace.jpg", 1),
	["SINGULARITY"] = buildBiomeImageUrl("SINGULARITY.png", 2),
	["THE RADIANT FOREST"] = buildBiomeImageUrl("THE RADIANT FOREST.png", 2),
	["AURORA"] = buildBiomeImageUrl("Aurora.png", 1),
	["BLOOD RAIN"] = buildBiomeImageUrl("BLOOD20RAIN.png", 2),
	["GRAVEYARD"] = buildBiomeImageUrl("GRAVEYARD.png", 2),
	["PUMPKIN MOON"] = buildBiomeImageUrl("PUMPKIN MOON.png", 2),
	["INCINERATOR"] = buildBiomeImageUrl("blazing sun.png", 2),
	["BLAZING SUN"] = buildBiomeImageUrl("incinerator.png", 2),
}

local MERCHANT_DEFAULT_COLOR = 0xFFFFFF
local MERCHANT_DEFAULT_THUMBNAIL = buildBiomeImageUrl("template.png", 1)

local MERCHANT_COLORS = {
	["MARI"] = 0xFFFFFF,
	["JESTER"] = 0x751FDE,
	["RIN"] = 0xF2661B,
}

local MERCHANT_THUMBNAILS = {
	["MARI"] = buildBiomeImageUrl("Mari.png", 1),
	["JESTER"] = buildBiomeImageUrl("Jester.png", 1),
	["RIN"] = buildBiomeImageUrl("Rin.png", 1),
}

local MERCHANT_KEYWORDS = { "mari", "jester", "rin" }
local MERCHANT_CHANNELS = { ["RBXGeneral"] = true }
local PING_MODES = { "Disable", "Role", "Everyone" }

local function normalizeBiomeName(raw: any): string?
	if type(raw) ~= "string" then return nil end
	local s = raw:gsub("^%s+", ""):gsub("%s+$", "")
	if s == "" then return nil end
	local hadBrackets = (s:match("^%[%[.-%]%]$") ~= nil) or (s:match("^%[.-%]$") ~= nil)
	s = s:gsub("^%[%s*", ""):gsub("%s*%]$", "")
	s = s:upper():gsub("%s+", " ")
	if s == "" then return nil end
	if s:find("ERRORWHILERETRIEVINGTIME", 1, true) or s:find("RETRIEVING", 1, true) or s == "DAY" or s == "NIGHT" or s:match("^V%d+%.%d+") then
		return nil
	end
	if KNOWN_BIOMES[s] then return s end
	if s:match("^%[?%s*%x+%-%x+%-%x+%-%x+%-%x+%s*%]?$") or s:match("^%x+%-%x+%-%x+%-%x+%-%x+$") then
		return "GLITCHED"
	end
	local digitCount = select(2, s:gsub("%d", ""))
	local alphaCount = select(2, s:gsub("%a", ""))
	local symbolCount = select(2, s:gsub("[^%w%s]", ""))
	if #s >= 8 and digitCount >= 2 and (symbolCount >= 2 or (hadBrackets and alphaCount >= 1)) then
		return "GLITCHED"
	end
	return nil
end

local function normalizePingMode(raw: any): string
	local low = tostring(raw or "Disable"):lower()
	if low == "everyone" then return "Everyone" end
	if low == "role" then return "Role" end
	return "Disable"
end

local function getMerchantNamesUpper(): { string }
	local out, seen = {}, {}
	for _, kw in ipairs(MERCHANT_KEYWORDS) do
		local tag = tostring(kw):upper()
		if tag ~= "" and not seen[tag] then seen[tag] = true; table.insert(out, tag) end
	end
	for k in pairs(MERCHANT_COLORS) do
		local tag = tostring(k):upper()
		if tag ~= "" and not seen[tag] then seen[tag] = true; table.insert(out, tag) end
	end
	return out
end

local MERCHANT_LIST = getMerchantNamesUpper()

local function decodeMerchantPingMap(raw: any): { [string]: string }
	local map = {}
	for _, m in ipairs(MERCHANT_LIST) do map[m] = "Disable" end
	if type(raw) ~= "string" or raw == "" then return map end
	local ok, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
	if ok and type(decoded) == "table" then
		for k, v in pairs(decoded) do
			local tag = tostring(k):upper()
			if map[tag] ~= nil then map[tag] = normalizePingMode(v) end
		end
	end
	return map
end

local function encodeMerchantPingMap(map: { [string]: string }): string
	local clean = {}
	for _, m in ipairs(MERCHANT_LIST) do clean[m] = normalizePingMode(map[m]) end
	local ok, encoded = pcall(function() return HttpService:JSONEncode(clean) end)
	return ok and encoded or "{}"
end

local function decodeMerchantRoleMap(raw: any): { [string]: string }
	local map = {}
	for _, m in ipairs(MERCHANT_LIST) do map[m] = "" end
	if type(raw) ~= "string" or raw == "" then return map end
	local ok, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
	if ok and type(decoded) == "table" then
		for k, v in pairs(decoded) do
			local tag = tostring(k):upper()
			if map[tag] ~= nil then map[tag] = tostring(v or ""):gsub("%D", "") end
		end
	end
	return map
end

local function encodeMerchantRoleMap(map: { [string]: string }): string
	local clean = {}
	for _, m in ipairs(MERCHANT_LIST) do clean[m] = tostring(map[m] or ""):gsub("%D", "") end
	local ok, encoded = pcall(function() return HttpService:JSONEncode(clean) end)
	return ok and encoded or "{}"
end

type SavedSpotEntry = { key: string, x: number, y: number, z: number }

local function roundCoord(n: any): number?
	local num = tonumber(n)
	if not num or num ~= num or num == math.huge or num == -math.huge then return nil end
	return math.floor(num * 100 + 0.5) / 100
end

local function makePosKey(x: number, y: number, z: number): string
	return string.format("%.2f,%.2f,%.2f", x, y, z)
end

local function isTableRefString(raw: any): boolean
	return type(raw) == "string" and raw:match("^%s*table:%s*0x[%x]+") ~= nil
end

local function extractDropdownOption(selected: any): string
	local item = selected
	if type(item) == "table" then item = item[1] or item.Value or item.Option or item.Title or item.Name or item.Text end
	if type(item) == "table" then item = item.Title or item.Name or item.Value or item.Option or item.Text end
	if type(item) ~= "string" then return AUTO_SPOT_LABEL end
	local trimmed = item:gsub("^%s+", ""):gsub("%s+$", "")
	if trimmed == "" or isTableRefString(trimmed) then return AUTO_SPOT_LABEL end
	return trimmed
end

local function extractMultiBiomeSelection(selected: any): { [string]: boolean }
	local set = {}
	if type(selected) == "table" then
		for k, v in pairs(selected) do
			if type(k) == "number" then
				local norm = normalizeBiomeName(v)
				if norm and KNOWN_BIOMES[norm] then set[norm] = true end
			elseif v == true then
				local norm = normalizeBiomeName(k)
				if norm and KNOWN_BIOMES[norm] then set[norm] = true end
			end
		end
	elseif type(selected) == "string" then
		local norm = normalizeBiomeName(selected)
		if norm and KNOWN_BIOMES[norm] then set[norm] = true end
	end
	return set
end

local function decodeProtectedBiomes(raw: any): { [string]: boolean }
	local set = {}
	if type(raw) ~= "string" or raw == "" then
		for _, b in ipairs(DEFAULT_PROTECTED_BIOMES) do set[b] = true end
		return set
	end
	local ok, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
	if ok and type(decoded) == "table" then
		set = extractMultiBiomeSelection(decoded)
	end
	return set
end

local function encodeProtectedBiomes(set: { [string]: boolean }): string
	local arr = {}
	for _, b in ipairs(BIOME_LIST) do
		if set[b] == true then table.insert(arr, b) end
	end
	local ok, encoded = pcall(function() return HttpService:JSONEncode(arr) end)
	return ok and encoded or "[]"
end

local function parsePosKey(raw: any): (number?, number?, number?)
	if type(raw) ~= "string" or isTableRefString(raw) then return nil, nil, nil end
	local sx, sy, sz = raw:match("^%s*([%-+%d%.]+)%s*,%s*([%-+%d%.]+)%s*,%s*([%-+%d%.]+)%s*$")
	if not sx or not sy or not sz then return nil, nil, nil end
	local x, y, z = roundCoord(sx), roundCoord(sy), roundCoord(sz)
	if not x or not y or not z then return nil, nil, nil end
	return x, y, z
end

local function normalizeSpotList(rawList: any): { SavedSpotEntry }
	if type(rawList) ~= "table" then return {} end
	local out: { SavedSpotEntry } = {}
	for _, item in ipairs(rawList) do
		local x, y, z = nil, nil, nil
		if type(item) == "string" then x, y, z = parsePosKey(item)
		elseif type(item) == "table" then
			x, y, z = roundCoord(item.x), roundCoord(item.y), roundCoord(item.z)
			if not x or not y or not z then x, y, z = parsePosKey(item.key) end
		end
		if x and y and z then
			local pos = Vector3.new(x, y, z)
			local merged = false
			for _, existing in ipairs(out) do
				if (Vector3.new(existing.x, existing.y, existing.z) - pos).Magnitude <= 4 then merged = true; break end
			end
			if not merged then table.insert(out, { key = makePosKey(x, y, z), x = x, y = y, z = z }) end
		end
	end
	return out
end

local function decodeSpotList(raw: any): { SavedSpotEntry }
	if type(raw) ~= "string" or raw == "" then return {} end
	local ok, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
	if not ok or type(decoded) ~= "table" then return {} end
	return normalizeSpotList(decoded)
end

local function encodeSpotList(list: { SavedSpotEntry }): string
	local clean = normalizeSpotList(list)
	local ok, encoded = pcall(function() return HttpService:JSONEncode(clean) end)
	return ok and encoded or "[]"
end

local function decodePingMap(raw: any): { [string]: string }
	local map = {}
	for _, b in ipairs(BIOME_LIST) do map[b] = "Disable" end
	if type(raw) ~= "string" or raw == "" then return map end
	local ok, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
	if ok and type(decoded) == "table" then
		for k, v in pairs(decoded) do
			local normKey = normalizeBiomeName(k)
			if normKey and KNOWN_BIOMES[normKey] then map[normKey] = normalizePingMode(v) end
		end
	end
	return map
end

local function encodePingMap(map: { [string]: string }): string
	local clean = {}
	for _, b in ipairs(BIOME_LIST) do clean[b] = normalizePingMode(map[b]) end
	local ok, encoded = pcall(function() return HttpService:JSONEncode(clean) end)
	return ok and encoded or "{}"
end

local function decodeRoleMap(raw: any): { [string]: string }
	local map = {}
	for _, b in ipairs(BIOME_LIST) do map[b] = "" end
	if type(raw) ~= "string" or raw == "" then return map end
	local ok, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
	if ok and type(decoded) == "table" then
		for k, v in pairs(decoded) do
			local normKey = normalizeBiomeName(k)
			if normKey and KNOWN_BIOMES[normKey] then map[normKey] = tostring(v or ""):gsub("%D", "") end
		end
	end
	return map
end

local function encodeRoleMap(map: { [string]: string }): string
	local clean = {}
	for _, b in ipairs(BIOME_LIST) do clean[b] = tostring(map[b] or ""):gsub("%D", "") end
	local ok, encoded = pcall(function() return HttpService:JSONEncode(clean) end)
	return ok and encoded or "{}"
end

local function getPersistentStoreFolder(): string
	return "AutoFishConfig"
end

local function ensureStoreFolder()
	local makeFn = getExecFn("makefolder")
	local isFolderFn = getExecFn("isfolder")
	if makeFn and not (isFolderFn and isFolderFn(getPersistentStoreFolder())) then
		pcall(makeFn, getPersistentStoreFolder())
	end
end

local function saveSpotsFile(list: { SavedSpotEntry }, selectedKey: string)
	local writeFn = getExecFn("writefile")
	if not writeFn then return end
	pcall(function()
		ensureStoreFolder()
		writeFn(getPersistentStoreFolder() .. "/SavedSpots.json", HttpService:JSONEncode({
			spots = normalizeSpotList(list),
			selected = extractDropdownOption(selectedKey),
		}))
	end)
end

local function loadSpotsFile(): ({ SavedSpotEntry }, string?)
	local readFn, isFileFn = getExecFn("readfile"), getExecFn("isfile")
	if not readFn or not isFileFn then return {}, nil end
	local path = getPersistentStoreFolder() .. "/SavedSpots.json"
	if not isFileFn(path) then return {}, nil end
	local ok, raw = pcall(readFn, path)
	if not ok or type(raw) ~= "string" or raw == "" then return {}, nil end
	local okDec, data = pcall(function() return HttpService:JSONDecode(raw) end)
	if not okDec or type(data) ~= "table" then return {}, nil end
	local list = normalizeSpotList(data.spots or {})
	local selected = (type(data.selected) == "string" and data.selected ~= "" and not isTableRefString(data.selected)) and data.selected or nil
	if selected and selected ~= AUTO_SPOT_LABEL then
		local px, py, pz = parsePosKey(selected)
		selected = (px and py and pz) and makePosKey(px, py, pz) or nil
	end
	return list, selected
end

-- Counts helpers
local function normalizeBiomeCounts(raw: any): { [string]: number }
	local out = {}
	for _, b in ipairs(BIOME_LIST) do out[b] = 0 end
	if type(raw) == "table" then
		for k, v in pairs(raw) do
			local norm = normalizeBiomeName(k)
			if norm and KNOWN_BIOMES[norm] then
				out[norm] = math.max(0, math.floor(tonumber(v) or 0))
			end
		end
	end
	return out
end

local function normalizeMerchantCounts(raw: any): { [string]: number }
	local out = {}
	for _, m in ipairs(MERCHANT_LIST) do out[m] = 0 end
	if type(raw) == "table" then
		for k, v in pairs(raw) do
			local tag = tostring(k or ""):upper()
			if out[tag] ~= nil then
				out[tag] = math.max(0, math.floor(tonumber(v) or 0))
			end
		end
	end
	return out
end

local function sumBiomeCounts(counts: { [string]: number }, filterList: { string }?): number
	local list = filterList or BIOME_LIST
	local total = 0
	for _, b in ipairs(list) do
		total += math.max(0, math.floor(tonumber(counts[b]) or 0))
	end
	return total
end

local function sumMerchantCounts(counts: { [string]: number }): number
	local total = 0
	for _, m in ipairs(MERCHANT_LIST) do
		total += math.max(0, math.floor(tonumber(counts[m]) or 0))
	end
	return total
end

local function formatCountLines(names: { string }, counts: { [string]: number }, emptyText: string): string
	local lines = {}
	for _, name in ipairs(names) do
		local c = math.max(0, math.floor(tonumber(counts[name]) or 0))
		if c > 0 then
			table.insert(lines, string.format("%s: %d", name, c))
		end
	end
	if #lines == 0 then
		return emptyText
	end
	return table.concat(lines, ", ")
end

-- All-Time Persistent Stats
local function loadPersistentStats()
	local stats = {
		totalCaught = 0,
		totalFail = 0,
		totalRunningSec = 0,
		biomeCounts = normalizeBiomeCounts(nil),
		merchantCounts = normalizeMerchantCounts(nil),
	}
	local readFn, isFileFn = getExecFn("readfile"), getExecFn("isfile")
	if readFn and isFileFn then
		local path = getPersistentStoreFolder() .. "/Stats.json"
		if isFileFn(path) then
			local ok, raw = pcall(readFn, path)
			if ok and type(raw) == "string" and raw ~= "" then
				local okDec, dec = pcall(function() return HttpService:JSONDecode(raw) end)
				if okDec and type(dec) == "table" then
					stats.totalCaught = math.max(0, math.floor(tonumber(dec.totalCaught) or 0))
					stats.totalFail = math.max(0, math.floor(tonumber(dec.totalFail) or 0))
					stats.totalRunningSec = math.max(0, math.floor(tonumber(dec.totalRunningSec) or 0))
					stats.biomeCounts = normalizeBiomeCounts(dec.biomeCounts)
					stats.merchantCounts = normalizeMerchantCounts(dec.merchantCounts)
				end
			end
		end
	end
	return stats
end

local function savePersistentStats(stats)
	local writeFn = getExecFn("writefile")
	if not writeFn then return end
	pcall(function()
		ensureStoreFolder()
		writeFn(getPersistentStoreFolder() .. "/Stats.json", HttpService:JSONEncode({
			totalCaught = math.max(0, math.floor(tonumber(stats.totalCaught) or 0)),
			totalFail = math.max(0, math.floor(tonumber(stats.totalFail) or 0)),
			totalRunningSec = math.max(0, math.floor(tonumber(stats.totalRunningSec) or 0)),
			biomeCounts = normalizeBiomeCounts(stats.biomeCounts),
			merchantCounts = normalizeMerchantCounts(stats.merchantCounts),
		}))
	end)
end

local persistentStats = loadPersistentStats()
local lastSavedRunningClock = os.clock()

local function flushRunningTime(forceSave: boolean?)
	local now = os.clock()
	local delta = math.max(0, now - lastSavedRunningClock)
	if delta >= 1 then
		lastSavedRunningClock = now
		persistentStats.totalRunningSec += math.floor(delta)
		if forceSave then savePersistentStats(persistentStats) end
	elseif forceSave then
		savePersistentStats(persistentStats)
	end
end

local function getAllTimeRunningSec(): number
	local liveDelta = math.max(0, os.clock() - lastSavedRunningClock)
	return persistentStats.totalRunningSec + math.floor(liveDelta)
end

local sessionStats = {
	totalCaught = 0,
	totalFail = 0,
	biomeCounts = normalizeBiomeCounts(nil),
	merchantCounts = normalizeMerchantCounts(nil),
}

local function syncStatsToAttributes()
	player:SetAttribute(attrTotalCaught, persistentStats.totalCaught)
	player:SetAttribute(attrTotalFail, persistentStats.totalFail)
	player:SetAttribute(attrBiomeCountsJson, HttpService:JSONEncode(persistentStats.biomeCounts))
end

local function recordBiomeEncounter(biomeName: string)
	local norm = normalizeBiomeName(biomeName)
	if not norm or not KNOWN_BIOMES[norm] then return end
	persistentStats.biomeCounts[norm] = (persistentStats.biomeCounts[norm] or 0) + 1
	sessionStats.biomeCounts[norm] = (sessionStats.biomeCounts[norm] or 0) + 1
	flushRunningTime(true)
	syncStatsToAttributes()
end

local function recordMerchantEncounter(tag: string)
	local upper = tostring(tag or ""):upper()
	if sessionStats.merchantCounts[upper] == nil then return end
	persistentStats.merchantCounts[upper] = (persistentStats.merchantCounts[upper] or 0) + 1
	sessionStats.merchantCounts[upper] = (sessionStats.merchantCounts[upper] or 0) + 1
	flushRunningTime(true)
end

local function httpPostJson(url: string, body: string)
	local g = getEnv()
	local req = getExecFn("request")
		or getExecFn("http_request")
		or (type(g.syn) == "table" and type(g.syn.request) == "function" and g.syn.request)
	if req then
		return pcall(req, {
			Url = url,
			Method = "POST",
			Headers = { ["Content-Type"] = "application/json" },
			Body = body,
		})
	end
	return pcall(function()
		HttpService:PostAsync(url, body, Enum.HttpContentType.ApplicationJson)
	end)
end

local function getWebhookUrlTrimmed(): string
	return tostring(player:GetAttribute(attrWebhookUrl) or ""):gsub("^%s+", ""):gsub("%s+$", "")
end

local function isStatisticLogEnabled(): boolean
	return player:GetAttribute(attrStatsLogEnabled) ~= false
end

local function getStatisticIntervalMinutes(): number
	return math.clamp(tonumber(player:GetAttribute(attrStatsIntervalMin)) or 15, 1, 1440)
end

local function postStatsWebhook(reasonLabel: string?, blocking: boolean?)
	if not isStatisticLogEnabled() then return end
	local url = getWebhookUrlTrimmed()
	if url == "" then return end
	local psLink = tostring(player:GetAttribute(attrPrivateServerLink) or ""):gsub("^%s+", ""):gsub("%s+$", "")

	local sTotalBiomes = sumBiomeCounts(sessionStats.biomeCounts)
	local sPermBiomes = sumBiomeCounts(sessionStats.biomeCounts, PERMANENT_BIOME_LIST)
	local sEventBiomes = sumBiomeCounts(sessionStats.biomeCounts, EVENT_BIOME_LIST)
	local sTotalMerchants = sumMerchantCounts(sessionStats.merchantCounts)

	local fields = {
		{ name = "Total Biomes (Session)", value = tostring(sTotalBiomes), inline = true },
		{ name = "Permanent Biomes", value = string.format("%d (%s)", sPermBiomes, formatCountLines(PERMANENT_BIOME_LIST, sessionStats.biomeCounts, "None")), inline = false },
		{ name = "Event Biomes", value = string.format("%d (%s)", sEventBiomes, formatCountLines(EVENT_BIOME_LIST, sessionStats.biomeCounts, "None")), inline = false },
		{ name = "Total Merchants (Session)", value = tostring(sTotalMerchants), inline = true },
		{ name = "Merchants Found", value = formatCountLines(MERCHANT_LIST, sessionStats.merchantCounts, "None"), inline = true },
		{ name = "Total Fish Caught", value = tostring(sessionStats.totalCaught), inline = true },
		{ name = "Total Fish Failed Caught", value = tostring(sessionStats.totalFail), inline = true },
		{ name = "Session Running Time", value = formatSessionTime(), inline = true },
		{ name = "Auto Reconnect", value = player:GetAttribute(attrAutoExec) ~= false and "ON" or "OFF", inline = true },
	}
	if psLink ~= "" then
		table.insert(fields, { name = "Private Server", value = psLink, inline = false })
	end

	local body = HttpService:JSONEncode({
		embeds = { {
			title = "",
			description = "> # " .. (reasonLabel or "Stats Log"),
			color = 0x3498DB,
			fields = fields,
			timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
		} },
	})

	local function sendNow()
		local ok, res = httpPostJson(url, body)
		if not ok then warn("[stats webhook] post failed:", res) end
	end

	if blocking then sendNow() else task.spawn(sendNow) end
end

local function armHostQueueOnTeleport(enabledFlag: boolean)
	local queueFn = getExecFn("queue_on_teleport") or getExecFn("queueteport")
	if not queueFn then
		warn("[auto reconnect] queue_on_teleport not available on host")
		return
	end
	if not enabledFlag then
		print("[auto reconnect] OFF (host queue skipped)")
		return
	end

	local payload = string.format([==[
		local env = (type(getgenv) == "function" and getgenv()) or _G
		env.Executed = false
		env.ExecutedJobId = ""
		if not game:IsLoaded() then pcall(function() game.Loaded:Wait() end) end
		local Players = game:GetService("Players")
		local lp = Players.LocalPlayer or Players.PlayerAdded:Wait()
		local guardAttr = "__TestingFishingQueuedJob"
		local job = tostring(game.JobId)
		if job ~= "" and lp:GetAttribute(guardAttr) == job then return end
		lp:SetAttribute(guardAttr, job)
		local okFetch, src = pcall(function() return game:HttpGet(%q, true) end)
		if not okFetch or type(src) ~= "string" or src == "" then
			lp:SetAttribute(guardAttr, "")
			warn("[auto reconnect] HttpGet failed:", src)
			return
		end
		local fn, err = loadstring(src)
		if type(fn) ~= "function" then
			lp:SetAttribute(guardAttr, "")
			warn("[auto reconnect] loadstring failed:", err)
			return
		end
		task.spawn(function()
			local okRun, runErr = pcall(fn)
			if not okRun then warn("[auto reconnect] runtime error:", runErr) end
		end)
	]==], AUTO_EXEC_URL)

	local ok = pcall(queueFn, payload)
	if ok then print("[auto reconnect] ON (host queued for next teleport)")
	else warn("[auto reconnect] host queue_on_teleport failed") end
end

local function getVim()
	local ok, vim = pcall(function() return game:GetService("VirtualInputManager") end)
	return (ok and vim) and vim or nil
end

local function createVimReelInput()
	local vim = getVim()
	print("[host vim]", vim ~= nil)
	return function(holdSec: number?, customX: number?, customY: number?)
		if not vim then return false end
		local cam = workspace.CurrentCamera
		local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
		local maxX = math.max(0, math.floor(vp.X - 2))
		local maxY = math.max(0, math.floor(vp.Y - 2))
		local x = (type(customX) == "number" and customX >= 0) and math.clamp(math.floor(customX), 0, maxX) or maxX
		local y = (type(customY) == "number" and customY >= 0) and math.clamp(math.floor(customY), 0, maxY) or maxY
		local hold = math.clamp(holdSec or 0.035, 0.02, 0.08)
		local okDown = pcall(function() vim:SendMouseButtonEvent(x, y, Enum.UserInputType.MouseButton1.Value, true, game, 1) end)
		task.wait(hold)
		local okUp = pcall(function() vim:SendMouseButtonEvent(x, y, Enum.UserInputType.MouseButton1.Value, false, game, 1) end)
		return okDown and okUp
	end
end

local function getActorsList()
	for _, fnName in ipairs({ "getallactors", "get_actors", "getactors" }) do
		local fn = getExecFn(fnName)
		if fn then
			local ok, list = pcall(fn)
			if ok and type(list) == "table" then return list end
		end
	end
	return {}
end

local function readActorName(entry: any): string
	if typeof(entry) == "Instance" then return tostring(entry.Name or "") end
	if type(entry) == "table" then
		if typeof(entry.Actor) == "Instance" then return tostring(entry.Actor.Name or "") end
		if type(entry.Name) == "string" then return entry.Name end
	end
	for _, fnName in ipairs({ "GetActor", "get_actor", "GetInstance", "ToInstance" }) do
		local ok, obj = pcall(function()
			local m = entry[fnName]
			if type(m) == "function" then return m(entry) end
			return nil
		end)
		if ok and typeof(obj) == "Instance" then return tostring(obj.Name or "") end
	end
	local okName, nameVal = pcall(function() return entry.Name end)
	return (okName and type(nameVal) == "string") and nameVal or ""
end

local function findActor(name: string)
	local list = getActorsList()
	local targetLow = string.lower(name)
	for _, entry in ipairs(list) do
		local n = readActorName(entry)
		if n == name or string.lower(n) == targetLow then return entry end
	end
	if #list == 1 then return list[1] end
	return nil, name .. " actor not found (count=" .. tostring(#list) .. ")"
end

local function runActorSafe(actorObj: any, code: string): boolean
	if not actorObj or type(code) ~= "string" then return false end
	local fn = getExecFn("run_on_actor")
	if not fn then return false end
	local ok, err = pcall(fn, actorObj, code)
	if not ok then warn("[run_on_actor]", err); return false end
	return true
end

local bridgeSession = HttpService:GenerateGUID(false)
player:SetAttribute(attrSession, bridgeSession)
player:SetAttribute(attrEnabled, true)
player:SetAttribute(attrPulse, 0)
player:SetAttribute(attrHold, 0.035)
player:SetAttribute(attrActive, false)
player:SetAttribute(attrClickX, -1)
player:SetAttribute(attrClickY, -1)
player:SetAttribute(attrSelling, false)
player:SetAttribute(attrItemBusy, false)
player:SetAttribute(attrStartEpoch, os.clock() - scriptStartClock)
player:SetAttribute(attrQueueSync, 0)
player:SetAttribute(attrScanReq, 0)
player:SetAttribute(attrScanSeq, 0)
player:SetAttribute(attrScanOk, false)
player:SetAttribute(attrScanSpotId, "")
player:SetAttribute(attrScanX, 0)
player:SetAttribute(attrScanY, 0)
player:SetAttribute(attrScanZ, 0)
player:SetAttribute(attrScanMsg, "")
player:SetAttribute(attrForceSellReq, 0)
player:SetAttribute(attrWebhookTestReq, 0)
player:SetAttribute(attrStatsSyncSeq, 0)
player:SetAttribute(attrSellEventSeq, 0)
player:SetAttribute(attrSellEventJson, "")
player:SetAttribute(attrMerchantEventSeq, 0)
player:SetAttribute(attrMerchantEventTag, "")
player:SetAttribute(attrItemTestReq, 0)

if type(player:GetAttribute(attrBiomeCurrent)) ~= "string" then player:SetAttribute(attrBiomeCurrent, "NORMAL") end
if tonumber(player:GetAttribute(attrBiomeSeq)) == nil then player:SetAttribute(attrBiomeSeq, 0) end
if player:GetAttribute(attrBiomeScanEnabled) == nil then player:SetAttribute(attrBiomeScanEnabled, true) end
if tonumber(player:GetAttribute(attrBiomeScanInterval)) == nil then player:SetAttribute(attrBiomeScanInterval, 3) end
if type(player:GetAttribute(attrBagStatus)) ~= "string" then player:SetAttribute(attrBagStatus, "0/0") end
if type(player:GetAttribute(attrCatchStats)) ~= "string" then player:SetAttribute(attrCatchStats, "Caught: 0 | Fail: 0") end
if type(player:GetAttribute(attrLastActivity)) ~= "string" then player:SetAttribute(attrLastActivity, "Starting") end
if player:GetAttribute(attrAutoExec) == nil then player:SetAttribute(attrAutoExec, true) end
if player:GetAttribute(attrAutoSell) == nil then player:SetAttribute(attrAutoSell, false) end
if player:GetAttribute(attrBagMaxLimit) == nil then player:SetAttribute(attrBagMaxLimit, 0) end
if player:GetAttribute(attrMerchantDetectEnabled) == nil then player:SetAttribute(attrMerchantDetectEnabled, true) end
if player:GetAttribute(attrStatsLogEnabled) == nil then player:SetAttribute(attrStatsLogEnabled, true) end
if tonumber(player:GetAttribute(attrStatsIntervalMin)) == nil then player:SetAttribute(attrStatsIntervalMin, 15) end

if player:GetAttribute(attrItemBrEnabled) == nil then player:SetAttribute(attrItemBrEnabled, false) end
if player:GetAttribute(attrItemScEnabled) == nil then player:SetAttribute(attrItemScEnabled, false) end
if tonumber(player:GetAttribute(attrItemCycleSec)) == nil then player:SetAttribute(attrItemCycleSec, 300) end
if tonumber(player:GetAttribute(attrItemBetweenSec)) == nil then player:SetAttribute(attrItemBetweenSec, 2.5) end
if type(player:GetAttribute(attrItemAmount)) ~= "string" or player:GetAttribute(attrItemAmount) == "" then player:SetAttribute(attrItemAmount, "1") end
if type(player:GetAttribute(attrItemProtectedBiomesJson)) ~= "string" or player:GetAttribute(attrItemProtectedBiomesJson) == "" then
	player:SetAttribute(attrItemProtectedBiomesJson, encodeProtectedBiomes(decodeProtectedBiomes(nil)))
end

syncStatsToAttributes()

local fileSpots, fileSelected = loadSpotsFile()
do
	local attrSpots = decodeSpotList(player:GetAttribute(attrSavedSpots))
	local merged = normalizeSpotList(fileSpots)
	for _, entry in ipairs(attrSpots) do
		local pos = Vector3.new(entry.x, entry.y, entry.z)
		local dup = false
		for _, m in ipairs(merged) do
			if (Vector3.new(m.x, m.y, m.z) - pos).Magnitude <= 4 then dup = true; break end
		end
		if not dup then table.insert(merged, entry) end
	end
	player:SetAttribute(attrSavedSpots, encodeSpotList(merged))
	local chosenSelected = fileSelected
	if not chosenSelected or chosenSelected == "" then chosenSelected = (#merged > 0) and merged[1].key or AUTO_SPOT_LABEL end
	player:SetAttribute(attrSelectedSpot, chosenSelected)
	saveSpotsFile(merged, chosenSelected)
end

if type(player:GetAttribute(attrWebhookUrl)) ~= "string" then player:SetAttribute(attrWebhookUrl, "") end
if type(player:GetAttribute(attrPrivateServerLink)) ~= "string" then player:SetAttribute(attrPrivateServerLink, "") end
if type(player:GetAttribute(attrWebhookDebounce)) == nil then player:SetAttribute(attrWebhookDebounce, 3) end
if type(player:GetAttribute(attrWebhookPingJson)) ~= "string" then player:SetAttribute(attrWebhookPingJson, encodePingMap({})) end
if type(player:GetAttribute(attrWebhookRoleMapJson)) ~= "string" then player:SetAttribute(attrWebhookRoleMapJson, encodeRoleMap({})) end
if type(player:GetAttribute(attrMerchantPingJson)) ~= "string" then player:SetAttribute(attrMerchantPingJson, encodeMerchantPingMap({})) end
if type(player:GetAttribute(attrMerchantRoleMapJson)) ~= "string" then player:SetAttribute(attrMerchantRoleMapJson, encodeMerchantRoleMap({})) end

armHostQueueOnTeleport(player:GetAttribute(attrAutoExec) ~= false)

-- Session Started Webhook
local sessionStartedSent = false
local function trySendSessionStartedWebhook()
	if sessionStartedSent then return end
	local url = getWebhookUrlTrimmed()
	if url == "" then return end
	sessionStartedSent = true
	local psLink = tostring(player:GetAttribute(attrPrivateServerLink) or ""):gsub("^%s+", ""):gsub("%s+$", "")
	local fields = {
		{ name = "Player", value = string.format("%s (@%s)", player.DisplayName, player.Name), inline = true },
		{ name = "Auto Reconnect", value = player:GetAttribute(attrAutoExec) ~= false and "ON" or "OFF", inline = true },
		{ name = "Statistic Log", value = string.format("%s (Every %dm)",
			isStatisticLogEnabled() and "ON" or "OFF",
			getStatisticIntervalMinutes()
		), inline = true },
	}
	if psLink ~= "" then table.insert(fields, { name = "Private Server", value = psLink, inline = false }) end
	local body = HttpService:JSONEncode({
		embeds = { {
			title = "Session Started",
			description = "> # Session Initialized",
			color = 0x2ECC71,
			fields = fields,
			timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
		} },
	})
	task.spawn(function()
		local ok, res = httpPostJson(url, body)
		if not ok then
			sessionStartedSent = false
			warn("[session webhook] post failed:", res)
		end
	end)
end

local webhookUrlConn = player:GetAttributeChangedSignal(attrWebhookUrl):Connect(function()
	if player:GetAttribute(attrSession) ~= bridgeSession then return end
	trySendSessionStartedWebhook()
end)

task.spawn(function()
	for _ = 1, 20 do
		if sessionStartedSent or player:GetAttribute(attrSession) ~= bridgeSession then break end
		trySendSessionStartedWebhook()
		task.wait(0.5)
	end
end)

-- Periodic Statistic Log Loop
task.spawn(function()
	local lastSentClock = os.clock()
	while player.Parent and player:GetAttribute(attrSession) == bridgeSession do
		task.wait(5)
		if not isStatisticLogEnabled() then
			lastSentClock = os.clock()
			continue
		end
		local intervalSec = getStatisticIntervalMinutes() * 60
		if (os.clock() - lastSentClock) >= intervalSec then
			lastSentClock = os.clock()
			postStatsWebhook(string.format("Statistic Log (Every %dm)", getStatisticIntervalMinutes()), false)
		end
	end
end)

-- Sell Event Webhook Listener
local lastSellEventSeqSeen = tonumber(player:GetAttribute(attrSellEventSeq)) or 0
local sellEventConn = player:GetAttributeChangedSignal(attrSellEventSeq):Connect(function()
	if player:GetAttribute(attrSession) ~= bridgeSession then return end
	local seq = tonumber(player:GetAttribute(attrSellEventSeq)) or 0
	if seq == lastSellEventSeqSeen then return end
	lastSellEventSeqSeen = seq

	local url = getWebhookUrlTrimmed()
	if url == "" then return end

	local raw = tostring(player:GetAttribute(attrSellEventJson) or "")
	local okDec, ev = pcall(function() return HttpService:JSONDecode(raw) end)
	if not okDec or type(ev) ~= "table" then return end

	local stage = tostring(ev.stage or "completed")
	local reason = tostring(ev.reason or "auto")
	local beforeCount = tonumber(ev.beforeCount) or 0
	local afterCount = tonumber(ev.afterCount) or 0
	local capacity = tonumber(ev.capacity) or 0
	local soldDelta = math.max(0, beforeCount - afterCount)
	local psLink = tostring(player:GetAttribute(attrPrivateServerLink) or ""):gsub("^%s+", ""):gsub("%s+$", "")

	local title, desc, color = "Sell Completed", "> # Fish Sold", 0x2ECC71
	if stage == "started" then
		title = "Selling Started"; desc = "> # Heading to Fish Shop"; color = 0xF1C40F
	elseif stage == "failed" then
		title = "Sell Incomplete"; desc = "> # Sell Cycle Failed"; color = 0xE74C3C
	end

	local fields = {
		{ name = "Reason", value = reason, inline = true },
		{ name = "Bag", value = string.format("%d -> %d / %d", beforeCount, afterCount, capacity), inline = true },
		{ name = "Sold (est.)", value = tostring(soldDelta), inline = true },
		{ name = "Session Time", value = formatSessionTime(), inline = true },
	}
	if psLink ~= "" then table.insert(fields, { name = "Private Server", value = psLink, inline = false }) end

	local body = HttpService:JSONEncode({
		embeds = { {
			title = title, description = desc, color = color, fields = fields,
			timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
		} },
	})
	task.spawn(function()
		local ok, res = httpPostJson(url, body)
		if not ok then warn("[sell webhook] post failed:", res) end
	end)
end)

-- Stats Sync Listener
local lastStatsSyncSeen = tonumber(player:GetAttribute(attrStatsSyncSeq)) or 0
local lastSyncedCaught = math.max(0, math.floor(tonumber(player:GetAttribute(attrTotalCaught)) or persistentStats.totalCaught))
local lastSyncedFail = math.max(0, math.floor(tonumber(player:GetAttribute(attrTotalFail)) or persistentStats.totalFail))

local statsSyncConn = player:GetAttributeChangedSignal(attrStatsSyncSeq):Connect(function()
	if player:GetAttribute(attrSession) ~= bridgeSession then return end
	local seq = tonumber(player:GetAttribute(attrStatsSyncSeq)) or 0
	if seq == lastStatsSyncSeen then return end
	lastStatsSyncSeen = seq

	local c = math.max(0, math.floor(tonumber(player:GetAttribute(attrTotalCaught)) or lastSyncedCaught))
	local f = math.max(0, math.floor(tonumber(player:GetAttribute(attrTotalFail)) or lastSyncedFail))
	local dCaught = math.max(0, c - lastSyncedCaught)
	local dFail = math.max(0, f - lastSyncedFail)
	lastSyncedCaught = c
	lastSyncedFail = f

	sessionStats.totalCaught += dCaught
	sessionStats.totalFail += dFail
	persistentStats.totalCaught = c
	persistentStats.totalFail = f
	flushRunningTime(true)
end)

local queueSignalConn = player:GetAttributeChangedSignal(attrQueueSync):Connect(function()
	if player:GetAttribute(attrSession) ~= bridgeSession then return end
	armHostQueueOnTeleport(player:GetAttribute(attrAutoExec) ~= false)
end)

local okRayfield, Rayfield = pcall(function()
	return loadstring(game:HttpGet("https://sirius.menu/rayfield"))()
end)

local rayfieldWindow = nil
local spotDropdown = nil
local currentDropdownSelection = extractDropdownOption(player:GetAttribute(attrSelectedSpot))
local isApplyingSpotConfig = false

local function buildSpotOptions(): { string }
	local list = decodeSpotList(player:GetAttribute(attrSavedSpots))
	local options = { AUTO_SPOT_LABEL }
	for _, entry in ipairs(list) do table.insert(options, entry.key) end
	return options
end

local function notifyRayfield(title: string, content: string, duration: number?)
	if okRayfield and type(Rayfield) == "table" and type(Rayfield.Notify) == "function" then
		pcall(function() Rayfield:Notify({ Title = title, Content = content, Duration = duration or 4 }) end)
	end
end

local function refreshSpotDropdown(selectTarget: string?)
	if not spotDropdown then return end
	local list = decodeSpotList(player:GetAttribute(attrSavedSpots))
	local options = buildSpotOptions()
	local target = selectTarget and extractDropdownOption(selectTarget) or currentDropdownSelection
	local valid = false
	for _, opt in ipairs(options) do if opt == target then valid = true; break end end
	if not valid then
		local _, diskSelected = loadSpotsFile()
		if diskSelected then
			for _, opt in ipairs(options) do if opt == diskSelected then target = diskSelected; valid = true; break end end
		end
	end
	if not valid then target = (#list > 0) and list[1].key or AUTO_SPOT_LABEL end

	isApplyingSpotConfig = true
	currentDropdownSelection = target
	player:SetAttribute(attrSelectedSpot, target)
	saveSpotsFile(list, target)
	if type(spotDropdown.Refresh) == "function" then pcall(function() spotDropdown:Refresh(options, true) end) end
	if type(spotDropdown.Set) == "function" then pcall(function() spotDropdown:Set({ target }) end) end
	task.delay(0.15, function() isApplyingSpotConfig = false end)
end

local function computeActivityStatus(): string
	if player:GetAttribute(attrSelling) == true then return "Selling" end
	if player:GetAttribute(attrItemBusy) == true then return "Using BR/SC" end
	if player:GetAttribute(attrEnabled) ~= true then return "Paused" end
	if player:GetAttribute(attrActive) == true then return "Fishing (Minigame)" end
	return "Fishing"
end

local function getCurrentBiomeDisplay(): string
	return normalizeBiomeName(player:GetAttribute(attrBiomeCurrent)) or "NORMAL"
end

local homeBiomeLabel, homeActivityLabel, homeBagLabel, homeSpotLabel, homeFlagsLabel, homeStatsLabel, homeWebhookLabel
local statsTotalBiomesLabel, statsPermBiomesLabel, statsEventBiomesLabel
local statsTotalMerchantsLabel, statsMerchantsDetailLabel
local statsCaughtLabel, statsFailedLabel, statsRunningTimeLabel
local itemStatusLabel

local function setLabelSafe(lbl, text: string)
	if lbl and type(lbl.Set) == "function" then pcall(function() lbl:Set(text) end) end
end

local function refreshStatsTab()
	local totalBiomes = sumBiomeCounts(persistentStats.biomeCounts)
	local permTotal = sumBiomeCounts(persistentStats.biomeCounts, PERMANENT_BIOME_LIST)
	local eventTotal = sumBiomeCounts(persistentStats.biomeCounts, EVENT_BIOME_LIST)
	local totalMerchants = sumMerchantCounts(persistentStats.merchantCounts)

	setLabelSafe(statsTotalBiomesLabel, "Total Biomes: " .. tostring(totalBiomes))
	setLabelSafe(statsPermBiomesLabel, string.format("Permanent Biomes (%d): %s", permTotal, formatCountLines(PERMANENT_BIOME_LIST, persistentStats.biomeCounts, "None")))
	setLabelSafe(statsEventBiomesLabel, string.format("Event Biomes (%d): %s", eventTotal, formatCountLines(EVENT_BIOME_LIST, persistentStats.biomeCounts, "None")))
	setLabelSafe(statsTotalMerchantsLabel, "Total Merchants: " .. tostring(totalMerchants))
	setLabelSafe(statsMerchantsDetailLabel, "Merchants: " .. formatCountLines(MERCHANT_LIST, persistentStats.merchantCounts, "None"))
	setLabelSafe(statsCaughtLabel, "Total Fish Caught: " .. tostring(persistentStats.totalCaught))
	setLabelSafe(statsFailedLabel, "Total Fish Failed Caught: " .. tostring(persistentStats.totalFail))
	setLabelSafe(statsRunningTimeLabel, "Total Running Time: " .. formatDuration(getAllTimeRunningSec()))
end

local function refreshHomeStatus()
	local biomeText = getCurrentBiomeDisplay()
	local scanOn = player:GetAttribute(attrBiomeScanEnabled) ~= false and "ON" or "OFF"
	local scanInterval = math.clamp(tonumber(player:GetAttribute(attrBiomeScanInterval)) or 3, 1, 10)
	local activityText = computeActivityStatus()
	local bagText = tostring(player:GetAttribute(attrBagStatus) or "0/0")
	local bagLimit = math.max(0, math.floor(tonumber(player:GetAttribute(attrBagMaxLimit)) or 0))
	local savedCount = #decodeSpotList(player:GetAttribute(attrSavedSpots))
	local selectedSpot = extractDropdownOption(player:GetAttribute(attrSelectedSpot))
	local autoFishOn = player:GetAttribute(attrEnabled) == true and "ON" or "OFF"
	local autoSellOn = player:GetAttribute(attrAutoSell) == true and "ON" or "OFF"
	local autoReconnectOn = player:GetAttribute(attrAutoExec) ~= false and "ON" or "OFF"
	local statsText = string.format("Caught: %d | Fail: %d", persistentStats.totalCaught, persistentStats.totalFail)
	local lastAct = tostring(player:GetAttribute(attrLastActivity) or "-")
	local hasWebhook = getWebhookUrlTrimmed() ~= ""
	local hasPsLink = tostring(player:GetAttribute(attrPrivateServerLink) or "") ~= ""
	local jobShort = tostring(game.JobId)
	if #jobShort > 12 then jobShort = jobShort:sub(1, 12) .. "..." end

	setLabelSafe(homeBiomeLabel, string.format("Biome: %s (Scan: %s %ds)", biomeText, scanOn, scanInterval))
	setLabelSafe(homeActivityLabel, "Activity Status: " .. activityText .. " (" .. lastAct .. ")")
	setLabelSafe(homeBagLabel, "Bag / Limit: " .. bagText .. " | Cap: " .. (bagLimit > 0 and tostring(bagLimit) or "Game"))
	setLabelSafe(homeSpotLabel, "Spot: " .. selectedSpot .. " | Saved: " .. tostring(savedCount))
	setLabelSafe(homeFlagsLabel, string.format("AutoFish: %s | AutoSell: %s | AutoReconnect: %s", autoFishOn, autoSellOn, autoReconnectOn))
	setLabelSafe(homeStatsLabel, "All-Time: " .. statsText .. " | Uptime: " .. fmtElapsed())
	setLabelSafe(homeWebhookLabel, string.format("Webhook: %s | PS: %s | Job: %s", hasWebhook and "OK" or "No", hasPsLink and "OK" or "No", jobShort ~= "" and jobShort or "Studio"))

	refreshStatsTab()
end

local scanSignalConn = nil
if okRayfield and type(Rayfield) == "table" and type(Rayfield.CreateWindow) == "function" then
	rayfieldWindow = Rayfield:CreateWindow({
		Name = "Biome Macro",
		LoadingTitle = "Loading System...",
		LoadingSubtitle = "Checking Configuration...",
		ConfigurationSaving = { Enabled = true, FolderName = "AutoFishConfig", FileName = "RayfieldSettings" },
		KeySystem = false,
	})

	local homeTab = rayfieldWindow:CreateTab("Home")
	local statsTab = rayfieldWindow:CreateTab("Stats")
	local mainTab = rayfieldWindow:CreateTab("Main")
	local itemTab = rayfieldWindow:CreateTab("Item")
	local webhookTab = rayfieldWindow:CreateTab("Webhooks")
	local miscTab = rayfieldWindow:CreateTab("Misc")

	-- Home Tab
	homeBiomeLabel = homeTab:CreateLabel("Biome: NORMAL (Scan: ON 3s)")
	homeActivityLabel = homeTab:CreateLabel("Activity Status: Fishing")
	homeBagLabel = homeTab:CreateLabel("Bag / Limit: 0/0 | Cap: Game")
	homeSpotLabel = homeTab:CreateLabel("Spot: Auto (Saved First) | Saved: 0")
	homeFlagsLabel = homeTab:CreateLabel("AutoFish: ON | AutoSell: OFF | AutoReconnect: ON")
	homeStatsLabel = homeTab:CreateLabel("All-Time: Caught: 0 | Fail: 0 | Uptime: 0.00s")
	homeWebhookLabel = homeTab:CreateLabel("Webhook: No | PS: No | Job: -")

	homeTab:CreateButton({
		Name = "Force Sell Now",
		Callback = function()
			player:SetAttribute(attrForceSellReq, (tonumber(player:GetAttribute(attrForceSellReq)) or 0) + 1)
			refreshHomeStatus()
			notifyRayfield("Home", "Force sell requested.", 3)
		end,
	})

	homeTab:CreateButton({
		Name = "Refresh Status Now",
		Callback = function()
			refreshHomeStatus()
			notifyRayfield("Home", "Status refreshed.", 2)
		end,
	})

	-- Stats Tab
	statsTotalBiomesLabel = statsTab:CreateLabel("Total Biomes: 0")
	statsPermBiomesLabel = statsTab:CreateLabel("Permanent Biomes (0): None")
	statsEventBiomesLabel = statsTab:CreateLabel("Event Biomes - Aurora (0): None")
	statsTotalMerchantsLabel = statsTab:CreateLabel("Total Merchants: 0")
	statsMerchantsDetailLabel = statsTab:CreateLabel("Merchants: None")
	statsCaughtLabel = statsTab:CreateLabel("Total Fish Caught: 0")
	statsFailedLabel = statsTab:CreateLabel("Total Fish Failed Caught: 0")
	statsRunningTimeLabel = statsTab:CreateLabel("Total Running Time: 0m 00s")

	statsTab:CreateButton({
		Name = "Save Stats Now",
		Callback = function()
			flushRunningTime(true)
			refreshStatsTab()
			notifyRayfield("Stats", "All-time stats saved.", 3)
		end,
	})

	-- Main Tab
	mainTab:CreateToggle({
		Name = "Auto Fish",
		CurrentValue = player:GetAttribute(attrEnabled) ~= false,
		Flag = "AutoFishEnabled",
		Callback = function(val)
			local state = val == true
			player:SetAttribute(attrEnabled, state)
			if not state then
				player:SetAttribute(attrActive, false)
				if tostring(player:GetAttribute(attrLastActivity) or "") == "In Minigame" then
					player:SetAttribute(attrLastActivity, "Paused")
				end
			end
			refreshHomeStatus()
		end,
	})

	mainTab:CreateToggle({
		Name = "Auto Sell",
		CurrentValue = player:GetAttribute(attrAutoSell) == true,
		Flag = "AutoSellEnabled",
		Callback = function(val)
			player:SetAttribute(attrAutoSell, val == true)
			refreshHomeStatus()
		end,
	})

	mainTab:CreateInput({
		Name = "Max Bag Limit (0 = Game Cap)",
		CurrentValue = tostring(tonumber(player:GetAttribute(attrBagMaxLimit)) or 0),
		PlaceholderText = "e.g. 100",
		RemoveTextAfterFocusLost = false,
		Flag = "BagMaxLimit",
		Callback = function(text)
			local cleaned = tostring(text or ""):gsub("%D", "")
			local num = math.max(0, math.floor(tonumber(cleaned) or 0))
			player:SetAttribute(attrBagMaxLimit, num)
			refreshHomeStatus()
		end,
	})

	mainTab:CreateButton({
		Name = "Scan Nearest Spot (20 studs)",
		Callback = function()
			player:SetAttribute(attrScanReq, (tonumber(player:GetAttribute(attrScanReq)) or 0) + 1)
		end,
	})

	spotDropdown = mainTab:CreateDropdown({
		Name = "Saved Spots",
		Options = buildSpotOptions(),
		CurrentOption = { currentDropdownSelection },
		MultipleOptions = false,
		Flag = "SelectedFishingSpot",
		Callback = function(selected)
			if isApplyingSpotConfig then return end
			local chosen = extractDropdownOption(selected)
			currentDropdownSelection = chosen
			player:SetAttribute(attrSelectedSpot, chosen)
			saveSpotsFile(decodeSpotList(player:GetAttribute(attrSavedSpots)), chosen)
			refreshHomeStatus()
		end,
	})

	mainTab:CreateButton({
		Name = "Remove Selected Spot",
		Callback = function()
			if currentDropdownSelection == "" or currentDropdownSelection == AUTO_SPOT_LABEL then
				notifyRayfield("Spot Manager", "Select a saved spot before removing.", 3)
				return
			end
			local list = decodeSpotList(player:GetAttribute(attrSavedSpots))
			local nextList, removed = {}, false
			for _, entry in ipairs(list) do
				if entry.key == currentDropdownSelection then removed = true else table.insert(nextList, entry) end
			end
			if removed then
				local nextSel = (#nextList > 0) and nextList[1].key or AUTO_SPOT_LABEL
				player:SetAttribute(attrSavedSpots, encodeSpotList(nextList))
				saveSpotsFile(nextList, nextSel)
				refreshSpotDropdown(nextSel)
				refreshHomeStatus()
				notifyRayfield("Spot Manager", "Removed saved spot.", 3)
			end
		end,
	})

	-- Item Tab (หลัง Main)
	itemStatusLabel = itemTab:CreateLabel("Status: Idle | Guard: Waiting Minigame Idle")

	itemTab:CreateToggle({
		Name = "Auto Biome Randomizer (BR)",
		CurrentValue = player:GetAttribute(attrItemBrEnabled) == true,
		Flag = "AutoItemBrEnabled",
		Callback = function(val)
			player:SetAttribute(attrItemBrEnabled, val == true)
		end,
	})

	itemTab:CreateToggle({
		Name = "Auto Strange Controller (SC)",
		CurrentValue = player:GetAttribute(attrItemScEnabled) == true,
		Flag = "AutoItemScEnabled",
		Callback = function(val)
			player:SetAttribute(attrItemScEnabled, val == true)
		end,
	})

	itemTab:CreateInput({
		Name = "Cycle Interval (sec)",
		CurrentValue = tostring(tonumber(player:GetAttribute(attrItemCycleSec)) or 300),
		PlaceholderText = "300",
		RemoveTextAfterFocusLost = false,
		Flag = "ItemCycleSec",
		Callback = function(text)
			local num = math.clamp(tonumber(tostring(text or ""):gsub("[^%d%.]", "")) or 300, 10, 86400)
			player:SetAttribute(attrItemCycleSec, num)
		end,
	})

	itemTab:CreateInput({
		Name = "Delay BR to SC (sec)",
		CurrentValue = tostring(tonumber(player:GetAttribute(attrItemBetweenSec)) or 2.5),
		PlaceholderText = "2.5",
		RemoveTextAfterFocusLost = false,
		Flag = "ItemBetweenSec",
		Callback = function(text)
			local num = math.clamp(tonumber(tostring(text or ""):gsub("[^%d%.]", "")) or 2.5, 2, 10)
			player:SetAttribute(attrItemBetweenSec, num)
		end,
	})

	itemTab:CreateInput({
		Name = "Use Amount",
		CurrentValue = tostring(player:GetAttribute(attrItemAmount) or "1"),
		PlaceholderText = "1",
		RemoveTextAfterFocusLost = false,
		Flag = "ItemUseAmount",
		Callback = function(text)
			local cleaned = tostring(text or ""):gsub("%D", "")
			if cleaned == "" then cleaned = "1" end
			player:SetAttribute(attrItemAmount, cleaned)
		end,
	})

	local initialProtectedSet = decodeProtectedBiomes(player:GetAttribute(attrItemProtectedBiomesJson))
	local initialProtectedList = {}
	for _, b in ipairs(BIOME_LIST) do
		if initialProtectedSet[b] then table.insert(initialProtectedList, b) end
	end

	itemTab:CreateDropdown({
		Name = "Avoid Changing Biomes (Stop BR/SC)",
		Options = BIOME_LIST,
		CurrentOption = initialProtectedList,
		MultipleOptions = true,
		Flag = "ItemProtectedBiomes",
		Callback = function(selected)
			local set = extractMultiBiomeSelection(selected)
			player:SetAttribute(attrItemProtectedBiomesJson, encodeProtectedBiomes(set))
		end,
	})

	itemTab:CreateButton({
		Name = "Test BR / SC Cycle Now",
		Callback = function()
			setLabelSafe(itemStatusLabel, "Status: Queued Test Cycle...")
			player:SetAttribute(attrItemTestReq, (tonumber(player:GetAttribute(attrItemTestReq)) or 0) + 1)
			notifyRayfield("Item", "Queued BR/SC cycle test.", 3)
		end,
	})

	-- Misc Tab
	miscTab:CreateToggle({
		Name = "Biome Detection",
		CurrentValue = player:GetAttribute(attrBiomeScanEnabled) ~= false,
		Flag = "BiomeScanEnabled",
		Callback = function(val)
			player:SetAttribute(attrBiomeScanEnabled, val == true)
			refreshHomeStatus()
		end,
	})

	miscTab:CreateSlider({
		Name = "Scan Interval (seconds)",
		Range = { 1, 10 },
		Increment = 1,
		Suffix = "s",
		CurrentValue = math.clamp(tonumber(player:GetAttribute(attrBiomeScanInterval)) or 3, 1, 10),
		Flag = "BiomeScanInterval",
		Callback = function(val)
			local sec = math.clamp(math.floor(tonumber(val) or 3), 1, 10)
			player:SetAttribute(attrBiomeScanInterval, sec)
			refreshHomeStatus()
		end,
	})

	miscTab:CreateToggle({
		Name = "Auto Reconnect",
		CurrentValue = player:GetAttribute(attrAutoExec) ~= false,
		Flag = "AutoExecEnabled",
		Callback = function(val)
			local state = val == true
			player:SetAttribute(attrAutoExec, state)
			armHostQueueOnTeleport(state)
			player:SetAttribute(attrQueueSync, (tonumber(player:GetAttribute(attrQueueSync)) or 0) + 1)
			refreshHomeStatus()
		end,
	})

	miscTab:CreateButton({
		Name = "Re-arm Auto Reconnect Queue Now",
		Callback = function()
			local enabled = player:GetAttribute(attrAutoExec) ~= false
			armHostQueueOnTeleport(enabled)
			notifyRayfield("Misc", enabled and "Queued Auto Reconnect for next teleport." or "Auto Reconnect is OFF.", 3)
		end,
	})

	-- Webhooks Tab
	webhookTab:CreateInput({
		Name = "Discord Webhook URL",
		CurrentValue = tostring(player:GetAttribute(attrWebhookUrl) or ""),
		PlaceholderText = "https://discord.com/api/webhooks/...",
		RemoveTextAfterFocusLost = false,
		Flag = "BiomeWebhookUrl",
		Callback = function(text)
			player:SetAttribute(attrWebhookUrl, tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", ""))
			refreshHomeStatus()
			trySendSessionStartedWebhook()
		end,
	})

	webhookTab:CreateInput({
		Name = "Private Server Link",
		CurrentValue = tostring(player:GetAttribute(attrPrivateServerLink) or ""),
		PlaceholderText = "https://www.roblox.com/share?code=...&type=Server",
		RemoveTextAfterFocusLost = false,
		Flag = "BiomePrivateServerLink",
		Callback = function(text)
			player:SetAttribute(attrPrivateServerLink, tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", ""))
			refreshHomeStatus()
		end,
	})

	webhookTab:CreateInput({
		Name = "Webhook Debounce (sec)",
		CurrentValue = tostring(tonumber(player:GetAttribute(attrWebhookDebounce)) or 3),
		PlaceholderText = "3",
		RemoveTextAfterFocusLost = false,
		Flag = "BiomeWebhookDebounce",
		Callback = function(text)
			local num = tonumber(text) or 3
			player:SetAttribute(attrWebhookDebounce, math.clamp(num, 0, 60))
		end,
	})

	webhookTab:CreateToggle({
		Name = "Enable Statistic Log",
		CurrentValue = player:GetAttribute(attrStatsLogEnabled) ~= false,
		Flag = "EnableStatisticLog",
		Callback = function(val)
			player:SetAttribute(attrStatsLogEnabled, val == true)
			refreshHomeStatus()
		end,
	})

	webhookTab:CreateInput({
		Name = "Send Every (minute)",
		CurrentValue = tostring(tonumber(player:GetAttribute(attrStatsIntervalMin)) or 15),
		PlaceholderText = "15",
		RemoveTextAfterFocusLost = false,
		Flag = "SendStatsEveryMinutes",
		Callback = function(text)
			local cleaned = tostring(text or ""):gsub("[^%d%.]", "")
			local mins = math.clamp(tonumber(cleaned) or 15, 1, 1440)
			player:SetAttribute(attrStatsIntervalMin, mins)
			refreshHomeStatus()
		end,
	})

	webhookTab:CreateToggle({
		Name = "Merchant Detection",
		CurrentValue = player:GetAttribute(attrMerchantDetectEnabled) ~= false,
		Flag = "MerchantDetectionEnabled",
		Callback = function(val)
			player:SetAttribute(attrMerchantDetectEnabled, val == true)
		end,
	})

	local merchantPingMap = decodeMerchantPingMap(player:GetAttribute(attrMerchantPingJson))
	local merchantRoleMap = decodeMerchantRoleMap(player:GetAttribute(attrMerchantRoleMapJson))

	for _, merchantName in ipairs(MERCHANT_LIST) do
		local safeKey = merchantName:gsub("%s+", "_")
		local curMPing = normalizePingMode(merchantPingMap[merchantName])
		local curMRole = tostring(merchantRoleMap[merchantName] or "")

		webhookTab:CreateDropdown({
			Name = merchantName .. " Ping",
			Options = PING_MODES,
			CurrentOption = { curMPing },
			MultipleOptions = false,
			Flag = "MerchantPing_" .. safeKey,
			Callback = function(selected)
				local chosen = extractDropdownOption(selected)
				if chosen == AUTO_SPOT_LABEL then chosen = "Disable" end
				merchantPingMap[merchantName] = normalizePingMode(chosen)
				player:SetAttribute(attrMerchantPingJson, encodeMerchantPingMap(merchantPingMap))
			end,
		})

		webhookTab:CreateInput({
			Name = merchantName .. " Role ID",
			CurrentValue = curMRole,
			PlaceholderText = "Role ID for " .. merchantName,
			RemoveTextAfterFocusLost = false,
			Flag = "MerchantRole_" .. safeKey,
			Callback = function(text)
				merchantRoleMap[merchantName] = tostring(text or ""):gsub("%D", "")
				player:SetAttribute(attrMerchantRoleMapJson, encodeMerchantRoleMap(merchantRoleMap))
			end,
		})
	end

	local pingMap = decodePingMap(player:GetAttribute(attrWebhookPingJson))
	local roleMap = decodeRoleMap(player:GetAttribute(attrWebhookRoleMapJson))

	for _, biomeName in ipairs(BIOME_LIST) do
		local safeKey = biomeName:gsub("%s+", "_")
		local curMode = normalizePingMode(pingMap[biomeName])
		local curRole = tostring(roleMap[biomeName] or "")

		webhookTab:CreateDropdown({
			Name = biomeName .. " Ping",
			Options = PING_MODES,
			CurrentOption = { curMode },
			MultipleOptions = false,
			Flag = "BiomePing_" .. safeKey,
			Callback = function(selected)
				local chosen = extractDropdownOption(selected)
				if chosen == AUTO_SPOT_LABEL then chosen = "Disable" end
				pingMap[biomeName] = normalizePingMode(chosen)
				player:SetAttribute(attrWebhookPingJson, encodePingMap(pingMap))
			end,
		})

		webhookTab:CreateInput({
			Name = biomeName .. " Role ID",
			CurrentValue = curRole,
			PlaceholderText = "Role ID for " .. biomeName,
			RemoveTextAfterFocusLost = false,
			Flag = "BiomeRole_" .. safeKey,
			Callback = function(text)
				roleMap[biomeName] = tostring(text or ""):gsub("%D", "")
				player:SetAttribute(attrWebhookRoleMapJson, encodeRoleMap(roleMap))
			end,
		})
	end

	webhookTab:CreateButton({
		Name = "Send Test Webhook",
		Callback = function()
			player:SetAttribute(attrWebhookTestReq, (tonumber(player:GetAttribute(attrWebhookTestReq)) or 0) + 1)
			notifyRayfield("Biome Webhook", "Test request queued.", 3)
		end,
	})

	pcall(function() Rayfield:LoadConfiguration() end)
	Rayfield:SetVisibility(false)
	trySendSessionStartedWebhook()

	local postLoadSpots, postLoadSelected = loadSpotsFile()
	local finalSpots = normalizeSpotList(postLoadSpots)
	if #finalSpots == 0 then finalSpots = decodeSpotList(player:GetAttribute(attrSavedSpots)) end
	player:SetAttribute(attrSavedSpots, encodeSpotList(finalSpots))

	local finalSelected = postLoadSelected
	if not finalSelected or finalSelected == "" then finalSelected = (#finalSpots > 0) and finalSpots[1].key or AUTO_SPOT_LABEL end
	saveSpotsFile(finalSpots, finalSelected)
	refreshSpotDropdown(finalSelected)
	refreshHomeStatus()

	task.spawn(function()
		local saveTick = 0
		while player.Parent and player:GetAttribute(attrSession) == bridgeSession do
			saveTick += 1
			flushRunningTime(saveTick % 15 == 0)
			refreshHomeStatus()
			task.wait(1)
		end
		flushRunningTime(true)
	end)

	local lastScanSeqSeen = tonumber(player:GetAttribute(attrScanSeq)) or 0
	scanSignalConn = player:GetAttributeChangedSignal(attrScanSeq):Connect(function()
		if player:GetAttribute(attrSession) ~= bridgeSession then return end
		local seq = tonumber(player:GetAttribute(attrScanSeq)) or 0
		if seq == lastScanSeqSeen then return end
		lastScanSeqSeen = seq

		local okScan = player:GetAttribute(attrScanOk) == true
		local sx, sy, sz = roundCoord(player:GetAttribute(attrScanX)), roundCoord(player:GetAttribute(attrScanY)), roundCoord(player:GetAttribute(attrScanZ))
		local msg = tostring(player:GetAttribute(attrScanMsg) or "")
		if not okScan or not sx or not sy or not sz then
			notifyRayfield("Fishing Spot", msg ~= "" and msg or "No fishing spot found within 20 studs.", 4)
			return
		end

		local posKey = makePosKey(sx, sy, sz)
		local list = decodeSpotList(player:GetAttribute(attrSavedSpots))
		local updated = false
		for _, entry in ipairs(list) do
			if (Vector3.new(entry.x, entry.y, entry.z) - Vector3.new(sx, sy, sz)).Magnitude <= 4 then
				entry.x, entry.y, entry.z, entry.key = sx, sy, sz, posKey
				updated = true; break
			end
		end
		if not updated then table.insert(list, { key = posKey, x = sx, y = sy, z = sz }) end
		player:SetAttribute(attrSavedSpots, encodeSpotList(list))
		saveSpotsFile(list, posKey)
		refreshSpotDropdown(posKey)
		refreshHomeStatus()
		notifyRayfield("Fishing Spot", (updated and "Updated spot: " or "Saved new spot: ") .. posKey, 3)
	end)
else
	warn("[ui] Rayfield load failed, keeping bridge attributes only")
end

-- Branch A (Independent): Toggleable UI Biome Scanner + Persistent Biome Counter + Webhook Watcher
task.spawn(function()
	local cachedContainer: Instance? = nil
	local lastGlitchedRawLogged = ""

	local function countDirectTextLabels(inst: Instance): number
		local n = 0
		for _, child in ipairs(inst:GetChildren()) do if child:IsA("TextLabel") then n += 1 end end
		return n
	end

	local function findBiomeContainer(root: Instance, depth: number?): Instance?
		local d = depth or 0
		if d > 10 then return nil end
		for _, child in ipairs(root:GetChildren()) do
			if child:IsA("TextLabel") and countDirectTextLabels(child) >= 2 then return child end
			local deeper = findBiomeContainer(child, d + 1)
			if deeper then return deeper end
		end
		return nil
	end

	local function isGlitchOverlayLabel(lbl: TextLabel): boolean
		local c = lbl.TextColor3
		local isRed = math.abs(c.R - 1) < 0.05 and math.abs(c.G - 0.341176) < 0.05 and math.abs(c.B - 0.341176) < 0.05
		local isBlue = math.abs(c.R - 0.309804) < 0.05 and math.abs(c.G - 0.756863) < 0.05 and math.abs(c.B - 1) < 0.05
		return (isRed or isBlue) and (not lbl.Visible or lbl.ZIndex < 2)
	end

	local function scanUiBiome(): string?
		local playerGui = player:FindFirstChildOfClass("PlayerGui")
		if not playerGui then return nil end
		local searchRoot: Instance = playerGui:FindFirstChild("MainInterface") or playerGui
		if cachedContainer and (not cachedContainer.Parent or countDirectTextLabels(cachedContainer) < 2) then cachedContainer = nil end
		if not cachedContainer then
			cachedContainer = findBiomeContainer(searchRoot, 0)
			if not cachedContainer and searchRoot ~= playerGui then cachedContainer = findBiomeContainer(playerGui, 0) end
		end
		if not cachedContainer then return nil end
		local fallbackBiome: string? = nil
		for _, child in ipairs(cachedContainer:GetChildren()) do
			if child:IsA("TextLabel") and not isGlitchOverlayLabel(child) then
				local rawText = child.Text
				local biome = normalizeBiomeName(rawText)
				if biome then
					if biome == "GLITCHED" and rawText ~= lastGlitchedRawLogged then
						lastGlitchedRawLogged = rawText
						print("[biome raw]", biome, rawText)
					end
					if child.ZIndex >= 2 then return biome end
					fallbackBiome = fallbackBiome or biome
				end
			end
		end
		return fallbackBiome
	end

	local lastBiomeState = nil
	local pendingTransition = nil
	local lastSendAt = 0
	local lastNotifiedBiome = nil
	local glitchedLatched = false
	local lastTestSeen = tonumber(player:GetAttribute(attrWebhookTestReq)) or 0

	local function buildMention(biomeName: string): (string, table)
		local pMap = decodePingMap(player:GetAttribute(attrWebhookPingJson))
		local rMap = decodeRoleMap(player:GetAttribute(attrWebhookRoleMapJson))
		local mode = normalizePingMode(pMap[biomeName])
		local roleId = tostring(rMap[biomeName] or ""):gsub("%D", "")
		if mode == "Everyone" then return "@everyone", { parse = { "everyone" } } end
		if mode == "Role" and roleId ~= "" then return string.format("<@&%s>", roleId), { parse = {}, roles = { roleId } } end
		return "", { parse = {} }
	end

	local function getDiscordTimestampTag(): string
		local epoch = nil
		pcall(function() epoch = os.time() end)
		if type(epoch) ~= "number" or epoch <= 0 then return "" end
		return string.format("<t:%d:F> (<t:%d:R>)", epoch, epoch)
	end

	local function buildEmbed(kind: string, prevBiome: string, currBiome: string)
		local psLink = tostring(player:GetAttribute(attrPrivateServerLink) or ""):gsub("^%s+", ""):gsub("%s+$", "")
		local title = getDiscordTimestampTag()
		if title == "" then title = os.date("!%A, %B %d, %Y at %I:%M %p UTC") end

		local description, color, thumbBiome, countBiome = "", BIOME_COLORS[currBiome] or 0x5865F2, currBiome, currBiome
		local includePrivateServer = false
		if kind == "spawn" then
			description = string.format("> # Biome Started - %s", currBiome)
			color = BIOME_COLORS[currBiome] or 0x57F287
			thumbBiome = currBiome; countBiome = currBiome; includePrivateServer = true
		elseif kind == "ended" then
			description = string.format("> # Biome Ended - %s", prevBiome)
			color = BIOME_COLORS[prevBiome] or 0xED4245
			thumbBiome = prevBiome; countBiome = prevBiome; includePrivateServer = false
		else
			description = string.format("> # Biome Webhook Test - %s", currBiome)
			color = BIOME_COLORS[currBiome] or 0x5865F2
			thumbBiome = currBiome; countBiome = currBiome; includePrivateServer = true
		end

		local sCount = sessionStats.biomeCounts[countBiome] or 0
		local aCount = persistentStats.biomeCounts[countBiome] or 0

		local fields = {
			{ name = "Biome Change", value = string.format("%s -> %s", prevBiome, currBiome), inline = true },
			{ name = "Session Time", value = formatSessionTime(), inline = true },
			{ name = "Seen Count (Session / All-Time)", value = string.format("%d / %d (%s)", sCount, aCount, countBiome), inline = true },
		}
		if includePrivateServer and psLink ~= "" then table.insert(fields, { name = "Private Server", value = psLink, inline = false }) end

		local embed = {
			title = title, description = description, color = color, fields = fields,
			timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
		}
		local thumbUrl = tostring(BIOME_THUMBNAILS[thumbBiome] or ""):gsub("^%s+", ""):gsub("%s+$", "")
		if thumbUrl ~= "" then embed.thumbnail = { url = thumbUrl } end
		return embed
	end

	local function flushTransitions(transitions, isTest: boolean?)
		local url = getWebhookUrlTrimmed()
		if url == "" then
			if isTest then notifyRayfield("Biome Webhook", "Set Discord Webhook URL first.", 3) end
			return
		end
		local debounceSec = math.clamp(tonumber(player:GetAttribute(attrWebhookDebounce)) or 3, 0, 60)
		local now = os.clock()
		if not isTest and debounceSec > 0 and (now - lastSendAt < debounceSec) then return end
		lastSendAt = now

		local embeds = {}
		local mentionContent, allowedMentions = "", { parse = {} }
		for _, tr in ipairs(transitions) do
			if tr.kind == "test" then
				mentionContent, allowedMentions = buildMention(tr.curr)
				table.insert(embeds, buildEmbed("test", tr.prev, tr.curr))
			elseif tr.kind == "single" then
				if tr.curr ~= "NORMAL" then
					mentionContent, allowedMentions = buildMention(tr.curr)
					table.insert(embeds, buildEmbed("spawn", tr.prev, tr.curr))
				elseif tr.prev ~= "NORMAL" then
					table.insert(embeds, buildEmbed("ended", tr.prev, tr.curr))
				end
			elseif tr.kind == "merged" then
				if tr.prev ~= "NORMAL" then table.insert(embeds, buildEmbed("ended", tr.prev, tr.curr)) end
				if tr.curr ~= "NORMAL" then
					mentionContent, allowedMentions = buildMention(tr.curr)
					table.insert(embeds, buildEmbed("spawn", tr.prev, tr.curr))
				end
			end
		end
		if #embeds == 0 then return end

		local body = HttpService:JSONEncode({ content = mentionContent, embeds = embeds, allowed_mentions = allowedMentions })
		task.spawn(function()
			local ok, res = httpPostJson(url, body)
			if not ok then warn("[biome webhook] post failed:", res)
			elseif type(res) == "table" and res.StatusCode and (res.StatusCode < 200 or res.StatusCode >= 300) then
				warn("[biome webhook] discord rejected:", res.StatusCode, res.Body)
			elseif isTest then notifyRayfield("Biome Webhook", "Test webhook sent.", 3) end
		end)
	end

	local testWebhookConn = player:GetAttributeChangedSignal(attrWebhookTestReq):Connect(function()
		if player:GetAttribute(attrSession) ~= bridgeSession then return end
		local req = tonumber(player:GetAttribute(attrWebhookTestReq)) or 0
		if req ~= lastTestSeen then
			lastTestSeen = req
			local sample = normalizeBiomeName(player:GetAttribute(attrBiomeCurrent)) or "WINDY"
			flushTransitions({ { kind = "test", prev = "NORMAL", curr = sample } }, true)
		end
	end)

	while player.Parent and player:GetAttribute(attrSession) == bridgeSession do
		local okLoop, loopErr = pcall(function()
			if player:GetAttribute(attrBiomeScanEnabled) ~= false then
				local curr = scanUiBiome()
				if curr and KNOWN_BIOMES[curr] then
					if curr ~= normalizeBiomeName(player:GetAttribute(attrBiomeCurrent)) then
						player:SetAttribute(attrBiomeCurrent, curr)
						player:SetAttribute(attrBiomeSeq, (tonumber(player:GetAttribute(attrBiomeSeq)) or 0) + 1)
					end
					if curr ~= "GLITCHED" then glitchedLatched = false end

					if lastBiomeState == nil then
						lastBiomeState = curr
						recordBiomeEncounter(curr)
						if curr == "GLITCHED" then glitchedLatched = true end
					elseif pendingTransition then
						local nextPrev, nextCurr = pendingTransition.prev, curr
						pendingTransition = nil
						lastBiomeState = nextCurr
						if nextCurr == "GLITCHED" and glitchedLatched then
							-- already latched
						else
							local trKind = (nextCurr ~= nextPrev) and "merged" or "single"
							if nextCurr ~= nextPrev then recordBiomeEncounter(nextCurr) end
							if nextCurr == "GLITCHED" then glitchedLatched = true end
							if nextCurr ~= lastNotifiedBiome or trKind == "merged" then
								lastNotifiedBiome = nextCurr
								flushTransitions({ { kind = trKind, prev = nextPrev, curr = nextCurr } }, false)
							end
						end
					elseif curr ~= lastBiomeState then
						if curr == "GLITCHED" and glitchedLatched then
							lastBiomeState = curr
						else
							pendingTransition = { prev = lastBiomeState, curr = curr }
						end
					end
				end
			end
		end)
		if not okLoop then warn("[biome scanner]", loopErr) end
		local interval = math.clamp(tonumber(player:GetAttribute(attrBiomeScanInterval)) or 3, 1, 10)
		task.wait(math.max(0.5, interval / 2))
	end

	pcall(function() testWebhookConn:Disconnect() end)
end)

-- Standalone Merchant Detector + Counter
do
	local merchantEnv = getEnv()
	local merchantSessionId = HttpService:GenerateGUID(false)
	merchantEnv.__MerchantDetectorSession = merchantSessionId
	player:SetAttribute("__MerchantDetectorSession", merchantSessionId)

	task.spawn(function()
		local function isAlive(): boolean
			return player.Parent ~= nil
				and merchantEnv.__MerchantDetectorSession == merchantSessionId
				and player:GetAttribute("__MerchantDetectorSession") == merchantSessionId
		end

		local function getMerchantColor(tag: string): number
			return MERCHANT_COLORS[tag] or MERCHANT_DEFAULT_COLOR
		end

		local function getMerchantThumbnail(tag: string): string
			local raw = tostring(MERCHANT_THUMBNAILS[tag] or MERCHANT_DEFAULT_THUMBNAIL or "")
			return raw:gsub("^%s+", ""):gsub("%s+$", "")
		end

		local function buildMerchantMention(tag: string): (string, table)
			local pMap = decodeMerchantPingMap(player:GetAttribute(attrMerchantPingJson))
			local rMap = decodeMerchantRoleMap(player:GetAttribute(attrMerchantRoleMapJson))
			local mode = normalizePingMode(pMap[tag])
			local roleId = tostring(rMap[tag] or ""):gsub("%D", "")
			if mode == "Everyone" then return "@everyone", { parse = { "everyone" } } end
			if mode == "Role" and roleId ~= "" then return string.format("<@&%s>", roleId), { parse = {}, roles = { roleId } } end
			return "", { parse = {} }
		end

		local function postMerchantWebhook(tag: string, text: string)
			local url = getWebhookUrlTrimmed()
			if url == "" then return end
			local mentionContent, allowedMentions = buildMerchantMention(tag)
			local fields = {
				{ name = "Merchant", value = tag, inline = true },
				{ name = "Seen (Session / All-Time)", value = string.format("%d / %d", sessionStats.merchantCounts[tag] or 0, persistentStats.merchantCounts[tag] or 0), inline = true },
				{ name = "Session Time", value = formatSessionTime(), inline = true },
			}
			local ps = tostring(player:GetAttribute(attrPrivateServerLink) or ""):gsub("^%s+", ""):gsub("%s+$", "")
			if ps ~= "" then table.insert(fields, { name = "Private Server", value = ps, inline = false }) end
			local embed = {
				title = "Merchant Detected", description = "> # " .. tag .. "\n" .. text,
				color = getMerchantColor(tag), fields = fields, timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
			}
			local thumbUrl = getMerchantThumbnail(tag)
			if thumbUrl ~= "" then embed.thumbnail = { url = thumbUrl } end
			local body = HttpService:JSONEncode({ content = mentionContent, embeds = { embed }, allowed_mentions = allowedMentions })
			task.spawn(function()
				local ok, res = httpPostJson(url, body)
				if not ok then warn("[merchant webhook] post failed:", res) end
			end)
		end

		local function isAllowedMerchantChannel(msg: TextChatMessage): boolean
			local ch = msg.TextChannel
			if not ch then return true end
			local chName = tostring(ch.Name or "")
			if MERCHANT_CHANNELS[chName] then return true end
			if chName:find("RBXGeneral", 1, true) then return true end
			return false
		end

		local function stripRichText(raw: string): string
			local s = tostring(raw or "")
			s = s:gsub("<[^>]->", "")
			s = s:gsub("&lt;", "<"):gsub("&gt;", ">"):gsub("&amp;", "&"):gsub("&quot;", '"')
			return s:match("^%s*(.-)%s*$") or ""
		end

		local function getCombinedMessageText(msg: TextChatMessage): string
			local prefix = stripRichText(tostring(msg.PrefixText or ""))
			local body = stripRichText(tostring(msg.Text or ""))
			if prefix ~= "" and body ~= "" then
				if body:sub(1, #prefix) == prefix then return body end
				return prefix .. " " .. body
			end
			return body ~= "" and body or prefix
		end

		local function isPlayerChatMessage(msg: TextChatMessage, text: string): boolean
			local trimmed = text:match("^%s*(.-)%s*$") or ""
			local low = trimmed:lower()
			if low:match("^%[merchant%]%s*:") then return false end
			if trimmed:match("^%[[^%]]+%]%s*:") then return true end
			for _, plr in ipairs(Players:GetPlayers()) do
				local u = plr.Name:lower():gsub("(%W)", "%%%1")
				local d = plr.DisplayName:lower():gsub("(%W)", "%%%1")
				if low:match("^" .. u .. "%s*:") or low:match("^" .. d .. "%s*:") then return true end
			end
			if msg.TextSource ~= nil then
				local srcUserId = tonumber(msg.TextSource.UserId) or 0
				for _, plr in ipairs(Players:GetPlayers()) do
					if plr.UserId == srcUserId and srcUserId > 0 then return true end
				end
			end
			return false
		end

		local function matchMerchantMessage(text: string): string?
			local low = stripRichText(text):lower()
			if low == "" then return nil end
			if low:find("has found", 1, true) then return nil end
			if low:match("^%[tip%]%s*:") or low:find("[tip]:", 1, true) then return nil end
			if not low:match("%f[%a]merchant%f[^%a]") then return nil end
			for _, kw in ipairs(MERCHANT_KEYWORDS) do
				local cleanKw = tostring(kw):lower():gsub("^%s+", ""):gsub("%s+$", "")
				if cleanKw ~= "" and cleanKw ~= "merchant" then
					local escaped = cleanKw:gsub("(%W)", "%%%1")
					if low:match("%f[%a]" .. escaped .. "%f[^%a]") then return cleanKw:upper() end
				end
			end
			return nil
		end

		local seenMerchant, lastSweep = {}, os.clock()
		local function dedupeMerchant(key: string, ttl: number): boolean
			local now = os.clock()
			if now - lastSweep > 60 then lastSweep = now; table.clear(seenMerchant) end
			local prev = seenMerchant[key]
			if prev and (now - prev) < ttl then return false end
			seenMerchant[key] = now
			return true
		end

		local merchantConn = TextChatService.MessageReceived:Connect(function(msg)
			if not isAlive() then return end
			if player:GetAttribute(attrMerchantDetectEnabled) == false then return end
			if not isAllowedMerchantChannel(msg) then return end
			local text = getCombinedMessageText(msg)
			if text == "" or isPlayerChatMessage(msg, text) then return end
			local tag = matchMerchantMessage(text)
			if not tag then return end
			local cleanText = stripRichText(text)
			if cleanText == "" then return end
			local key = tag .. "|" .. cleanText
			if not dedupeMerchant(key, 20) then return end
			print("[merchant chat]", tag, "|", cleanText)
			recordMerchantEncounter(tag)
			player:SetAttribute(attrMerchantEventTag, tag)
			player:SetAttribute(attrMerchantEventSeq, (tonumber(player:GetAttribute(attrMerchantEventSeq)) or 0) + 1)
			postMerchantWebhook(tag, cleanText)
		end)

		while isAlive() do task.wait(1) end
		pcall(function() merchantConn:Disconnect() end)
	end)
end

-- Branch D (Independent): Auto BR / SC Controller (UI Nav + Button:Activate() for Use)
task.spawn(function()
	local ITEM_CONFIG = {
		openInventoryDelaySec = 0.25,
		tabSwitchDelaySec = 0.15,
		searchDebounceSec = 0.25,
		scrollDelaySec = 0.08,
		selectFocusDelaySec = 0.08,
		afterSelectDelaySec = 0.15,
		amountFocusDelaySec = 0.10,
		closeInventoryDelaySec = 0.25,
		checkDelaySec = 1,
		lockTimeoutSec = 15,
	}

	local lastCycleUse = -999999
	local firstBootPending = true
	local lastTestReqSeen = tonumber(player:GetAttribute(attrItemTestReq)) or 0

	local function getCurrentBiomeSafe(): string
		return normalizeBiomeName(player:GetAttribute(attrBiomeCurrent)) or "NORMAL"
	end

	local function isProtectedBiome(biomeName: string): boolean
		local protSet = decodeProtectedBiomes(player:GetAttribute(attrItemProtectedBiomesJson))
		return protSet[biomeName] == true
	end

	local function canRunItemCycleNow(): (boolean, string)
		if player:GetAttribute(attrSelling) == true then
			return false, "Selling"
		end
		local lastAct = tostring(player:GetAttribute(attrLastActivity) or "")
		if lastAct:find("^Selling") then
			return false, lastAct
		end
		if player:GetAttribute(attrEnabled) == true and (player:GetAttribute(attrActive) == true or lastAct == "In Minigame") then
			return false, "In Minigame"
		end
		return true, "Ready"
	end

	local function dismissKeyboardQuietly()
		pcall(function()
			local pGui = player:FindFirstChildOfClass("PlayerGui")
			local main = pGui and pGui:FindFirstChild("MainInterface")
			local inv = main and main:FindFirstChild("Inventory")
			local items = inv and inv:FindFirstChild("Items")
			local content = items and items:FindFirstChild("Search") and items.Search:FindFirstChild("Content")
			if content and content:IsA("TextBox") and content:IsFocused() then
				content:ReleaseFocus(false)
			end
			local useAmount = inv and inv:FindFirstChild("Index") and inv.Index:FindFirstChild("ItemIndex")
				and inv.Index.ItemIndex:FindFirstChild("UseHolder") and inv.Index.ItemIndex.UseHolder:FindFirstChild("UseAmount")
			if useAmount and useAmount:IsA("TextBox") and useAmount:IsFocused() then
				useAmount:ReleaseFocus(false)
			end
		end)
		pcall(function() GuiService.SelectedObject = nil end)
	end

	local function getInventoryUi()
		local pGui = player:FindFirstChildOfClass("PlayerGui")
		local main = pGui and pGui:FindFirstChild("MainInterface")
		return main and main:FindFirstChild("Inventory") or nil
	end

	local function setInventoryVisible(visible: boolean)
		local inv = getInventoryUi()
		if not inv then return end
		pcall(function() (inv :: any).Visible = visible end)
		if not visible then dismissKeyboardQuietly() end
	end

	local function getItemsUi()
		local inv = getInventoryUi()
		return inv and inv:FindFirstChild("Items") or nil
	end

	local function getUseHolder()
		local inv = getInventoryUi()
		local index = inv and inv:FindFirstChild("Index")
		local itemIndex = index and index:FindFirstChild("ItemIndex")
		local useHolder = itemIndex and itemIndex:FindFirstChild("UseHolder")
		if not useHolder then return nil, nil, nil end
		return useHolder, useHolder:FindFirstChild("UseAmount"), useHolder:FindFirstChild("UseButton")
	end

	local function resolveGuiButton(inst: Instance?): GuiObject?
		if not inst then return nil end
		if inst:IsA("GuiButton") then return inst end
		local btn = inst:FindFirstChild("Button")
		if btn and btn:IsA("GuiObject") then return btn end
		local anyBtn = inst:FindFirstChildWhichIsA("GuiButton", true)
		if anyBtn then return anyBtn end
		return inst:IsA("GuiObject") and inst or nil
	end

	local function scrollToItem(scroll: ScrollingFrame, target: GuiObject)
		local targetY = (target.AbsolutePosition.Y - scroll.AbsolutePosition.Y) + scroll.CanvasPosition.Y
		local centeredY = math.max(0, targetY - (scroll.AbsoluteSize.Y * 0.5) + (target.AbsoluteSize.Y * 0.5))
		scroll.CanvasPosition = Vector2.new(scroll.CanvasPosition.X, centeredY)
	end

	local function pressNavConfirm(): boolean
		local vim = getVim()
		if not vim then return false end
		local ok1 = pcall(function() vim:SendKeyEvent(true, Enum.KeyCode.Return, false, game) end)
		task.wait(0.04)
		local ok2 = pcall(function() vim:SendKeyEvent(false, Enum.KeyCode.Return, false, game) end)
		if ok1 and ok2 then return true end
		local ok3 = pcall(function() vim:SendKeyEvent(true, Enum.KeyCode.ButtonA, false, game) end)
		task.wait(0.04)
		local ok4 = pcall(function() vim:SendKeyEvent(false, Enum.KeyCode.ButtonA, false, game) end)
		return ok3 and ok4
	end

	local function selectWithUiNav(target: Instance?): GuiObject?
		local guiObj = resolveGuiButton(target)
		if not guiObj or not guiObj.Parent then return nil end
		local scroll = guiObj:FindFirstAncestorOfClass("ScrollingFrame")
		if scroll then
			scrollToItem(scroll, guiObj)
			task.wait(ITEM_CONFIG.scrollDelaySec)
		end
		pcall(function() GuiService.SelectedObject = guiObj end)
		task.wait(ITEM_CONFIG.selectFocusDelaySec)
		pressNavConfirm()
		return guiObj
	end

	local function activateUseButton(useButton: Instance?): boolean
		local btn = resolveGuiButton(useButton)
		if not btn or not btn.Parent then return false end
		if btn.Visible == false or (btn:IsA("GuiButton") and btn.Active == false) then
			return false
		end

		pcall(function() GuiService.SelectedObject = btn end)
		task.wait(0.05)

		if btn:IsA("TextButton") or btn:IsA("ImageButton") then
			local ok = pcall(function() (btn :: any):Activate() end)
			if ok then
				task.wait(0.08)
				return true
			end
		end

		local g = getEnv()
		if type(g.getconnections) == "function" then
			for _, sigName in ipairs({ "Activated", "MouseButton1Click" }) do
				local okSig, sig = pcall(function() return (btn :: any)[sigName] end)
				if okSig and sig then
					local okConn, conns = pcall(g.getconnections, sig)
					if okConn and type(conns) == "table" and #conns > 0 then
						for _, c in ipairs(conns) do
							if type(c.Fire) == "function" then pcall(function() c:Fire() end)
							elseif type(c.Function) == "function" then pcall(c.Function) end
						end
						return true
					end
				end
			end
		end

		return pressNavConfirm()
	end

	local function matchItemName(inst: Instance, queryLower: string): boolean
		if inst.Name:lower():find(queryLower, 1, true) then return true end
		for _, d in ipairs(inst:GetDescendants()) do
			if d:IsA("TextLabel") or d:IsA("TextButton") then
				if d.Text:lower():find(queryLower, 1, true) then return true end
			end
		end
		return false
	end

	local function findInventoryItem(itemName: string): Instance?
		local items = getItemsUi()
		if not items then return nil end

		local itemsTab = items:FindFirstChild("ItemsTab")
		if itemsTab then
			selectWithUiNav(itemsTab)
			task.wait(ITEM_CONFIG.tabSwitchDelaySec)
		end

		local search = items:FindFirstChild("Search")
		local content = search and search:FindFirstChild("Content")
		if content and (content:IsA("TextBox") or content:IsA("TextLabel")) then
			pcall(function()
				content.Text = itemName
				if content:IsA("TextBox") then content:ReleaseFocus(false) end
			end)
			task.wait(ITEM_CONFIG.searchDebounceSec)
		end

		local itemGrid = items:FindFirstChild("ItemGrid")
		local scroll = itemGrid and itemGrid:FindFirstChild("ItemGridScrollingFrame")
		if not scroll or not scroll:IsA("ScrollingFrame") then return nil end

		local queryLower = itemName:lower()
		for _, child in ipairs(scroll:GetDescendants()) do
			if (child:IsA("GuiObject") or child:IsA("Frame")) and matchItemName(child, queryLower) then
				return child
			end
		end
		return nil
	end

	local function confirmSelectedItemUse(amount: string?): boolean
		local useHolder, useAmount, useButton = getUseHolder()
		if not useHolder or not useButton then return false end

		local qty = tostring(amount or "1")
		if useAmount and (useAmount:IsA("TextBox") or useAmount:IsA("TextLabel")) then
			pcall(function()
				useAmount.Text = qty
				if useAmount:IsA("TextBox") then useAmount:ReleaseFocus(false) end
			end)
			task.wait(ITEM_CONFIG.amountFocusDelaySec)
		end

		setLabelSafe(itemStatusLabel, "Status: Activating Use (" .. qty .. ")...")
		return activateUseButton(useButton)
	end

	local function useItemInOpenInventory(itemName: string, amount: string?): boolean
		setLabelSafe(itemStatusLabel, "Status: Finding " .. itemName .. "...")
		local matched = findInventoryItem(itemName)
		if not matched then return false end
		local targetBtn = matched:FindFirstChild("Button") or matched
		setLabelSafe(itemStatusLabel, "Status: Selecting " .. itemName .. "...")
		if not selectWithUiNav(targetBtn) then return false end
		task.wait(ITEM_CONFIG.afterSelectDelaySec)
		return confirmSelectedItemUse(amount or "1")
	end

	local function runBrScCycle(forceTest: boolean?)
		local brEnabled = player:GetAttribute(attrItemBrEnabled) == true
		local scEnabled = player:GetAttribute(attrItemScEnabled) == true
		if not brEnabled and not scEnabled then
			setLabelSafe(itemStatusLabel, "Status: Idle (BR & SC OFF)")
			return
		end

		local okWindow, reason = canRunItemCycleNow()
		if not okWindow then
			setLabelSafe(itemStatusLabel, "Status: Waiting (" .. reason .. ")")
			return
		end

		local startBiome = getCurrentBiomeSafe()
		if not forceTest and isProtectedBiome(startBiome) then
			lastCycleUse = os.clock()
			setLabelSafe(itemStatusLabel, "Status: Skipped (Protected Biome: " .. startBiome .. ")")
			return
		end

		player:SetAttribute(attrItemBusy, true)
		local releaseTask = task.delay(ITEM_CONFIG.lockTimeoutSec, function()
			player:SetAttribute(attrItemBusy, false)
			setInventoryVisible(false)
		end)

		setLabelSafe(itemStatusLabel, "Status: Opening Inventory...")
		setInventoryVisible(true)
		task.wait(ITEM_CONFIG.openInventoryDelaySec)

		local amount = tostring(player:GetAttribute(attrItemAmount) or "1")
		local betweenSec = math.clamp(tonumber(player:GetAttribute(attrItemBetweenSec)) or 2.5, 2, 10)
		local usedAny = false
		local usedBr = false
		local stoppedByBiome = false

		if brEnabled then
			local okPre, preReason = canRunItemCycleNow()
			if not okPre then
				stoppedByBiome = true
				setLabelSafe(itemStatusLabel, "Status: Aborted BR (" .. preReason .. ")")
			else
				if useItemInOpenInventory("Biome Randomizer", amount) then
					usedBr = true
					usedAny = true
				end
				local afterBrBiome = getCurrentBiomeSafe()
				if not forceTest and isProtectedBiome(afterBrBiome) then
					stoppedByBiome = true
					setLabelSafe(itemStatusLabel, "Status: Done Early (Biome: " .. afterBrBiome .. ")")
				end
			end
		end

		if scEnabled and not stoppedByBiome then
			local okMid, midReason = canRunItemCycleNow()
			if not okMid then
				setLabelSafe(itemStatusLabel, "Status: Aborted SC (" .. midReason .. ")")
			else
				if usedBr then
					setLabelSafe(itemStatusLabel, string.format("Status: Waiting SC (%.1fs)...", betweenSec))
					task.wait(betweenSec)
				end
				if canRunItemCycleNow() then
					if useItemInOpenInventory("Strange Controller", amount) then
						usedAny = true
					end
					local afterScBiome = getCurrentBiomeSafe()
					if not forceTest and isProtectedBiome(afterScBiome) then
						setLabelSafe(itemStatusLabel, "Status: Done Early (Biome: " .. afterScBiome .. ")")
					end
				end
			end
		end

		setLabelSafe(itemStatusLabel, "Status: Closing Inventory...")
		task.wait(ITEM_CONFIG.closeInventoryDelaySec)
		setInventoryVisible(false)
		pcall(task.cancel, releaseTask)
		player:SetAttribute(attrItemBusy, false)

		if usedAny or stoppedByBiome then
			lastCycleUse = os.clock()
			if not stoppedByBiome then
				setLabelSafe(itemStatusLabel, "Status: Cycle Done (Biome: " .. getCurrentBiomeSafe() .. ")")
			end
		else
			setLabelSafe(itemStatusLabel, "Status: No Item Used")
		end
	end

	while player.Parent and player:GetAttribute(attrSession) == bridgeSession do
		task.wait(ITEM_CONFIG.checkDelaySec)
		if player:GetAttribute(attrItemBusy) == true then continue end

		local testReq = tonumber(player:GetAttribute(attrItemTestReq)) or 0
		if testReq ~= lastTestReqSeen then
			lastTestReqSeen = testReq
			runBrScCycle(true)
			continue
		end

		local brEnabled = player:GetAttribute(attrItemBrEnabled) == true
		local scEnabled = player:GetAttribute(attrItemScEnabled) == true
		if not brEnabled and not scEnabled then continue end

		local okWindow, reason = canRunItemCycleNow()
		if not okWindow then
			setLabelSafe(itemStatusLabel, "Status: Waiting (" .. reason .. ")")
			continue
		end

		local cycleSec = math.clamp(tonumber(player:GetAttribute(attrItemCycleSec)) or 300, 10, 86400)
		local now = os.clock()
		if firstBootPending then
			firstBootPending = false
			runBrScCycle(false)
		elseif (now - lastCycleUse) >= cycleSec then
			runBrScCycle(false)
		end
	end
end)

-- Branch B (Independent): Host VIM Bridge + Exit Stats Flush
local hostVimInput = createVimReelInput()
local lastPulseSeen = 0
local bridgeStop = false
local exitStatsSent = false

local function sendExitStatsOnce()
	if exitStatsSent then return end
	exitStatsSent = true
	flushRunningTime(true)
	postStatsWebhook("Session Ended (Player Leaving)", true)
end

local playerRemovingConn = Players.PlayerRemoving:Connect(function(plr)
	if plr == player then
		bridgeStop = true
		sendExitStatsOnce()
	end
end)

task.spawn(function()
	local sent = 0
	while not bridgeStop and player.Parent and player:GetAttribute(attrSession) == bridgeSession do
		local isSellingBridge = player:GetAttribute(attrSelling) == true
		local isActiveBridge = player:GetAttribute(attrActive) == true
		if player:GetAttribute(attrEnabled) == true and isActiveBridge and not isSellingBridge then
			local pulse = tonumber(player:GetAttribute(attrPulse)) or 0
			if pulse ~= lastPulseSeen then
				lastPulseSeen = pulse
				local hold = tonumber(player:GetAttribute(attrHold)) or 0.035
				local cx = tonumber(player:GetAttribute(attrClickX)) or -1
				local cy = tonumber(player:GetAttribute(attrClickY)) or -1
				if hostVimInput(hold, cx, cy) then sent += 1 end
			end
		else
			lastPulseSeen = tonumber(player:GetAttribute(attrPulse)) or lastPulseSeen
		end
		task.wait(0.015)
	end
	sendExitStatsOnce()
	pcall(function() playerRemovingConn:Disconnect() end)
	pcall(function() queueSignalConn:Disconnect() end)
	pcall(function() webhookUrlConn:Disconnect() end)
	pcall(function() sellEventConn:Disconnect() end)
	pcall(function() statsSyncConn:Disconnect() end)
	if scanSignalConn then pcall(function() scanSignalConn:Disconnect() end) end
	if rayfieldWindow and type(Rayfield) == "table" and type(Rayfield.Destroy) == "function" then
		pcall(function() Rayfield:Destroy() end)
	end
	print("[host vim] exited | sent:", sent)
end)

-- Branch C (Independent): AutoFish Actor Worker (ไม่ยิง stats webhook ตอนขายปลา)
task.spawn(function()
	local aStart = os.clock()
	local actor, err = findActor("ClientHandlers")
	local lastLog = 0
	while not actor and player.Parent and player:GetAttribute(attrSession) == bridgeSession do
		if os.clock() - lastLog >= 5 then
			lastLog = os.clock()
			print("[ready gate] waiting actor: ClientHandlers", err or "", "| +" .. fmtElapsed())
		end
		task.wait(0.4)
		actor, err = findActor("ClientHandlers")
	end
	if not actor then return end
	logLoadElapsed("actor:ClientHandlers", aStart)

	runActorSafe(actor, [==[
		if not game:IsLoaded() then pcall(function() game.Loaded:Wait() end) end

		local Players = game:GetService("Players")
		local ReplicatedStorage = game:GetService("ReplicatedStorage")
		local ReplicatedFirst = game:GetService("ReplicatedFirst")
		local GuiService = game:GetService("GuiService")
		local HttpService = game:GetService("HttpService")

		local player = Players.LocalPlayer
		if not player then return end

		local attrSession = "__FishBridgeSession"
		local attrEnabled = "__FishBridgeEnabled"
		local attrPulse = "__FishBridgePulse"
		local attrHold = "__FishBridgeHold"
		local attrActive = "__FishBridgeActive"
		local attrClickX = "__FishBridgeClickX"
		local attrClickY = "__FishBridgeClickY"
		local attrSelling = "__FishBridgeSelling"
		local attrItemBusy = "__FishItemBusy"
		local attrAutoExec = "__FishAutoExecEnabled"
		local attrAutoSell = "__FishAutoSellEnabled"
		local attrBagMaxLimit = "__FishBagMaxLimit"
		local attrQueueSync = "__FishQueueSync"
		local attrScanReq = "__FishScanNearestReq"
		local attrScanSeq = "__FishScanResultSeq"
		local attrScanOk = "__FishScanResultOk"
		local attrScanSpotId = "__FishScanResultSpotId"
		local attrScanX = "__FishScanResultX"
		local attrScanY = "__FishScanResultY"
		local attrScanZ = "__FishScanResultZ"
		local attrScanMsg = "__FishScanResultMsg"
		local attrSavedSpots = "__FishSavedSpotsJson"
		local attrSelectedSpot = "__FishSelectedSpot"
		local attrForceSellReq = "__FishForceSellReq"
		local attrBagStatus = "__FishBagStatusText"
		local attrCatchStats = "__FishCatchStatsText"
		local attrLastActivity = "__FishLastActivityText"
		local attrTotalCaught = "__FishTotalCaught"
		local attrTotalFail = "__FishTotalFail"
		local attrStatsSyncSeq = "__FishStatsSyncSeq"
		local attrSellEventSeq = "__FishSellEventSeq"
		local attrSellEventJson = "__FishSellEventJson"
		local sessionKey = "__OvernightAutoFish"
		local AUTO_SPOT_LABEL = "Auto (Saved First)"

		local bridgeSession = player:GetAttribute(attrSession)
		if type(bridgeSession) ~= "string" or bridgeSession == "" then
			bridgeSession = HttpService:GenerateGUID(false)
			player:SetAttribute(attrSession, bridgeSession)
		end

		local session = HttpService:GenerateGUID(false)
		player:SetAttribute(sessionKey, session)
		task.wait(0.1)

		local startOffset = tonumber(player:GetAttribute("__FishScriptStartEpoch")) or 0
		local actorBootClock = os.clock()
		local function elapsedFromRun(): string return string.format("%.2fs", math.max(0, startOffset + (os.clock() - actorBootClock))) end
		local function logStage(label: string, stageClock: number?)
			local dur = stageClock and string.format("%.2fs", math.max(0, os.clock() - stageClock)) or "n/a"
			print(string.format("[load timing] %s ready at +%s (wait %s)", label, elapsedFromRun(), dur))
		end

		local okVim, vim = pcall(function() return game:GetService("VirtualInputManager") end)
		local hasActorVim = okVim and vim ~= nil
		print("[actor vim]", hasActorVim)

		local config = {
			arriveDistance = 5, spotLeashDistance = 10, spotResetDistance = 1500, spotScanRadius = 20,
			savedSpotMatchRadius = 35, repathInterval = 0.18, stuckTime = 1.0, resultDismissDelay = 2.0, betweenCasts = 0.4,
			spotBlacklistTtl = 30, maxConsecutiveFailures = 5, leftBias = 0.22, leftStopLead = 0.025,
			minTapDelay = 0.11, maxTapDelay = 0.155, stopHoldMin = 0.12, stopHoldMax = 0.20,
			holdSec = 0.035, reelClickEdgeMargin = 4, debugSnapshots = true,
			autoExecuteEnabled = player:GetAttribute(attrAutoExec) ~= false,
			autoSellEnabled = player:GetAttribute(attrAutoSell) == true,
			bagMaxLimit = math.max(0, math.floor(tonumber(player:GetAttribute(attrBagMaxLimit)) or 0)),
			failSafeFullSell = true, sellCooldown = 5, sellRetryCooldown = 3, sellArriveDistance = 6,
			cutsceneMaxWait = 25, sellStepTimeout = 8, maxSellAttempts = 3,
			sellAllButtonNames = { "Sell All", "SellAllButton", "SellAll" },
			confirmButtonNames = { "Sell", "Confirm", "Yes", "Accept", "Ok" },
			closeButtonNames = { "Close", "Exit", "X" }, sellStepDelay = 0.30, maxSellRounds = 100,
		}

		local function roundCoordActor(n: any): number?
			local num = tonumber(n)
			if not num or num ~= num or num == math.huge or num == -math.huge then return nil end
			return math.floor(num * 100 + 0.5) / 100
		end
		local function parsePosKeyActor(raw: any): (number?, number?, number?)
			if type(raw) ~= "string" or raw:match("^%s*table:%s*0x[%x]+") then return nil, nil, nil end
			local sx, sy, sz = raw:match("^%s*([%-+%d%.]+)%s*,%s*([%-+%d%.]+)%s*,%s*([%-+%d%.]+)%s*$")
			if not sx or not sy or not sz then return nil, nil, nil end
			local x, y, z = roundCoordActor(sx), roundCoordActor(sy), roundCoordActor(sz)
			if not x or not y or not z then return nil, nil, nil end
			return x, y, z
		end
		local function decodeSavedSpots(raw: any)
			if type(raw) ~= "string" or raw == "" then return {} end
			local ok, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
			if not ok or type(decoded) ~= "table" then return {} end
			local out = {}
			for _, item in ipairs(decoded) do
				local x, y, z = nil, nil, nil
				if type(item) == "string" then x, y, z = parsePosKeyActor(item)
				elseif type(item) == "table" then
					x, y, z = roundCoordActor(item.x), roundCoordActor(item.y), roundCoordActor(item.z)
					if not x or not y or not z then x, y, z = parsePosKeyActor(item.key) end
				end
				if x and y and z then
					local pos = Vector3.new(x, y, z)
					local dup = false
					for _, e in ipairs(out) do if (Vector3.new(e.x, e.y, e.z) - pos).Magnitude <= 4 then dup = true; break end end
					if not dup then table.insert(out, { key = string.format("%.2f,%.2f,%.2f", x, y, z), x = x, y = y, z = z }) end
				end
			end
			return out
		end

		local function syncConfigFromBridge()
			config.autoExecuteEnabled = player:GetAttribute(attrAutoExec) ~= false
			config.autoSellEnabled = player:GetAttribute(attrAutoSell) == true
			config.bagMaxLimit = math.max(0, math.floor(tonumber(player:GetAttribute(attrBagMaxLimit)) or 0))
		end

		local queueSeq = 0
		local function syncQueueOnTeleport()
			player:SetAttribute(attrAutoExec, config.autoExecuteEnabled == true)
			queueSeq += 1
			player:SetAttribute(attrQueueSync, queueSeq)
		end
		syncQueueOnTeleport()

		local sellEventSeq = tonumber(player:GetAttribute(attrSellEventSeq)) or 0
		local function emitSellEvent(stage: string, reason: string, beforeCount: number, afterCount: number, capacity: number)
			sellEventSeq += 1
			player:SetAttribute(attrSellEventJson, HttpService:JSONEncode({
				stage = stage, reason = reason, beforeCount = beforeCount, afterCount = afterCount, capacity = capacity,
			}))
			player:SetAttribute(attrSellEventSeq, sellEventSeq)
		end

		local statsSyncSeq = tonumber(player:GetAttribute(attrStatsSyncSeq)) or 0
		local function pushStatsToHost(totalCaught: number, totalFail: number)
			player:SetAttribute(attrTotalCaught, totalCaught)
			player:SetAttribute(attrTotalFail, totalFail)
			statsSyncSeq += 1
			player:SetAttribute(attrStatsSyncSeq, statsSyncSeq)
		end

		local isSelling, lastSellAttempt, sellFailedStreak = false, 0, 0
		local connections, cleanups = {}, {}
		local function isEnabled() return player:GetAttribute(attrEnabled) ~= false end
		local function running() return isEnabled() and player:GetAttribute(sessionKey) == session and player:GetAttribute(attrSession) == bridgeSession end
		local function isItemBusy() return player:GetAttribute(attrItemBusy) == true end

		local function setMiniActive(state: boolean)
			local active = (state == true) and (not isSelling) and isEnabled()
			player:SetAttribute(attrActive, active)
			if active then
				player:SetAttribute(attrLastActivity, "In Minigame")
			elseif tostring(player:GetAttribute(attrLastActivity) or "") == "In Minigame" then
				player:SetAttribute(attrLastActivity, isSelling and "Selling" or (isEnabled() and "Reeling" or "Paused"))
			end
		end

		local function setSellingState(state: boolean)
			isSelling = state == true
			player:SetAttribute(attrSelling, isSelling)
			if isSelling then setMiniActive(false); player:SetAttribute(attrLastActivity, "Selling") end
		end
		local function track(conn) table.insert(connections, conn); return conn end
		local function onCleanup(fn) table.insert(cleanups, fn) end
		local function cleanupAll()
			setSellingState(false); player:SetAttribute(attrEnabled, false); setMiniActive(false)
			for _, conn in ipairs(connections) do pcall(function() conn:Disconnect() end) end
			table.clear(connections)
			for _, fn in ipairs(cleanups) do pcall(fn) end
			table.clear(cleanups)
		end

		track(player:GetAttributeChangedSignal(attrAutoSell):Connect(syncConfigFromBridge))
		track(player:GetAttributeChangedSignal(attrBagMaxLimit):Connect(syncConfigFromBridge))
		track(player:GetAttributeChangedSignal(attrAutoExec):Connect(function() syncConfigFromBridge(); syncQueueOnTeleport() end))

		local forceSellPending = false
		local lastForceSellSeen = tonumber(player:GetAttribute(attrForceSellReq)) or 0
		track(player:GetAttributeChangedSignal(attrForceSellReq):Connect(function()
			local req = tonumber(player:GetAttribute(attrForceSellReq)) or 0
			if req ~= lastForceSellSeen then lastForceSellSeen = req; forceSellPending = true end
		end))

		local function isAuraCutsceneHidden(): boolean
			local pGui = player:FindFirstChildOfClass("PlayerGui")
			if not pGui then return false end
			local mainInterface = pGui:FindFirstChild("MainInterface")
			if not mainInterface then return false end
			if mainInterface:IsA("ScreenGui") and mainInterface.Enabled == false then return true end
			for _, name in ipairs({ "All", "Main", "HUD", "Frames", "MainFrame" }) do
				local f = mainInterface:FindFirstChild(name)
				if f and f:IsA("GuiObject") and f.Visible == false then return true end
			end
			return false
		end

		local function waitForCutsceneAndUiReady(maxWaitSec: number?): boolean
			local cap = tonumber(maxWaitSec) or config.cutsceneMaxWait
			local start, wasHidden = os.clock(), false
			while running() and isAuraCutsceneHidden() do
				if not wasHidden then wasHidden = true; player:SetAttribute(attrLastActivity, "Waiting Cutscene") end
				if (os.clock() - start) >= cap then return false end
				task.wait(0.25)
			end
			if wasHidden then task.wait(0.4) end
			return true
		end

		local function waitChildNoTimeout(parent: Instance?, childName: string)
			if not parent then return nil end
			local t0 = os.clock()
			local inst = parent:FindFirstChild(childName)
			if not inst then
				local lastLog, done = 0, false
				task.spawn(function()
					while not done and running() do
						if os.clock() - lastLog >= 6 then lastLog = os.clock(); print("[ready gate] waiting:", parent:GetFullName() .. "." .. childName, "| +" .. elapsedFromRun()) end
						task.wait(2)
					end
				end)
				inst = parent:WaitForChild(childName)
				done = true
			end
			if inst then logStage(childName, t0) end
			return inst
		end

		local function safeRequire(moduleScript: Instance?)
			if not moduleScript then return nil end
			local ok, res = pcall(require, moduleScript)
			if not ok then warn("[auto fish] require failed:", moduleScript:GetFullName(), res); return nil end
			return res
		end

		local SimplePath
		do
			local p0 = os.clock()
			local okSrc, src = pcall(function() return game:HttpGet("https://raw.githubusercontent.com/ahmicy/simplepath/main/src/SimplePath.lua") end)
			if okSrc and type(src) == "string" then
				local loader = loadstring(src)
				if type(loader) == "function" then
					local okMod, mod = pcall(loader)
					if okMod and type(mod) == "table" and type(mod.new) == "function" then SimplePath = mod end
				end
			end
			if SimplePath then logStage("SimplePath", p0) end
		end
		if not SimplePath then warn("[auto fish] failed to load SimplePath"); return end

		local modulesFolder = waitChildNoTimeout(ReplicatedStorage, "Modules")
		local uiFolder = waitChildNoTimeout(modulesFolder, "UI")
		local packetsFolder = waitChildNoTimeout(ReplicatedStorage, "Packets")
		local Fishing = safeRequire(waitChildNoTimeout(packetsFolder, "Fishing"))
		local GlobalPacket = safeRequire(waitChildNoTimeout(packetsFolder, "Global"))
		local clientHandlers = waitChildNoTimeout(ReplicatedFirst, "ClientHandlers")
		local fishingClient = waitChildNoTimeout(clientHandlers, "FishingClient")
		local FishUI = safeRequire(waitChildNoTimeout(fishingClient, "FishUI"))
		local FishingShopUI = safeRequire(waitChildNoTimeout(uiFolder, "FishingShopUI"))
		local FishingInventoryUI = safeRequire(waitChildNoTimeout(uiFolder, "FishingInventoryUI"))

		local mapFolder = waitChildNoTimeout(workspace, "Map")
		local mapMiscs = waitChildNoTimeout(mapFolder, "Miscs")
		local fishingPoints = waitChildNoTimeout(mapMiscs, "FishingPoints")
		local fishShop = waitChildNoTimeout(mapMiscs, "FishShop")
		local shopNpc = waitChildNoTimeout(fishShop, "NPC")
		local shopPrompt = waitChildNoTimeout(shopNpc, "ProximityPrompt")

		if not (Fishing and FishUI and fishingPoints) then warn("[auto fish] missing required modules/folders"); return end

		local resetCooldownUntil = 0
		if GlobalPacket and GlobalPacket.ResetCharacter and type(GlobalPacket.ResetCharacter.listen) == "function" then
			pcall(function() GlobalPacket.ResetCharacter.listen(function(nextServerTime) local ts = tonumber(nextServerTime); if ts then resetCooldownUntil = ts end end) end)
		end

		local didLogInitialChar = false
		local function getCharacter()
			local cStart = os.clock()
			local character = player.Character
			if not character or not character.Parent then character = player.CharacterAdded:Wait() end
			local humanoid = character:WaitForChild("Humanoid") :: Humanoid
			local root = character:WaitForChild("HumanoidRootPart") :: BasePart
			while running() and (not character.Parent or not root.Parent or humanoid.Health <= 0) do
				task.wait(0.1)
				character = player.Character or player.CharacterAdded:Wait()
				humanoid = character:WaitForChild("Humanoid") :: Humanoid
				root = character:WaitForChild("HumanoidRootPart") :: BasePart
			end
			character.PrimaryPart = root
			if not didLogInitialChar then didLogInitialChar = true; logStage("Character+HRP", cStart) end
			return character, humanoid, root
		end

		local function waitForFishingSystemsReadyNoTimeout()
			local sStart, lastLog = os.clock(), 0
			while running() do
				local hasInvStore = FishingInventoryUI and type(FishingInventoryUI.Store) == "table"
				local hasShopStore = (not FishingShopUI) or (type(FishingShopUI.Store) == "table")
				local hasSpot = false
				for _, spot in ipairs(fishingPoints:GetChildren()) do if spot:IsA("Model") then hasSpot = true; break end end
				if hasInvStore and hasShopStore and hasSpot then logStage("FishingSystems(Stores+Spots)", sStart); return true end
				if os.clock() - lastLog >= 5 then lastLog = os.clock(); print("[ready gate] invStore:", hasInvStore, "| shopStore:", hasShopStore, "| spots:", hasSpot, "| +" .. elapsedFromRun()) end
				task.wait(0.35)
			end
			return false
		end

		local function getBagStats()
			local count, capacity = 0, 0
			if FishingInventoryUI and FishingInventoryUI.Store then
				count = tonumber(FishingInventoryUI.Store.Fishes) or 0
				capacity = tonumber(FishingInventoryUI.Store.MaxCapacity) or 0
				if count == 0 then
					local grid = FishingInventoryUI.Store.ItemGrid
					if typeof(grid) == "Instance" then count = #grid:GetChildren() end
				end
			end
			player:SetAttribute(attrBagStatus, tostring(count) .. "/" .. tostring(capacity))
			return count, capacity
		end

		local function getEffectiveLimit(gameCapacity: number)
			syncConfigFromBridge()
			local customCap = tonumber(config.bagMaxLimit) or 0
			if customCap > 0 and gameCapacity > 0 then return math.min(customCap, gameCapacity)
			elseif customCap > 0 then return customCap end
			return gameCapacity
		end

		local function findShopPromptAndPos()
			local prompt: ProximityPrompt? = (shopPrompt and shopPrompt:IsA("ProximityPrompt")) and shopPrompt or nil
			local targetPos: Vector3? = nil
			local arriveRadius = config.sellArriveDistance
			if fishShop and not prompt then
				for _, d in ipairs(fishShop:GetDescendants()) do if d:IsA("ProximityPrompt") then prompt = d; break end end
			end
			if prompt and prompt.Parent then
				local parent = prompt.Parent
				if parent:IsA("BasePart") then targetPos = parent.Position
				elseif parent:IsA("Attachment") then targetPos = parent.WorldPosition
				elseif parent:IsA("Model") then
					local ok, piv = pcall(function() return parent:GetPivot() end)
					if ok and piv then targetPos = piv.Position end
				end
				arriveRadius = math.clamp((tonumber(prompt.MaxActivationDistance) or 10) - 2, 3, 9)
			end
			if not targetPos and shopNpc then
				if shopNpc:IsA("Model") then local ok, piv = pcall(function() return shopNpc:GetPivot() end); if ok and piv then targetPos = piv.Position end
				elseif shopNpc:IsA("BasePart") then targetPos = shopNpc.Position end
			end
			if not targetPos and fishShop and fishShop:IsA("Model") then
				local ok, piv = pcall(function() return fishShop:GetPivot() end); if ok and piv then targetPos = piv.Position end
			end
			return prompt, targetPos, arriveRadius
		end

		local function createPathController()
			local path, pathCharacter, pathConns = nil, nil, {}
			local function clearPathConns() for _, c in ipairs(pathConns) do pcall(function() c:Disconnect() end) end; table.clear(pathConns) end
			local function destroyPath() clearPathConns(); if path then pcall(function() path:Destroy() end); path = nil end; pathCharacter = nil end
			local function stopPath(currentPath) local target = currentPath or path; if target and target.Status == SimplePath.StatusType.Active then pcall(function() target:Stop() end) end end
			local function getPath()
				local character, humanoid, root = getCharacter()
				if pathCharacter ~= character then
					destroyPath(); pathCharacter = character
					path = SimplePath.new(character, { AgentRadius = 2, AgentHeight = 5, AgentCanJump = true, AgentCanClimb = true, WaypointSpacing = 4 }, { TIME_VARIANCE = 0.07, COMPARISON_CHECKS = 2, JUMP_WHEN_STUCK = true })
					table.insert(pathConns, path.Error:Connect(function(errorType) if errorType == SimplePath.ErrorType.AgentStuck then humanoid.Jump = true; humanoid:ChangeState(Enum.HumanoidStateType.Jumping) end end))
					table.insert(pathConns, path.Blocked:Connect(function() humanoid.Jump = true; humanoid:ChangeState(Enum.HumanoidStateType.Jumping) end))
				end
				return path, character, humanoid, root
			end
			local function walkTo(goal: Vector3, distance: number, invalid: (() -> boolean)?)
				local currentPath, character, humanoid, root = getPath()
				local lastTick, lastPosition, stuckFor = os.clock(), root.Position, 0
				while running() do
					if player.Character ~= character or not root.Parent then stopPath(currentPath); return false, "respawn" end
					if invalid and invalid() then stopPath(currentPath); return false, "invalid" end
					if (root.Position - goal).Magnitude <= distance then stopPath(currentPath); return true, "arrived" end
					local ok = pcall(function() currentPath:Run(goal) end)
					task.wait(ok and config.repathInterval or 0.35)
					local now = os.clock(); local dt = now - lastTick; lastTick = now
					if not ok then humanoid.Jump = true end
					if (root.Position - lastPosition).Magnitude < 0.12 then stuckFor += dt else stuckFor = 0 end
					if stuckFor >= config.stuckTime then humanoid.Jump = true; humanoid:ChangeState(Enum.HumanoidStateType.Jumping); task.wait(0.15); pcall(function() currentPath:Run(goal) end); stuckFor = 0 end
					lastPosition = root.Position
				end
				stopPath(currentPath); return false, "stopped"
			end
			return { walkTo = walkTo, stop = stopPath, destroy = destroyPath }
		end

		local FishAdapter = {}
		function FishAdapter.read(ui)
			if not ui then return {} end
			local ok, snap = pcall(function()
				return {
					visible = ui.visible == true, isFishing = ui.isFishing == true,
					isMinigameMode = ui.isMinigameMode == true, isMinigameStarted = ui.isMinigameStarted == true,
					isResultMode = ui.isResultMode == true, rewardType = ui.rewardType, rewardName = ui.rewardName,
					successPosition = tonumber(ui.successPosition) or 0.5, successWidth = tonumber(ui.successWidth) or 0.1,
					fishProgress = tonumber(ui.fishProgress) or 0,
				}
			end)
			return ok and snap or {}
		end

		local pulseCounter = 0
		local function triggerHostClickAt(x: number, y: number, holdSec: number?)
			player:SetAttribute(attrHold, holdSec or 0.04)
			player:SetAttribute(attrClickX, math.floor(x))
			player:SetAttribute(attrClickY, math.floor(y))
			pulseCounter += 1
			player:SetAttribute(attrPulse, pulseCounter)
		end

		local function getReelEdgeCoords()
			local cam = workspace.CurrentCamera
			local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
			local margin = math.max(2, tonumber(config.reelClickEdgeMargin) or 4)
			return math.max(0, math.floor(vp.X - margin)), math.max(0, math.floor(vp.Y - margin))
		end

		local function normalizeUiText(str: string?): string
			if type(str) ~= "string" then return "" end
			return str:gsub("[%[%]]", ""):gsub("%s+", " "):lower():match("^%s*(.-)%s*$") or ""
		end

		local function getButtonLabelText(btn: Instance): string
			local parts = {}
			if btn:IsA("TextButton") or btn:IsA("TextLabel") then local t = normalizeUiText(btn.Text); if t ~= "" then table.insert(parts, t) end end
			for _, desc in ipairs(btn:GetDescendants()) do
				if desc:IsA("TextLabel") or desc:IsA("TextButton") then local t = normalizeUiText(desc.Text); if t ~= "" then table.insert(parts, t) end end
			end
			return table.concat(parts, " ")
		end

		local function pressConfirmKey()
			if not hasActorVim then return false end
			local hold = 0.05
			local ok1 = pcall(function() vim:SendKeyEvent(true, Enum.KeyCode.Return, false, game) end); task.wait(hold)
			local ok2 = pcall(function() vim:SendKeyEvent(false, Enum.KeyCode.Return, false, game) end)
			if ok1 and ok2 then return true end
			local ok3 = pcall(function() vim:SendKeyEvent(true, Enum.KeyCode.ButtonA, false, game) end); task.wait(hold)
			local ok4 = pcall(function() vim:SendKeyEvent(false, Enum.KeyCode.ButtonA, false, game) end)
			return ok3 and ok4
		end

		local function focusAndPress(btn: GuiObject?): boolean
			if not btn or not btn.Parent then return false end
			local okSelect = pcall(function() GuiService.SelectedObject = btn end)
			task.wait(config.sellStepDelay)
			local navPressed = okSelect and pressConfirmKey() or false
			task.wait(0.3)
			return navPressed
		end

		local function waitUntilTimeout(callback, rate, timeoutSec: number?)
			local deadline = os.clock() + (timeoutSec or config.sellStepTimeout)
			repeat if callback() then return true end; task.wait(rate or 0.05) until (not running()) or (os.clock() >= deadline)
			return callback()
		end

		local function waitUntilNoTimeout(callback, rate)
			repeat if callback() then return true end; task.wait(rate or 0.05) until not running()
			return callback()
		end

		local function dismissResultIfStuck()
			if not FishAdapter.read(FishUI).isResultMode then return true end
			task.wait(config.resultDismissDelay)
			if type(FishUI) == "table" then pcall(function() FishUI.isResultMode = false end) end
			return not FishAdapter.read(FishUI).isResultMode
		end

		local function createReelInput()
			return function(snap)
				if not running() or isSelling or player:GetAttribute(attrActive) ~= true then return end
				if not snap or not snap.isMinigameMode or not snap.isMinigameStarted or snap.isResultMode then return end
				local x, y = getReelEdgeCoords()
				if hasActorVim then
					local okDown = pcall(function() vim:SendMouseButtonEvent(x, y, Enum.UserInputType.MouseButton1.Value, true, game, 1) end); task.wait(config.holdSec)
					local okUp = pcall(function() vim:SendMouseButtonEvent(x, y, Enum.UserInputType.MouseButton1.Value, false, game, 1) end)
					if okDown and okUp then return end
				end
				triggerHostClickAt(x, y, config.holdSec)
			end
		end

		local function createMinigameController()
			local rng = Random.new()
			local function waitForMinigameStart(ui)
				local enteredMode, dropCheckAt = false, os.clock() + 3
				while running() do
					local snap = FishAdapter.read(ui)
					if snap.isResultMode then return "already_result" end
					if snap.isMinigameMode then enteredMode = true; break end
					if not snap.isFishing and os.clock() >= dropCheckAt then return "cast_dropped" end
					task.wait(0.05)
				end
				if not enteredMode then return "no_bite" end
				while running() do
					local snap = FishAdapter.read(ui)
					if snap.isResultMode then return "already_result" end
					if not snap.isMinigameMode then return "mode_exited" end
					if snap.isMinigameStarted then return "started" end
					task.wait(0.03)
				end
				return "mode_exited"
			end
			local function run(ui, onReelInput)
				setMiniActive(false)
				local waitStatus = waitForMinigameStart(ui)
				if waitStatus == "already_result" then return "result" end
				if waitStatus ~= "started" then return waitStatus end
				local taps = 0
				while running() and not isSelling do
					local snap = FishAdapter.read(ui)
					if snap.isResultMode or not snap.isMinigameMode then break end
					if not snap.isMinigameStarted then setMiniActive(false); task.wait(0.03); continue end
					local width = math.max(snap.successWidth, 0.05)
					local leftTarget = math.clamp(snap.successPosition + (width * config.leftBias), 0, 1)
					local stopThreshold = leftTarget + config.leftStopLead
					if snap.fishProgress >= stopThreshold then setMiniActive(false); task.wait(rng:NextNumber(config.stopHoldMin, config.stopHoldMax)); continue end
					setMiniActive(true); pcall(onReelInput, snap); taps += 1
					local gap = leftTarget - snap.fishProgress
					if gap > 0.14 then task.wait(config.minTapDelay) elseif gap < 0.04 then task.wait(config.maxTapDelay) else task.wait(rng:NextNumber(config.minTapDelay, config.maxTapDelay)) end
				end
				setMiniActive(false)
				if config.debugSnapshots then print("[minigame] taps:", taps) end
				return "completed"
			end
			return { read = FishAdapter.read, run = run }
		end

		local pathCtrl = createPathController()
		local miniCtrl = createMinigameController()
		local reelInput = createReelInput()
		onCleanup(pathCtrl.destroy)

		local cachedDialogChoices: Instance? = nil
		local function getDialogChoicesFolder(): Instance?
			if cachedDialogChoices and cachedDialogChoices.Parent then return cachedDialogChoices end
			local pGui = player:FindFirstChildOfClass("PlayerGui")
			local dialog = pGui and pGui:FindFirstChild("MainInterface") and pGui.MainInterface:FindFirstChild("Dialog")
			local choices = dialog and dialog:FindFirstChild("Choices")
			if choices then cachedDialogChoices = choices end
			return choices
		end
		local function findSellFishChoice(): GuiButton?
			local choices = getDialogChoicesFolder()
			if not choices then return nil end
			for _, child in ipairs(choices:GetChildren()) do
				if child:IsA("GuiButton") and child.Visible then
					local label = normalizeUiText(getButtonLabelText(child))
					if label:find("sell fish", 1, true) or label:find("sell", 1, true) then return child end
				end
			end
			return nil
		end
		local function getQuadObject(ref)
			if typeof(ref) == "Instance" and ref:IsA("GuiObject") then return ref end
			if type(ref) == "table" and typeof(ref.__object) == "Instance" and ref.__object:IsA("GuiObject") then return ref.__object end
			return nil
		end
		local function findButtonInRoot(root: Instance?, names: { string }): GuiObject?
			if not root then return nil end
			for _, target in ipairs(names) do
				local low = normalizeUiText(target)
				for _, desc in ipairs(root:GetDescendants()) do
					if desc:IsA("GuiButton") and desc.Visible then
						local nameNorm, labelNorm = normalizeUiText(desc.Name), getButtonLabelText(desc)
						if (labelNorm ~= "" and labelNorm:find(low, 1, true)) or nameNorm:find(low, 1, true) then return desc end
					end
				end
			end
			return nil
		end
		local function findButtonByNameOrText(names: { string }): GuiObject?
			return findButtonInRoot(getQuadObject(FishingShopUI and FishingShopUI.Window), names) or findButtonInRoot(player:FindFirstChildOfClass("PlayerGui"), names)
		end
		local function findFirstSelectableInSellGrid(): GuiObject?
			local grid = FishingShopUI and FishingShopUI.Store and getQuadObject(FishingShopUI.Store.SellGrid)
			if not grid then return nil end
			for _, desc in ipairs(grid:GetDescendants()) do if desc:IsA("GuiButton") and desc.Visible then return desc end end
			return nil
		end
		local function isCancelLikeButton(labelText: string, nameText: string): boolean
			for _, bad in ipairs({ "cancel", "close", "exit", "no", "decline", "dismiss", "back" }) do
				if labelText:find(bad, 1, true) or nameText:find(bad, 1, true) then return true end
			end
			return labelText == "x" or nameText == "x"
		end
		local function findConfirmYesButton(): GuiObject?
			local frame = FishingShopUI and FishingShopUI.Store and getQuadObject(FishingShopUI.Store.sellConfirmFrame)
			if frame then
				for _, desc in ipairs(frame:GetDescendants()) do
					if desc:IsA("GuiButton") and desc.Visible then
						local label, name = getButtonLabelText(desc), normalizeUiText(desc.Name)
						if not isCancelLikeButton(label, name) and (label == "sell" or label:find("sell", 1, true) or label:find("confirm", 1, true) or label:find("yes", 1, true)) then return desc end
					end
				end
				local fallback = nil
				for _, desc in ipairs(frame:GetDescendants()) do
					if desc:IsA("GuiButton") and desc.Visible and not isCancelLikeButton(getButtonLabelText(desc), normalizeUiText(desc.Name)) then fallback = desc end
				end
				if fallback then return fallback end
			end
			return findButtonByNameOrText(config.confirmButtonNames)
		end
		local function isShopOpen(): boolean
			if not FishingShopUI or not FishingShopUI.Window then return false end
			local ok, vis = pcall(function() return FishingShopUI.Window.Visible == true end)
			return ok and vis
		end
		local function openShopViaChoices(prompt: ProximityPrompt?): boolean
			if not FishingShopUI or not FishingShopUI.Window then return false end
			waitForCutsceneAndUiReady(config.cutsceneMaxWait)
			if isShopOpen() then pcall(function() if FishingShopUI.Store then FishingShopUI.Store.IsBuyPage = false end end); return true end
			for attempt = 1, 3 do
				if not running() then return false end
				player:SetAttribute(attrLastActivity, "Selling:OpenShop#" .. tostring(attempt))
				waitForCutsceneAndUiReady(config.cutsceneMaxWait)
				if prompt and prompt:IsA("ProximityPrompt") then
					pcall(function()
						if type(fireproximityprompt) == "function" then fireproximityprompt(prompt)
						else prompt:InputHoldBegin(); task.wait(math.max(prompt.HoldDuration, 0.08)); prompt:InputHoldEnd() end
					end)
				end
				waitUntilTimeout(function() return findSellFishChoice() ~= nil or isShopOpen() end, 0.08, 4)
				if isShopOpen() then pcall(function() if FishingShopUI.Store then FishingShopUI.Store.IsBuyPage = false end end); return true end
				local choiceBtn = findSellFishChoice()
				if typeof(choiceBtn) == "Instance" and choiceBtn:IsA("GuiObject") then focusAndPress(choiceBtn) end
				if waitUntilTimeout(isShopOpen, 0.1, 4) then pcall(function() if FishingShopUI.Store then FishingShopUI.Store.IsBuyPage = false end end); return true end
			end
			return false
		end
		local function closeShopSafely()
			local closeBtn = findButtonByNameOrText(config.closeButtonNames)
			if closeBtn then focusAndPress(closeBtn) end
			pcall(function() GuiService.SelectedObject = nil end)
			pcall(function() if FishingShopUI and FishingShopUI.Window then FishingShopUI.Window.Visible = false end end)
		end

		local function shouldAutoSell(ignoreCooldown: boolean?)
			if forceSellPending then forceSellPending = false; return true, "force_sell" end
			syncConfigFromBridge()
			local count, gameCap = getBagStats()
			local cooldown = (sellFailedStreak > 0) and config.sellRetryCooldown or config.sellCooldown
			if not ignoreCooldown and (os.clock() - lastSellAttempt < cooldown) then return false, nil end
			if config.failSafeFullSell and gameCap > 0 and count >= gameCap then return true, "fail_safe_full" end
			if not config.autoSellEnabled then return false, nil end
			local limit = getEffectiveLimit(gameCap)
			if limit > 0 and count >= limit then return true, "cap_limit" end
			return false, nil
		end

		local function runSellAttempt(reason: string?, attemptIdx: number): (boolean, boolean)
			local step, soldAny = "init", false
			local okExec, errExec = pcall(function()
				step = "cutscene_check"; waitForCutsceneAndUiReady(config.cutsceneMaxWait)
				step = "walk"; player:SetAttribute(attrLastActivity, "Selling:Walk#" .. tostring(attemptIdx))
				local _, _, root = getCharacter()
				local prompt, shopPos, arriveRadius = findShopPromptAndPos()
				if shopPos and (root.Position - shopPos).Magnitude > arriveRadius then
					local okWalk = pathCtrl.walkTo(shopPos, math.max(2.5, arriveRadius - 1), function() return not running() end)
					_, _, root = getCharacter()
					if not okWalk and (root.Position - shopPos).Magnitude > (arriveRadius + 8) then error("walk_failed") end
				end
				step = "open_shop"; if not openShopViaChoices(prompt) then error("open_shop_failed") end
				local store, noProgressStreak, maxSellRetries = FishingShopUI.Store, 0, 5
				waitUntilTimeout(function() return findFirstSelectableInSellGrid() ~= nil or not isShopOpen() end, 0.1, 4)
				for round = 1, config.maxSellRounds do
					if not running() then break end
					if isAuraCutsceneHidden() then step = "cutscene_mid_sell"; waitForCutsceneAndUiReady(config.cutsceneMaxWait) end
					if not isShopOpen() then
						step = "reopen_shop"
						if not openShopViaChoices(prompt) then noProgressStreak += 1; if noProgressStreak >= maxSellRetries then break end; continue end
					end
					local beforeCount = getBagStats()
					local gridItem = findFirstSelectableInSellGrid()
					if beforeCount <= 0 and not gridItem then break end
					step = "select_item"; player:SetAttribute(attrLastActivity, string.format("Selling:Round%d", round))
					if gridItem then focusAndPress(gridItem); task.wait(0.35) end
					step = "sell_all"
					local sellAllGui = getQuadObject(store and store.SellAllButton) or findButtonByNameOrText(config.sellAllButtonNames)
					if not sellAllGui then noProgressStreak += 1; if noProgressStreak >= (maxSellRetries * 2) then break end; continue end
					focusAndPress(sellAllGui)
					step = "confirm"
					local confirmShown = waitUntilTimeout(function() local ok, tr = pcall(function() return tonumber(store and store.sellConfirmTransparency) or 1 end); return ok and tr < 1 end, 0.08, 2.5)
					if confirmShown then local yesBtn = findConfirmYesButton(); if yesBtn then focusAndPress(yesBtn) end end
					step = "verify_bag"
					local decreased = waitUntilTimeout(function() return getBagStats() < beforeCount end, 0.15, 2.5)
					if decreased then soldAny = true; noProgressStreak = 0 else noProgressStreak += 1; if noProgressStreak >= (maxSellRetries * 3) then break end end
				end
				step = "close"; closeShopSafely()
			end)
			if not okExec then warn("[auto sell] attempt", attemptIdx, "failed at step:", step, "| err:", errExec); closeShopSafely(); return false, soldAny end
			local remainCount, remainCap = getBagStats()
			local limit = getEffectiveLimit(remainCap)
			if ((remainCap > 0 and remainCount >= remainCap) or (limit > 0 and remainCount >= limit)) and not soldAny then return false, false end
			return true, soldAny
		end

		local function runSellAllCycle(reason: string?)
			if not running() then return false end
			dismissResultIfStuck()
			local snap = FishAdapter.read(FishUI)
			if snap.isFishing or snap.isMinigameMode or snap.isResultMode then return false end

			local startCount, startCap = getBagStats()
			setSellingState(true)
			lastSellAttempt = os.clock()
			pathCtrl.stop()
			emitSellEvent("started", reason or "auto", startCount, startCount, startCap)

			local finalSold, finalOk = false, false
			for attempt = 1, config.maxSellAttempts do
				if not running() then break end
				local okAttempt, soldAttempt = runSellAttempt(reason, attempt)
				if soldAttempt then finalSold = true end
				if okAttempt then finalOk = true; break end
				if attempt < config.maxSellAttempts then task.wait(1.0) end
			end

			closeShopSafely()
			setSellingState(false)
			local endCount, endCap = getBagStats()

			if finalOk or finalSold then
				sellFailedStreak = 0
				emitSellEvent("completed", reason or "auto", startCount, endCount, endCap)
			else
				sellFailedStreak += 1
				emitSellEvent("failed", reason or "auto", startCount, endCount, endCap)
			end
			return finalSold or finalOk
		end

		local spotBlacklist = {}
		local function getSpotBlackKey(spot: Instance?): string?
			if not spot or not spot:IsA("Model") then return nil end
			local ok, piv = pcall(function() return spot:GetPivot() end)
			if not ok or not piv then return nil end
			return string.format("%.1f,%.1f,%.1f", piv.Position.X, piv.Position.Y, piv.Position.Z)
		end
		local function isSpotBlacklisted(spot: Instance?)
			local key = getSpotBlackKey(spot); if not key then return false end
			local exp = spotBlacklist[key]; if not exp then return false end
			if os.clock() >= exp then spotBlacklist[key] = nil; return false end
			return true
		end
		local function blacklistSpot(spot: Instance?, ttl) local key = getSpotBlackKey(spot); if key then spotBlacklist[key] = os.clock() + (ttl or config.spotBlacklistTtl) end end
		local function isSpotUsable(spot, ignoreBlacklist: boolean?)
			if not spot or not spot.Parent or spot:GetAttribute("occupied") == true then return false end
			return ignoreBlacklist or (not isSpotBlacklisted(spot))
		end
		local function findNearestSpotToPosition(pos: Vector3, maxRadius: number): (Model?, number)
			local closest, closestDist = nil, math.huge
			for _, spot in ipairs(fishingPoints:GetChildren()) do
				if spot:IsA("Model") then
					local ok, pivot = pcall(function() return spot:GetPivot() end)
					if ok and pivot then
						local dist = (pos - pivot.Position).Magnitude
						if dist <= maxRadius and dist < closestDist then closest, closestDist = spot, dist end
					end
				end
			end
			return closest, closestDist
		end
		local function getPreferredSpot(rootPos: Vector3): Model?
			local savedEntries = decodeSavedSpots(player:GetAttribute(attrSavedSpots))
			local selectedKey = tostring(player:GetAttribute(attrSelectedSpot) or AUTO_SPOT_LABEL)
			if selectedKey ~= "" and selectedKey ~= AUTO_SPOT_LABEL then
				local sx, sy, sz = parsePosKeyActor(selectedKey)
				if sx and sy and sz then
					local chosenSpot = findNearestSpotToPosition(Vector3.new(sx, sy, sz), config.savedSpotMatchRadius)
					if chosenSpot and isSpotUsable(chosenSpot, true) then return chosenSpot end
				end
			end
			for _, entry in ipairs(savedEntries) do
				local savedSpot = findNearestSpotToPosition(Vector3.new(entry.x, entry.y, entry.z), config.savedSpotMatchRadius)
				if savedSpot and isSpotUsable(savedSpot, false) then return savedSpot end
			end
			local closest, closestDist = nil, math.huge
			for _, spot in ipairs(fishingPoints:GetChildren()) do
				if spot:IsA("Model") and isSpotUsable(spot, false) then
					local ok, pivot = pcall(function() return spot:GetPivot() end)
					if ok and pivot then
						local dist = (rootPos - pivot.Position).Magnitude
						if dist < closestDist then closest, closestDist = spot, dist end
					end
				end
			end
			return closest
		end

		local scanResultSeq = tonumber(player:GetAttribute(attrScanSeq)) or 0
		local lastScanReqSeen = tonumber(player:GetAttribute(attrScanReq)) or 0
		local scanConn = track(player:GetAttributeChangedSignal(attrScanReq):Connect(function()
			if player:GetAttribute(attrSession) ~= bridgeSession then return end
			local req = tonumber(player:GetAttribute(attrScanReq)) or 0
			if req == lastScanReqSeen then return end
			lastScanReqSeen = req
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
			scanResultSeq += 1
			if not root or not root.Parent then
				player:SetAttribute(attrScanOk, false); player:SetAttribute(attrScanMsg, "Character not found."); player:SetAttribute(attrScanSeq, scanResultSeq); return
			end
			local spot, dist = findNearestSpotToPosition(root.Position, config.spotScanRadius)
			if not spot then
				player:SetAttribute(attrScanOk, false); player:SetAttribute(attrScanMsg, "No fishing spot found within 20 studs."); player:SetAttribute(attrScanSeq, scanResultSeq); return
			end
			local pivotPos = spot:GetPivot().Position
			player:SetAttribute(attrScanOk, true)
			player:SetAttribute(attrScanSpotId, tostring(spot:GetAttribute("spotId") or ""))
			player:SetAttribute(attrScanX, roundCoordActor(pivotPos.X) or 0)
			player:SetAttribute(attrScanY, roundCoordActor(pivotPos.Y) or 0)
			player:SetAttribute(attrScanZ, roundCoordActor(pivotPos.Z) or 0)
			player:SetAttribute(attrScanMsg, string.format("Found %.1f,%.1f,%.1f (%.1f studs)", pivotPos.X, pivotPos.Y, pivotPos.Z, dist))
			player:SetAttribute(attrScanSeq, scanResultSeq)
		end))
		onCleanup(function() pcall(function() scanConn:Disconnect() end) end)

		getCharacter()
		waitForFishingSystemsReadyNoTimeout()

		local currentSpot: Model? = nil
		local spotDirty = false
		track(player:GetAttributeChangedSignal(attrSelectedSpot):Connect(function() spotDirty = true; pathCtrl.stop() end))
		track(player:GetAttributeChangedSignal(attrSavedSpots):Connect(function() spotDirty = true; pathCtrl.stop() end))
		track(player:GetAttributeChangedSignal(attrEnabled):Connect(function() if isEnabled() then spotDirty = true else pathCtrl.stop(); setMiniActive(false); player:SetAttribute(attrLastActivity, "Paused") end end))

		local catches, failures, consecutiveFailures = 0, 0, 0
		local totalCaught = math.max(0, math.floor(tonumber(player:GetAttribute(attrTotalCaught)) or 0))
		local totalFail = math.max(0, math.floor(tonumber(player:GetAttribute(attrTotalFail)) or 0))
		player:SetAttribute(attrCatchStats, "Caught: 0 | Fail: 0")
		logStage("ReadyToStart")

		do
			local needStartupSell, startupReason = shouldAutoSell(true)
			if needStartupSell and running() then
				pcall(runSellAllCycle, startupReason)
				setSellingState(false)
			end
		end

		while player:GetAttribute(sessionKey) == session and player:GetAttribute(attrSession) == bridgeSession do
			if not isEnabled() then setMiniActive(false); player:SetAttribute(attrLastActivity, "Paused"); task.wait(0.25); continue end
			if isItemBusy() then player:SetAttribute(attrLastActivity, "Waiting Item"); task.wait(0.25); continue end

			local needSell, sellReason = shouldAutoSell(false)
			if needSell then
				pcall(runSellAllCycle, sellReason)
				setSellingState(false)
				dismissResultIfStuck(); task.wait(0.25); continue
			end
			local _, _, root = getCharacter()
			if spotDirty or not isSpotUsable(currentSpot, false) then spotDirty = false; currentSpot = getPreferredSpot(root.Position) end
			if not currentSpot then player:SetAttribute(attrLastActivity, "Waiting Spot"); table.clear(spotBlacklist); task.wait(1.2); continue end
			local spot = currentSpot :: Model
			local spotId = spot:GetAttribute("spotId")
			local goal = spot:GetPivot().Position
			if (root.Position - goal).Magnitude > config.spotLeashDistance then
				player:SetAttribute(attrLastActivity, "Walking to Spot")
				local ok, reason = pathCtrl.walkTo(goal, config.arriveDistance, function() return spotDirty or not isSpotUsable(spot, true) or forceSellPending end)
				if not running() then continue end
				if not ok then if reason == "invalid" then blacklistSpot(spot, 8); currentSpot = nil end; task.wait(0.35); continue end
			end
			waitUntilNoTimeout(function() return FishAdapter.read(FishUI).visible end, 0.1)
			local preSnap = FishAdapter.read(FishUI)
			if preSnap.isResultMode then dismissResultIfStuck(); task.wait(config.betweenCasts); continue end
			if preSnap.isFishing or preSnap.isMinigameMode then task.wait(0.35); continue end
			if isItemBusy() then player:SetAttribute(attrLastActivity, "Waiting Item"); task.wait(0.25); continue end

			player:SetAttribute(attrLastActivity, "Casting")
			if not pcall(function() Fishing.start.send(spotId) end) then blacklistSpot(spot, 10); currentSpot = nil; consecutiveFailures += 1; continue end
			player:SetAttribute(attrLastActivity, "Reeling")
			local status = miniCtrl.run(FishUI, reelInput)
			setMiniActive(false)
			if not running() then continue end
			if status == "no_bite" or status == "cast_dropped" then blacklistSpot(spot, 10); currentSpot = nil; consecutiveFailures += 1; task.wait(0.35); continue end
			waitUntilNoTimeout(function() local s = FishAdapter.read(FishUI); return s.isResultMode or not s.isMinigameMode end, 0.05)
			local result = FishAdapter.read(FishUI)
			if result.isResultMode then
				if result.rewardType == "Fish" then
					catches += 1; totalCaught += 1; consecutiveFailures = 0
				else
					failures += 1; totalFail += 1; consecutiveFailures += 1
				end
				player:SetAttribute(attrCatchStats, string.format("Caught: %d | Fail: %d", catches, failures))
				pushStatsToHost(totalCaught, totalFail)
				getBagStats(); dismissResultIfStuck()
			else
				failures += 1; totalFail += 1; consecutiveFailures += 1
				pushStatsToHost(totalCaught, totalFail)
			end
			if consecutiveFailures >= config.maxConsecutiveFailures then table.clear(spotBlacklist); currentSpot = nil; consecutiveFailures = 0; task.wait(6) end
			task.wait(config.betweenCasts)
		end

		cleanupAll()
		print("[auto fish] stopped | caught", catches, "| failures", failures)
	]==])
end)
