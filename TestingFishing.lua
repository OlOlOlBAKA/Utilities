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

local attrTotalCaught = "__FishTotalCaught"
local attrTotalFail = "__FishTotalFail"
local attrBiomeCountsJson = "__FishBiomeCountsJson"
local attrStatsSyncSeq = "__FishStatsSyncSeq"
local attrSellEventSeq = "__FishSellEventSeq"
local attrSellEventJson = "__FishSellEventJson"
local attrMerchantEventSeq = "__FishMerchantEventSeq"
local attrMerchantEventTag = "__FishMerchantEventTag"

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
	"NORMAL", "WINDY", "SNOWY", "RAINY", "SAND STORM", "HELL", "STARFALL", "HEAVEN",
	"LOST FOREST", "CORRUPTION", "NULL", "GLITCHED", "DREAMSPACE", "CYBERSPACE",
	"SINGULARITY", "THE RADIANT FOREST", "AURORA", "BLOOD RAIN", "GRAVEYARD",
	"PUMPKIN MOON", "INCINERATOR", "BLAZING SUN",
}

local DEFAULT_PROTECTED_BIOMES = {
	"GLITCHED", "DREAMSPACE", "CYBERSPACE", "SINGULARITY",
	"THE RADIANT FOREST", "AURORA", "BLOOD RAIN",
}

local EVENT_BIOMES = {
	["AURORA"] = true, ["BLOOD RAIN"] = true, ["GRAVEYARD"] = true,
	["PUMPKIN MOON"] = true, ["INCINERATOR"] = true, ["BLAZING SUN"] = true,
}

local PERMANENT_BIOME_LIST, EVENT_BIOME_LIST = {}, {}
for _, b in ipairs(BIOME_LIST) do
	if EVENT_BIOMES[b] then table.insert(EVENT_BIOME_LIST, b) else table.insert(PERMANENT_BIOME_LIST, b) end
end

local KNOWN_BIOMES = {}
for _, name in ipairs(BIOME_LIST) do KNOWN_BIOMES[name] = true end

local BIOME_COLORS = {
	["NORMAL"] = 0xFFFFFF, ["WINDY"] = 0x9AE5FF, ["SNOWY"] = 0xDCEFF9, ["RAINY"] = 0x027CBD,
	["SAND STORM"] = 0xFFA500, ["HELL"] = 0xFB4F29, ["STARFALL"] = 0x3050D1, ["HEAVEN"] = 0xE7DB43,
	["LOST FOREST"] = 0x056B20, ["CORRUPTION"] = 0x540787, ["NULL"] = 0x3D3D3D, ["GLITCHED"] = 0x94F525,
	["DREAMSPACE"] = 0xE736FF, ["CYBERSPACE"] = 0x181ED9, ["SINGULARITY"] = 0xC23C08,
	["THE RADIANT FOREST"] = 0x9E1FC4, ["AURORA"] = 0x9F73FF, ["BLOOD RAIN"] = 0xBA0909,
	["GRAVEYARD"] = 0x737373, ["PUMPKIN MOON"] = 0xFF5917, ["INCINERATOR"] = 0xFF9838, ["BLAZING SUN"] = 0xFFB947,
}

local BIOME_IMAGE_BASES = {
	"https://raw.githubusercontent.com/gustaslaoq/MobileMacro/main/images/",
	"https://raw.githubusercontent.com/OlOlOlBAKA/Sol-s-RNG/refs/heads/main/Images/",
}

local function encodeBiomeFile(fileName: string): string
	return tostring(fileName):gsub(" ", "%%20")
end

local function buildBiomeImageUrl(fileName: string, baseIndex: number?): string
	if type(fileName) ~= "string" or fileName == "" then return "" end
	if fileName:match("^https?://") then return fileName end
	local encoded = encodeBiomeFile(fileName)
	local idx = tonumber(baseIndex)
	if idx and BIOME_IMAGE_BASES[idx] then return BIOME_IMAGE_BASES[idx] .. encoded end
	return BIOME_IMAGE_BASES[1] .. encoded
end

local BIOME_THUMBNAILS = {
	["NORMAL"] = buildBiomeImageUrl("template.png", 1), ["WINDY"] = buildBiomeImageUrl("Windy.png", 1),
	["SNOWY"] = buildBiomeImageUrl("Snowy.png", 1), ["RAINY"] = buildBiomeImageUrl("Rainy.png", 1),
	["SAND STORM"] = buildBiomeImageUrl("Sand Storm.png", 1), ["HELL"] = buildBiomeImageUrl("Hell.png", 1),
	["STARFALL"] = buildBiomeImageUrl("Starfall.png", 1), ["HEAVEN"] = buildBiomeImageUrl("Heaven.png", 1),
	["LOST FOREST"] = buildBiomeImageUrl("LOST FOREST.png", 2), ["CORRUPTION"] = buildBiomeImageUrl("Corruption.png", 1),
	["NULL"] = buildBiomeImageUrl("Null.png", 1), ["GLITCHED"] = buildBiomeImageUrl("Glitched.png", 1),
	["DREAMSPACE"] = buildBiomeImageUrl("Dreamspace.png", 1), ["CYBERSPACE"] = buildBiomeImageUrl("Cyberspace.jpg", 1),
	["SINGULARITY"] = buildBiomeImageUrl("SINGULARITY.png", 2), ["THE RADIANT FOREST"] = buildBiomeImageUrl("THE RADIANT FOREST.png", 2),
	["AURORA"] = buildBiomeImageUrl("Aurora.png", 1), ["BLOOD RAIN"] = buildBiomeImageUrl("BLOOD20RAIN.png", 2),
	["GRAVEYARD"] = buildBiomeImageUrl("GRAVEYARD.png", 2), ["PUMPKIN MOON"] = buildBiomeImageUrl("PUMPKIN MOON.png", 2),
	["INCINERATOR"] = buildBiomeImageUrl("blazing sun.png", 2), ["BLAZING SUN"] = buildBiomeImageUrl("incinerator.png", 2),
}

local MERCHANT_DEFAULT_COLOR = 0xFFFFFF
local MERCHANT_DEFAULT_THUMBNAIL = buildBiomeImageUrl("template.png", 1)
local MERCHANT_COLORS = { ["MARI"] = 0xFFFFFF, ["JESTER"] = 0x751FDE, ["RIN"] = 0xF2661B }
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
	s = s:gsub("^%[%s*", ""):gsub("%s*%]$", ""):upper():gsub("%s+", " ")
	if s == "" or s:find("ERRORWHILERETRIEVINGTIME", 1, true) or s:find("RETRIEVING", 1, true) or s == "DAY" or s == "NIGHT" or s:match("^V%d+%.%d+") then return nil end
	if KNOWN_BIOMES[s] then return s end
	if s:match("^%[?%s*%x+%-%x+%-%x+%-%x+%-%x+%s*%]?$") or s:match("^%x+%-%x+%-%x+%-%x+%-%x+$") then return "GLITCHED" end
	local digitCount = select(2, s:gsub("%d", ""))
	local alphaCount = select(2, s:gsub("%a", ""))
	local symbolCount = select(2, s:gsub("[^%w%s]", ""))
	if #s >= 8 and digitCount >= 2 and (symbolCount >= 2 or (hadBrackets and alphaCount >= 1)) then return "GLITCHED" end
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
	local map = {}; for _, m in ipairs(MERCHANT_LIST) do map[m] = "Disable" end
	if type(raw) ~= "string" or raw == "" then return map end
	local ok, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
	if ok and type(decoded) == "table" then
		for k, v in pairs(decoded) do local tag = tostring(k):upper(); if map[tag] ~= nil then map[tag] = normalizePingMode(v) end end
	end
	return map
end
local function encodeMerchantPingMap(map: { [string]: string }): string
	local clean = {}; for _, m in ipairs(MERCHANT_LIST) do clean[m] = normalizePingMode(map[m]) end
	local ok, encoded = pcall(function() return HttpService:JSONEncode(clean) end)
	return ok and encoded or "{}"
end
local function decodeMerchantRoleMap(raw: any): { [string]: string }
	local map = {}; for _, m in ipairs(MERCHANT_LIST) do map[m] = "" end
	if type(raw) ~= "string" or raw == "" then return map end
	local ok, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
	if ok and type(decoded) == "table" then
		for k, v in pairs(decoded) do local tag = tostring(k):upper(); if map[tag] ~= nil then map[tag] = tostring(v or ""):gsub("%D", "") end end
	end
	return map
end
local function encodeMerchantRoleMap(map: { [string]: string }): string
	local clean = {}; for _, m in ipairs(MERCHANT_LIST) do clean[m] = tostring(map[m] or ""):gsub("%D", "") end
	local ok, encoded = pcall(function() return HttpService:JSONEncode(clean) end)
	return ok and encoded or "{}"
end

type SavedSpotEntry = { key: string, x: number, y: number, z: number }
local function roundCoord(n: any): number?
	local num = tonumber(n)
	if not num or num ~= num or num == math.huge or num == -math.huge then return nil end
	return math.floor(num * 100 + 0.5) / 100
end
local function makePosKey(x: number, y: number, z: number): string return string.format("%.2f,%.2f,%.2f", x, y, z) end
local function isTableRefString(raw: any): boolean return type(raw) == "string" and raw:match("^%s*table:%s*0x[%x]+") ~= nil end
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
				local norm = normalizeBiomeName(v); if norm and KNOWN_BIOMES[norm] then set[norm] = true end
			elseif v == true then
				local norm = normalizeBiomeName(k); if norm and KNOWN_BIOMES[norm] then set[norm] = true end
			end
		end
	elseif type(selected) == "string" then
		local norm = normalizeBiomeName(selected); if norm and KNOWN_BIOMES[norm] then set[norm] = true end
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
	if ok and type(decoded) == "table" then set = extractMultiBiomeSelection(decoded) end
	return set
end
local function encodeProtectedBiomes(set: { [string]: boolean }): string
	local arr = {}; for _, b in ipairs(BIOME_LIST) do if set[b] == true then table.insert(arr, b) end end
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
			local pos = Vector3.new(x, y, z); local merged = false
			for _, existing in ipairs(out) do if (Vector3.new(existing.x, existing.y, existing.z) - pos).Magnitude <= 4 then merged = true; break end end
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
	local map = {}; for _, b in ipairs(BIOME_LIST) do map[b] = "Disable" end
	if type(raw) ~= "string" or raw == "" then return map end
	local ok, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
	if ok and type(decoded) == "table" then
		for k, v in pairs(decoded) do local normKey = normalizeBiomeName(k); if normKey and KNOWN_BIOMES[normKey] then map[normKey] = normalizePingMode(v) end end
	end
	return map
end
local function encodePingMap(map: { [string]: string }): string
	local clean = {}; for _, b in ipairs(BIOME_LIST) do clean[b] = normalizePingMode(map[b]) end
	local ok, encoded = pcall(function() return HttpService:JSONEncode(clean) end)
	return ok and encoded or "{}"
end
local function decodeRoleMap(raw: any): { [string]: string }
	local map = {}; for _, b in ipairs(BIOME_LIST) do map[b] = "" end
	if type(raw) ~= "string" or raw == "" then return map end
	local ok, decoded = pcall(function() return HttpService:JSONDecode(raw) end)
	if ok and type(decoded) == "table" then
		for k, v in pairs(decoded) do local normKey = normalizeBiomeName(k); if normKey and KNOWN_BIOMES[normKey] then map[normKey] = tostring(v or ""):gsub("%D", "") end end
	end
	return map
end
local function encodeRoleMap(map: { [string]: string }): string
	local clean = {}; for _, b in ipairs(BIOME_LIST) do clean[b] = tostring(map[b] or ""):gsub("%D", "") end
	local ok, encoded = pcall(function() return HttpService:JSONEncode(clean) end)
	return ok and encoded or "{}"
end

local function getPersistentStoreFolder(): string return "AutoFishConfig" end
local function ensureStoreFolder()
	local makeFn, isFolderFn = getExecFn("makefolder"), getExecFn("isfolder")
	if makeFn and not (isFolderFn and isFolderFn(getPersistentStoreFolder())) then pcall(makeFn, getPersistentStoreFolder()) end
end
local function saveSpotsFile(list: { SavedSpotEntry }, selectedKey: string)
	local writeFn = getExecFn("writefile")
	if not writeFn then return end
	pcall(function()
		ensureStoreFolder()
		writeFn(getPersistentStoreFolder() .. "/SavedSpots.json", HttpService:JSONEncode({ spots = normalizeSpotList(list), selected = extractDropdownOption(selectedKey) }))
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

local function normalizeBiomeCounts(raw: any): { [string]: number }
	local out = {}; for _, b in ipairs(BIOME_LIST) do out[b] = 0 end
	if type(raw) == "table" then
		for k, v in pairs(raw) do local norm = normalizeBiomeName(k); if norm and KNOWN_BIOMES[norm] then out[norm] = math.max(0, math.floor(tonumber(v) or 0)) end end
	end
	return out
end
local function normalizeMerchantCounts(raw: any): { [string]: number }
	local out = {}; for _, m in ipairs(MERCHANT_LIST) do out[m] = 0 end
	if type(raw) == "table" then
		for k, v in pairs(raw) do local tag = tostring(k or ""):upper(); if out[tag] ~= nil then out[tag] = math.max(0, math.floor(tonumber(v) or 0)) end end
	end
	return out
end
local function sumBiomeCounts(counts: { [string]: number }, filterList: { string }?): number
	local list, total = filterList or BIOME_LIST, 0
	for _, b in ipairs(list) do total += math.max(0, math.floor(tonumber(counts[b]) or 0)) end
	return total
end
local function sumMerchantCounts(counts: { [string]: number }): number
	local total = 0; for _, m in ipairs(MERCHANT_LIST) do total += math.max(0, math.floor(tonumber(counts[m]) or 0)) end; return total
end
local function formatCountLines(names: { string }, counts: { [string]: number }, emptyText: string): string
	local lines = {}
	for _, name in ipairs(names) do local c = math.max(0, math.floor(tonumber(counts[name]) or 0)); if c > 0 then table.insert(lines, string.format("%s: %d", name, c)) end end
	return (#lines == 0) and emptyText or table.concat(lines, ", ")
end

local function loadPersistentStats()
	local stats = { totalCaught = 0, totalFail = 0, totalRunningSec = 0, biomeCounts = normalizeBiomeCounts(nil), merchantCounts = normalizeMerchantCounts(nil) }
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
	local writeFn = getExecFn("writefile"); if not writeFn then return end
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
	local now = os.clock(); local delta = math.max(0, now - lastSavedRunningClock)
	if delta >= 1 then lastSavedRunningClock = now; persistentStats.totalRunningSec += math.floor(delta); if forceSave then savePersistentStats(persistentStats) end
	elseif forceSave then savePersistentStats(persistentStats) end
end
local function getAllTimeRunningSec(): number
	return persistentStats.totalRunningSec + math.floor(math.max(0, os.clock() - lastSavedRunningClock))
end

local sessionStats = { totalCaught = 0, totalFail = 0, biomeCounts = normalizeBiomeCounts(nil), merchantCounts = normalizeMerchantCounts(nil) }
local function syncStatsToAttributes()
	player:SetAttribute(attrTotalCaught, persistentStats.totalCaught)
	player:SetAttribute(attrTotalFail, persistentStats.totalFail)
	player:SetAttribute(attrBiomeCountsJson, HttpService:JSONEncode(persistentStats.biomeCounts))
end
local function recordBiomeEncounter(biomeName: string)
	local norm = normalizeBiomeName(biomeName); if not norm or not KNOWN_BIOMES[norm] then return end
	persistentStats.biomeCounts[norm] = (persistentStats.biomeCounts[norm] or 0) + 1
	sessionStats.biomeCounts[norm] = (sessionStats.biomeCounts[norm] or 0) + 1
	flushRunningTime(true); syncStatsToAttributes()
end
local function recordMerchantEncounter(tag: string)
	local upper = tostring(tag or ""):upper(); if sessionStats.merchantCounts[upper] == nil then return end
	persistentStats.merchantCounts[upper] = (persistentStats.merchantCounts[upper] or 0) + 1
	sessionStats.merchantCounts[upper] = (sessionStats.merchantCounts[upper] or 0) + 1
	flushRunningTime(true)
end

local function httpPostJson(url: string, body: string)
	local g = getEnv()
	local req = getExecFn("request") or getExecFn("http_request") or (type(g.syn) == "table" and type(g.syn.request) == "function" and g.syn.request)
	if req then return pcall(req, { Url = url, Method = "POST", Headers = { ["Content-Type"] = "application/json" }, Body = body }) end
	return pcall(function() HttpService:PostAsync(url, body, Enum.HttpContentType.ApplicationJson) end)
end
local function getWebhookUrlTrimmed(): string return tostring(player:GetAttribute(attrWebhookUrl) or ""):gsub("^%s+", ""):gsub("%s+$", "") end
local function isStatisticLogEnabled(): boolean return player:GetAttribute(attrStatsLogEnabled) ~= false end
local function getStatisticIntervalMinutes(): number return math.clamp(tonumber(player:GetAttribute(attrStatsIntervalMin)) or 15, 1, 1440) end

local function postStatsWebhook(reasonLabel: string?, blocking: boolean?)
	if not isStatisticLogEnabled() then return end
	local url = getWebhookUrlTrimmed(); if url == "" then return end
	local psLink = tostring(player:GetAttribute(attrPrivateServerLink) or ""):gsub("^%s+", ""):gsub("%s+$", "")
	local fields = {
		{ name = "Total Biomes (Session)", value = tostring(sumBiomeCounts(sessionStats.biomeCounts)), inline = true },
		{ name = "Permanent Biomes", value = string.format("%d (%s)", sumBiomeCounts(sessionStats.biomeCounts, PERMANENT_BIOME_LIST), formatCountLines(PERMANENT_BIOME_LIST, sessionStats.biomeCounts, "None")), inline = false },
		{ name = "Event Biomes", value = string.format("%d (%s)", sumBiomeCounts(sessionStats.biomeCounts, EVENT_BIOME_LIST), formatCountLines(EVENT_BIOME_LIST, sessionStats.biomeCounts, "None")), inline = false },
		{ name = "Total Merchants (Session)", value = tostring(sumMerchantCounts(sessionStats.merchantCounts)), inline = true },
		{ name = "Merchants Found", value = formatCountLines(MERCHANT_LIST, sessionStats.merchantCounts, "None"), inline = true },
		{ name = "Total Fish Caught", value = tostring(sessionStats.totalCaught), inline = true },
		{ name = "Total Fish Failed Caught", value = tostring(sessionStats.totalFail), inline = true },
		{ name = "Session Running Time", value = formatSessionTime(), inline = true },
		{ name = "Auto Reconnect", value = player:GetAttribute(attrAutoExec) ~= false and "ON" or "OFF", inline = true },
	}
	if psLink ~= "" then table.insert(fields, { name = "Private Server", value = psLink, inline = false }) end
	local body = HttpService:JSONEncode({ embeds = { { title = "", description = "> # " .. (reasonLabel or "Stats Log"), color = 0x3498DB, fields = fields, timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ") } } })
	local function sendNow() local ok, res = httpPostJson(url, body); if not ok then warn("[stats webhook] post failed:", res) end end
	if blocking then sendNow() else task.spawn(sendNow) end
end

local function armHostQueueOnTeleport(enabledFlag: boolean)
	local queueFn = getExecFn("queue_on_teleport") or getExecFn("queueteport")
	if not queueFn then warn("[auto reconnect] queue_on_teleport not available on host"); return end
	if not enabledFlag then print("[auto reconnect] OFF (host queue skipped)"); return end
	local payload = string.format([==[
		local env = (type(getgenv) == "function" and getgenv()) or _G
		env.Executed = false; env.ExecutedJobId = ""
		if not game:IsLoaded() then pcall(function() game.Loaded:Wait() end) end
		local Players = game:GetService("Players")
		local lp = Players.LocalPlayer or Players.PlayerAdded:Wait()
		local guardAttr = "__TestingFishingQueuedJob"
		local job = tostring(game.JobId)
		if job ~= "" and lp:GetAttribute(guardAttr) == job then return end
		lp:SetAttribute(guardAttr, job)
		local okFetch, src = pcall(function() return game:HttpGet(%q, true) end)
		if not okFetch or type(src) ~= "string" or src == "" then lp:SetAttribute(guardAttr, ""); return end
		local fn = loadstring(src)
		if type(fn) == "function" then task.spawn(function() pcall(fn) end) end
	]==], AUTO_EXEC_URL)
	local ok = pcall(queueFn, payload)
	if ok then print("[auto reconnect] ON (host queued for next teleport)") else warn("[auto reconnect] host queue_on_teleport failed") end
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
		local maxX, maxY = math.max(0, math.floor(vp.X - 2)), math.max(0, math.floor(vp.Y - 2))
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
		if fn then local ok, list = pcall(fn); if ok and type(list) == "table" then return list end end
	end
	return {}
end
local function readActorName(entry: any): string
	if typeof(entry) == "Instance" then return tostring(entry.Name or "") end
	if type(entry) == "table" then
		if typeof(entry.Actor) == "Instance" then return tostring(entry.Actor.Name or "") end
		if type(entry.Name) == "string" then return entry.Name end
	end
	return ""
end
local function findActor(name: string)
	local list = getActorsList(); local targetLow = string.lower(name)
	for _, entry in ipairs(list) do local n = readActorName(entry); if n == name or string.lower(n) == targetLow then return entry end end
	if #list == 1 then return list[1] end
	return nil, name .. " actor not found (count=" .. tostring(#list) .. ")"
end
local function runActorSafe(actorObj: any, code: string): boolean
	if not actorObj or type(code) ~= "string" then return false end
	local fn = getExecFn("run_on_actor"); if not fn then return false end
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
		local pos = Vector3.new(entry.x, entry.y, entry.z); local dup = false
		for _, m in ipairs(merged) do if (Vector3.new(m.x, m.y, m.z) - pos).Magnitude <= 4 then dup = true; break end end
		if not dup then table.insert(merged, entry) end
	end
	player:SetAttribute(attrSavedSpots, encodeSpotList(merged))
	local chosenSelected = (fileSelected and fileSelected ~= "") and fileSelected or ((#merged > 0) and merged[1].key or AUTO_SPOT_LABEL)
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

local sessionStartedSent = false
local function trySendSessionStartedWebhook()
	if sessionStartedSent then return end
	local url = getWebhookUrlTrimmed(); if url == "" then return end
	sessionStartedSent = true
	local psLink = tostring(player:GetAttribute(attrPrivateServerLink) or ""):gsub("^%s+", ""):gsub("%s+$", "")
	local fields = {
		{ name = "Player", value = string.format("%s (@%s)", player.DisplayName, player.Name), inline = true },
		{ name = "Auto Reconnect", value = player:GetAttribute(attrAutoExec) ~= false and "ON" or "OFF", inline = true },
		{ name = "Statistic Log", value = string.format("%s (Every %dm)", isStatisticLogEnabled() and "ON" or "OFF", getStatisticIntervalMinutes()), inline = true },
	}
	if psLink ~= "" then table.insert(fields, { name = "Private Server", value = psLink, inline = false }) end
	local body = HttpService:JSONEncode({ embeds = { { title = "Session Started", description = "> # Session Initialized", color = 0x2ECC71, fields = fields, timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ") } } })
	task.spawn(function() local ok, res = httpPostJson(url, body); if not ok then sessionStartedSent = false; warn("[session webhook] post failed:", res) end end)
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

task.spawn(function()
	local lastSentClock = os.clock()
	while player.Parent and player:GetAttribute(attrSession) == bridgeSession do
		task.wait(5)
		if not isStatisticLogEnabled() then lastSentClock = os.clock(); continue end
		local intervalSec = getStatisticIntervalMinutes() * 60
		if (os.clock() - lastSentClock) >= intervalSec then
			lastSentClock = os.clock()
			postStatsWebhook(string.format("Statistic Log (Every %dm)", getStatisticIntervalMinutes()), false)
		end
	end
end)

local lastSellEventSeqSeen = tonumber(player:GetAttribute(attrSellEventSeq)) or 0
local sellEventConn = player:GetAttributeChangedSignal(attrSellEventSeq):Connect(function()
	if player:GetAttribute(attrSession) ~= bridgeSession then return end
	local seq = tonumber(player:GetAttribute(attrSellEventSeq)) or 0
	if seq == lastSellEventSeqSeen then return end
	lastSellEventSeqSeen = seq
	local url = getWebhookUrlTrimmed(); if url == "" then return end
	local okDec, ev = pcall(function() return HttpService:JSONDecode(tostring(player:GetAttribute(attrSellEventJson) or "")) end)
	if not okDec or type(ev) ~= "table" then return end
	local stage = tostring(ev.stage or "completed")
	local beforeCount, afterCount, capacity = tonumber(ev.beforeCount) or 0, tonumber(ev.afterCount) or 0, tonumber(ev.capacity) or 0
	local title, desc, color = "Sell Completed", "> # Fish Sold", 0x2ECC71
	if stage == "started" then title, desc, color = "Selling Started", "> # Heading to Fish Shop", 0xF1C40F
	elseif stage == "failed" then title, desc, color = "Sell Incomplete", "> # Sell Cycle Failed", 0xE74C3C end
	local fields = {
		{ name = "Reason", value = tostring(ev.reason or "auto"), inline = true },
		{ name = "Bag", value = string.format("%d -> %d / %d", beforeCount, afterCount, capacity), inline = true },
		{ name = "Sold (est.)", value = tostring(math.max(0, beforeCount - afterCount)), inline = true },
		{ name = "Session Time", value = formatSessionTime(), inline = true },
	}
	local psLink = tostring(player:GetAttribute(attrPrivateServerLink) or ""):gsub("^%s+", ""):gsub("%s+$", "")
	if psLink ~= "" then table.insert(fields, { name = "Private Server", value = psLink, inline = false }) end
	local body = HttpService:JSONEncode({ embeds = { { title = title, description = desc, color = color, fields = fields, timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ") } } })
	task.spawn(function() local ok, res = httpPostJson(url, body); if not ok then warn("[sell webhook] post failed:", res) end end)
end)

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
	sessionStats.totalCaught += math.max(0, c - lastSyncedCaught)
	sessionStats.totalFail += math.max(0, f - lastSyncedFail)
	lastSyncedCaught, lastSyncedFail = c, f
	persistentStats.totalCaught, persistentStats.totalFail = c, f
	flushRunningTime(true)
end)

local queueSignalConn = player:GetAttributeChangedSignal(attrQueueSync):Connect(function()
	if player:GetAttribute(attrSession) ~= bridgeSession then return end
	armHostQueueOnTeleport(player:GetAttribute(attrAutoExec) ~= false)
end)

local okRayfield, Rayfield = pcall(function() return loadstring(game:HttpGet("https://sirius.menu/rayfield"))() end)
local rayfieldWindow, spotDropdown = nil, nil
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
local function getCurrentBiomeDisplay(): string return normalizeBiomeName(player:GetAttribute(attrBiomeCurrent)) or "NORMAL" end

local homeBiomeLabel, homeActivityLabel, homeBagLabel, homeSpotLabel, homeFlagsLabel, homeStatsLabel, homeWebhookLabel
local statsTotalBiomesLabel, statsPermBiomesLabel, statsEventBiomesLabel
local statsTotalMerchantsLabel, statsMerchantsDetailLabel
local statsCaughtLabel, statsFailedLabel, statsRunningTimeLabel
local itemStatusLabel

local function setLabelSafe(lbl, text: string)
	if lbl and type(lbl.Set) == "function" then pcall(function() lbl:Set(text) end) end
end
local function refreshStatsTab()
	setLabelSafe(statsTotalBiomesLabel, "Total Biomes: " .. tostring(sumBiomeCounts(persistentStats.biomeCounts)))
	setLabelSafe(statsPermBiomesLabel, string.format("Permanent Biomes (%d): %s", sumBiomeCounts(persistentStats.biomeCounts, PERMANENT_BIOME_LIST), formatCountLines(PERMANENT_BIOME_LIST, persistentStats.biomeCounts, "None")))
	setLabelSafe(statsEventBiomesLabel, string.format("Event Biomes (%d): %s", sumBiomeCounts(persistentStats.biomeCounts, EVENT_BIOME_LIST), formatCountLines(EVENT_BIOME_LIST, persistentStats.biomeCounts, "None")))
	setLabelSafe(statsTotalMerchantsLabel, "Total Merchants: " .. tostring(sumMerchantCounts(persistentStats.merchantCounts)))
	setLabelSafe(statsMerchantsDetailLabel, "Merchants: " .. formatCountLines(MERCHANT_LIST, persistentStats.merchantCounts, "None"))
	setLabelSafe(statsCaughtLabel, "Total Fish Caught: " .. tostring(persistentStats.totalCaught))
	setLabelSafe(statsFailedLabel, "Total Fish Failed Caught: " .. tostring(persistentStats.totalFail))
	setLabelSafe(statsRunningTimeLabel, "Total Running Time: " .. formatDuration(getAllTimeRunningSec()))
end
local function refreshHomeStatus()
	local biomeText = getCurrentBiomeDisplay()
	local scanOn = player:GetAttribute(attrBiomeScanEnabled) ~= false and "ON" or "OFF"
	local scanInterval = math.clamp(tonumber(player:GetAttribute(attrBiomeScanInterval)) or 3, 1, 10)
	local bagLimit = math.max(0, math.floor(tonumber(player:GetAttribute(attrBagMaxLimit)) or 0))
	local savedCount = #decodeSpotList(player:GetAttribute(attrSavedSpots))
	local selectedSpot = extractDropdownOption(player:GetAttribute(attrSelectedSpot))
	local jobShort = tostring(game.JobId); if #jobShort > 12 then jobShort = jobShort:sub(1, 12) .. "..." end
	setLabelSafe(homeBiomeLabel, string.format("Biome: %s (Scan: %s %ds)", biomeText, scanOn, scanInterval))
	setLabelSafe(homeActivityLabel, "Activity Status: " .. computeActivityStatus() .. " (" .. tostring(player:GetAttribute(attrLastActivity) or "-") .. ")")
	setLabelSafe(homeBagLabel, "Bag / Limit: " .. tostring(player:GetAttribute(attrBagStatus) or "0/0") .. " | Cap: " .. (bagLimit > 0 and tostring(bagLimit) or "Game"))
	setLabelSafe(homeSpotLabel, "Spot: " .. selectedSpot .. " | Saved: " .. tostring(savedCount))
	setLabelSafe(homeFlagsLabel, string.format("AutoFish: %s | AutoSell: %s | AutoReconnect: %s", player:GetAttribute(attrEnabled) == true and "ON" or "OFF", player:GetAttribute(attrAutoSell) == true and "ON" or "OFF", player:GetAttribute(attrAutoExec) ~= false and "ON" or "OFF"))
	setLabelSafe(homeStatsLabel, string.format("All-Time: Caught: %d | Fail: %d | Uptime: %s", persistentStats.totalCaught, persistentStats.totalFail, fmtElapsed()))
	setLabelSafe(homeWebhookLabel, string.format("Webhook: %s | PS: %s | Job: %s", getWebhookUrlTrimmed() ~= "" and "OK" or "No", tostring(player:GetAttribute(attrPrivateServerLink) or "") ~= "" and "OK" or "No", jobShort ~= "" and jobShort or "Studio"))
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

	homeBiomeLabel = homeTab:CreateLabel("Biome: NORMAL (Scan: ON 3s)")
	homeActivityLabel = homeTab:CreateLabel("Activity Status: Fishing")
	homeBagLabel = homeTab:CreateLabel("Bag / Limit: 0/0 | Cap: Game")
	homeSpotLabel = homeTab:CreateLabel("Spot: Auto (Saved First) | Saved: 0")
	homeFlagsLabel = homeTab:CreateLabel("AutoFish: ON | AutoSell: OFF | AutoReconnect: ON")
	homeStatsLabel = homeTab:CreateLabel("All-Time: Caught: 0 | Fail: 0 | Uptime: 0.00s")
	homeWebhookLabel = homeTab:CreateLabel("Webhook: No | PS: No | Job: -")

	homeTab:CreateButton({ Name = "Force Sell Now", Callback = function() player:SetAttribute(attrForceSellReq, (tonumber(player:GetAttribute(attrForceSellReq)) or 0) + 1); refreshHomeStatus(); notifyRayfield("Home", "Force sell requested.", 3) end })
	homeTab:CreateButton({ Name = "Refresh Status Now", Callback = function() refreshHomeStatus(); notifyRayfield("Home", "Status refreshed.", 2) end })

	statsTotalBiomesLabel = statsTab:CreateLabel("Total Biomes: 0")
	statsPermBiomesLabel = statsTab:CreateLabel("Permanent Biomes (0): None")
	statsEventBiomesLabel = statsTab:CreateLabel("Event Biomes (0): None")
	statsTotalMerchantsLabel = statsTab:CreateLabel("Total Merchants: 0")
	statsMerchantsDetailLabel = statsTab:CreateLabel("Merchants: None")
	statsCaughtLabel = statsTab:CreateLabel("Total Fish Caught: 0")
	statsFailedLabel = statsTab:CreateLabel("Total Fish Failed Caught: 0")
	statsRunningTimeLabel = statsTab:CreateLabel("Total Running Time: 0m 00s")
	statsTab:CreateButton({ Name = "Save Stats Now", Callback = function() flushRunningTime(true); refreshStatsTab(); notifyRayfield("Stats", "All-time stats saved.", 3) end })

	mainTab:CreateToggle({
		Name = "Auto Fish",
		CurrentValue = player:GetAttribute(attrEnabled) ~= false,
		Flag = "AutoFishEnabled",
		Callback = function(val)
			local enabledState = val == true
			player:SetAttribute(attrEnabled, enabledState)
			if not enabledState then
				player:SetAttribute(attrActive, false)
				player:SetAttribute(attrLastActivity, "Paused")
			end
			refreshHomeStatus()
		end,
	})
	mainTab:CreateToggle({ Name = "Auto Sell", CurrentValue = player:GetAttribute(attrAutoSell) == true, Flag = "AutoSellEnabled", Callback = function(val) player:SetAttribute(attrAutoSell, val == true); refreshHomeStatus() end })
	mainTab:CreateInput({ Name = "Max Bag Limit (0 = Game Cap)", CurrentValue = tostring(tonumber(player:GetAttribute(attrBagMaxLimit)) or 0), PlaceholderText = "e.g. 100", RemoveTextAfterFocusLost = false, Flag = "BagMaxLimit", Callback = function(text) player:SetAttribute(attrBagMaxLimit, math.max(0, math.floor(tonumber(tostring(text or ""):gsub("%D", "")) or 0))); refreshHomeStatus() end })
	mainTab:CreateButton({ Name = "Scan Nearest Spot (20 studs)", Callback = function() player:SetAttribute(attrScanReq, (tonumber(player:GetAttribute(attrScanReq)) or 0) + 1) end })
	spotDropdown = mainTab:CreateDropdown({
		Name = "Saved Spots", Options = buildSpotOptions(), CurrentOption = { currentDropdownSelection }, MultipleOptions = false, Flag = "SelectedFishingSpot",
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
			if currentDropdownSelection == "" or currentDropdownSelection == AUTO_SPOT_LABEL then return end
			local list = decodeSpotList(player:GetAttribute(attrSavedSpots)); local nextList, removed = {}, false
			for _, entry in ipairs(list) do if entry.key == currentDropdownSelection then removed = true else table.insert(nextList, entry) end end
			if removed then
				local nextSel = (#nextList > 0) and nextList[1].key or AUTO_SPOT_LABEL
				player:SetAttribute(attrSavedSpots, encodeSpotList(nextList)); saveSpotsFile(nextList, nextSel); refreshSpotDropdown(nextSel); refreshHomeStatus()
			end
		end,
	})

	itemStatusLabel = itemTab:CreateLabel("Status: Idle | Guard: Minigame/Selling Only")
	itemTab:CreateToggle({ Name = "Auto Biome Randomizer (BR)", CurrentValue = player:GetAttribute(attrItemBrEnabled) == true, Flag = "AutoItemBrEnabled", Callback = function(val) player:SetAttribute(attrItemBrEnabled, val == true) end })
	itemTab:CreateToggle({ Name = "Auto Strange Controller (SC)", CurrentValue = player:GetAttribute(attrItemScEnabled) == true, Flag = "AutoItemScEnabled", Callback = function(val) player:SetAttribute(attrItemScEnabled, val == true) end })
	itemTab:CreateInput({ Name = "Cycle Interval (sec)", CurrentValue = tostring(tonumber(player:GetAttribute(attrItemCycleSec)) or 300), PlaceholderText = "300", RemoveTextAfterFocusLost = false, Flag = "ItemCycleSec", Callback = function(text) player:SetAttribute(attrItemCycleSec, math.clamp(tonumber(tostring(text or ""):gsub("[^%d%.]", "")) or 300, 10, 86400)) end })
	itemTab:CreateInput({ Name = "Delay BR to SC (sec)", CurrentValue = tostring(tonumber(player:GetAttribute(attrItemBetweenSec)) or 2.5), PlaceholderText = "2.5", RemoveTextAfterFocusLost = false, Flag = "ItemBetweenSec", Callback = function(text) player:SetAttribute(attrItemBetweenSec, math.clamp(tonumber(tostring(text or ""):gsub("[^%d%.]", "")) or 2.5, 2, 10)) end })
	itemTab:CreateInput({ Name = "Use Amount", CurrentValue = tostring(player:GetAttribute(attrItemAmount) or "1"), PlaceholderText = "1", RemoveTextAfterFocusLost = false, Flag = "ItemUseAmount", Callback = function(text) local c = tostring(text or ""):gsub("%D", ""); player:SetAttribute(attrItemAmount, c == "" and "1" or c) end })
	local initialProtectedSet = decodeProtectedBiomes(player:GetAttribute(attrItemProtectedBiomesJson))
	local initialProtectedList = {}; for _, b in ipairs(BIOME_LIST) do if initialProtectedSet[b] then table.insert(initialProtectedList, b) end end
	itemTab:CreateDropdown({ Name = "Avoid Changing Biomes (Stop BR/SC)", Options = BIOME_LIST, CurrentOption = initialProtectedList, MultipleOptions = true, Flag = "ItemProtectedBiomes", Callback = function(selected) player:SetAttribute(attrItemProtectedBiomesJson, encodeProtectedBiomes(extractMultiBiomeSelection(selected))) end })
	itemTab:CreateButton({ Name = "Test BR / SC Cycle Now", Callback = function() player:SetAttribute(attrItemTestReq, (tonumber(player:GetAttribute(attrItemTestReq)) or 0) + 1); notifyRayfield("Item", "Queued BR/SC cycle test.", 3) end })

	miscTab:CreateToggle({ Name = "Biome Detection", CurrentValue = player:GetAttribute(attrBiomeScanEnabled) ~= false, Flag = "BiomeScanEnabled", Callback = function(val) player:SetAttribute(attrBiomeScanEnabled, val == true); refreshHomeStatus() end })
	miscTab:CreateSlider({ Name = "Scan Interval (seconds)", Range = { 1, 10 }, Increment = 1, Suffix = "s", CurrentValue = math.clamp(tonumber(player:GetAttribute(attrBiomeScanInterval)) or 3, 1, 10), Flag = "BiomeScanInterval", Callback = function(val) player:SetAttribute(attrBiomeScanInterval, math.clamp(math.floor(tonumber(val) or 3), 1, 10)); refreshHomeStatus() end })
	miscTab:CreateToggle({ Name = "Auto Reconnect", CurrentValue = player:GetAttribute(attrAutoExec) ~= false, Flag = "AutoExecEnabled", Callback = function(val) local st = val == true; player:SetAttribute(attrAutoExec, st); armHostQueueOnTeleport(st); player:SetAttribute(attrQueueSync, (tonumber(player:GetAttribute(attrQueueSync)) or 0) + 1); refreshHomeStatus() end })
	miscTab:CreateButton({ Name = "Re-arm Auto Reconnect Queue Now", Callback = function() local en = player:GetAttribute(attrAutoExec) ~= false; armHostQueueOnTeleport(en); notifyRayfield("Misc", en and "Queued." or "OFF.", 3) end })

	webhookTab:CreateInput({ Name = "Discord Webhook URL", CurrentValue = tostring(player:GetAttribute(attrWebhookUrl) or ""), PlaceholderText = "https://discord.com/api/webhooks/...", RemoveTextAfterFocusLost = false, Flag = "BiomeWebhookUrl", Callback = function(text) player:SetAttribute(attrWebhookUrl, tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")); refreshHomeStatus(); trySendSessionStartedWebhook() end })
	webhookTab:CreateInput({ Name = "Private Server Link", CurrentValue = tostring(player:GetAttribute(attrPrivateServerLink) or ""), PlaceholderText = "https://www.roblox.com/share?code=...&type=Server", RemoveTextAfterFocusLost = false, Flag = "BiomePrivateServerLink", Callback = function(text) player:SetAttribute(attrPrivateServerLink, tostring(text or ""):gsub("^%s+", ""):gsub("%s+$", "")); refreshHomeStatus() end })
	webhookTab:CreateInput({ Name = "Webhook Debounce (sec)", CurrentValue = tostring(tonumber(player:GetAttribute(attrWebhookDebounce)) or 3), PlaceholderText = "3", RemoveTextAfterFocusLost = false, Flag = "BiomeWebhookDebounce", Callback = function(text) player:SetAttribute(attrWebhookDebounce, math.clamp(tonumber(text) or 3, 0, 60)) end })
	webhookTab:CreateToggle({ Name = "Enable Statistic Log", CurrentValue = player:GetAttribute(attrStatsLogEnabled) ~= false, Flag = "EnableStatisticLog", Callback = function(val) player:SetAttribute(attrStatsLogEnabled, val == true); refreshHomeStatus() end })
	webhookTab:CreateInput({ Name = "Send Every (minute)", CurrentValue = tostring(tonumber(player:GetAttribute(attrStatsIntervalMin)) or 15), PlaceholderText = "15", RemoveTextAfterFocusLost = false, Flag = "SendStatsEveryMinutes", Callback = function(text) player:SetAttribute(attrStatsIntervalMin, math.clamp(tonumber(tostring(text or ""):gsub("[^%d%.]", "")) or 15, 1, 1440)); refreshHomeStatus() end })
	webhookTab:CreateToggle({ Name = "Merchant Detection", CurrentValue = player:GetAttribute(attrMerchantDetectEnabled) ~= false, Flag = "MerchantDetectionEnabled", Callback = function(val) player:SetAttribute(attrMerchantDetectEnabled, val == true) end })

	local merchantPingMap = decodeMerchantPingMap(player:GetAttribute(attrMerchantPingJson))
	local merchantRoleMap = decodeMerchantRoleMap(player:GetAttribute(attrMerchantRoleMapJson))
	for _, merchantName in ipairs(MERCHANT_LIST) do
		local safeKey = merchantName:gsub("%s+", "_")
		webhookTab:CreateDropdown({ Name = merchantName .. " Ping", Options = PING_MODES, CurrentOption = { normalizePingMode(merchantPingMap[merchantName]) }, MultipleOptions = false, Flag = "MerchantPing_" .. safeKey, Callback = function(selected) local ch = extractDropdownOption(selected); merchantPingMap[merchantName] = normalizePingMode(ch == AUTO_SPOT_LABEL and "Disable" or ch); player:SetAttribute(attrMerchantPingJson, encodeMerchantPingMap(merchantPingMap)) end })
		webhookTab:CreateInput({ Name = merchantName .. " Role ID", CurrentValue = tostring(merchantRoleMap[merchantName] or ""), PlaceholderText = "Role ID for " .. merchantName, RemoveTextAfterFocusLost = false, Flag = "MerchantRole_" .. safeKey, Callback = function(text) merchantRoleMap[merchantName] = tostring(text or ""):gsub("%D", ""); player:SetAttribute(attrMerchantRoleMapJson, encodeMerchantRoleMap(merchantRoleMap)) end })
	end

	local pingMap = decodePingMap(player:GetAttribute(attrWebhookPingJson))
	local roleMap = decodeRoleMap(player:GetAttribute(attrWebhookRoleMapJson))
	for _, biomeName in ipairs(BIOME_LIST) do
		local safeKey = biomeName:gsub("%s+", "_")
		webhookTab:CreateDropdown({ Name = biomeName .. " Ping", Options = PING_MODES, CurrentOption = { normalizePingMode(pingMap[biomeName]) }, MultipleOptions = false, Flag = "BiomePing_" .. safeKey, Callback = function(selected) local ch = extractDropdownOption(selected); pingMap[biomeName] = normalizePingMode(ch == AUTO_SPOT_LABEL and "Disable" or ch); player:SetAttribute(attrWebhookPingJson, encodePingMap(pingMap)) end })
		webhookTab:CreateInput({ Name = biomeName .. " Role ID", CurrentValue = tostring(roleMap[biomeName] or ""), PlaceholderText = "Role ID for " .. biomeName, RemoveTextAfterFocusLost = false, Flag = "BiomeRole_" .. safeKey, Callback = function(text) roleMap[biomeName] = tostring(text or ""):gsub("%D", ""); player:SetAttribute(attrWebhookRoleMapJson, encodeRoleMap(roleMap)) end })
	end
	webhookTab:CreateButton({ Name = "Send Test Webhook", Callback = function() player:SetAttribute(attrWebhookTestReq, (tonumber(player:GetAttribute(attrWebhookTestReq)) or 0) + 1); notifyRayfield("Biome Webhook", "Test request queued.", 3) end })

	pcall(function() Rayfield:LoadConfiguration() end)
	Rayfield:SetVisibility(false)
	trySendSessionStartedWebhook()

	local postLoadSpots, postLoadSelected = loadSpotsFile()
	local finalSpots = normalizeSpotList(postLoadSpots)
	if #finalSpots == 0 then finalSpots = decodeSpotList(player:GetAttribute(attrSavedSpots)) end
	player:SetAttribute(attrSavedSpots, encodeSpotList(finalSpots))
	local finalSelected = (postLoadSelected and postLoadSelected ~= "") and postLoadSelected or ((#finalSpots > 0) and finalSpots[1].key or AUTO_SPOT_LABEL)
	saveSpotsFile(finalSpots, finalSelected)
	refreshSpotDropdown(finalSelected)
	refreshHomeStatus()

	task.spawn(function()
		local saveTick = 0
		while player.Parent and player:GetAttribute(attrSession) == bridgeSession do
			saveTick += 1; flushRunningTime(saveTick % 15 == 0); refreshHomeStatus(); task.wait(1)
		end
		flushRunningTime(true)
	end)

	local lastScanSeqSeen = tonumber(player:GetAttribute(attrScanSeq)) or 0
	scanSignalConn = player:GetAttributeChangedSignal(attrScanSeq):Connect(function()
		if player:GetAttribute(attrSession) ~= bridgeSession then return end
		local seq = tonumber(player:GetAttribute(attrScanSeq)) or 0; if seq == lastScanSeqSeen then return end; lastScanSeqSeen = seq
		local okScan = player:GetAttribute(attrScanOk) == true
		local sx, sy, sz = roundCoord(player:GetAttribute(attrScanX)), roundCoord(player:GetAttribute(attrScanY)), roundCoord(player:GetAttribute(attrScanZ))
		local msg = tostring(player:GetAttribute(attrScanMsg) or "")
		if not okScan or not sx or not sy or not sz then notifyRayfield("Fishing Spot", msg ~= "" and msg or "No fishing spot found within 20 studs.", 4); return end
		local posKey = makePosKey(sx, sy, sz); local list = decodeSpotList(player:GetAttribute(attrSavedSpots)); local updated = false
		for _, entry in ipairs(list) do if (Vector3.new(entry.x, entry.y, entry.z) - Vector3.new(sx, sy, sz)).Magnitude <= 4 then entry.x, entry.y, entry.z, entry.key = sx, sy, sz, posKey; updated = true; break end end
		if not updated then table.insert(list, { key = posKey, x = sx, y = sy, z = sz }) end
		player:SetAttribute(attrSavedSpots, encodeSpotList(list)); saveSpotsFile(list, posKey); refreshSpotDropdown(posKey); refreshHomeStatus()
	end)
else
	warn("[ui] Rayfield load failed, keeping bridge attributes only")
end

-- Branch A: Biome Scanner + Webhook
task.spawn(function()
	local cachedContainer: Instance? = nil
	local function countDirectTextLabels(inst: Instance): number local n = 0; for _, c in ipairs(inst:GetChildren()) do if c:IsA("TextLabel") then n += 1 end end; return n end
	local function findBiomeContainer(root: Instance, depth: number?): Instance?
		local d = depth or 0; if d > 10 then return nil end
		for _, c in ipairs(root:GetChildren()) do
			if c:IsA("TextLabel") and countDirectTextLabels(c) >= 2 then return c end
			local deeper = findBiomeContainer(c, d + 1); if deeper then return deeper end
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
		local playerGui = player:FindFirstChildOfClass("PlayerGui"); if not playerGui then return nil end
		local searchRoot: Instance = playerGui:FindFirstChild("MainInterface") or playerGui
		if cachedContainer and (not cachedContainer.Parent or countDirectTextLabels(cachedContainer) < 2) then cachedContainer = nil end
		if not cachedContainer then cachedContainer = findBiomeContainer(searchRoot, 0) or findBiomeContainer(playerGui, 0) end
		if not cachedContainer then return nil end
		local fallbackBiome: string? = nil
		for _, c in ipairs(cachedContainer:GetChildren()) do
			if c:IsA("TextLabel") and not isGlitchOverlayLabel(c) then
				local b = normalizeBiomeName(c.Text)
				if b then if c.ZIndex >= 2 then return b end; fallbackBiome = fallbackBiome or b end
			end
		end
		return fallbackBiome
	end
	local lastBiomeState, pendingTransition, lastSendAt, lastNotifiedBiome, glitchedLatched = nil, nil, 0, nil, false
	local lastTestSeen = tonumber(player:GetAttribute(attrWebhookTestReq)) or 0
	local function buildMention(biomeName: string): (string, table)
		local pMap, rMap = decodePingMap(player:GetAttribute(attrWebhookPingJson)), decodeRoleMap(player:GetAttribute(attrWebhookRoleMapJson))
		local mode, roleId = normalizePingMode(pMap[biomeName]), tostring(rMap[biomeName] or ""):gsub("%D", "")
		if mode == "Everyone" then return "@everyone", { parse = { "everyone" } } end
		if mode == "Role" and roleId ~= "" then return string.format("<@&%s>", roleId), { parse = {}, roles = { roleId } } end
		return "", { parse = {} }
	end
	local function buildEmbed(kind: string, prevBiome: string, currBiome: string)
		local psLink = tostring(player:GetAttribute(attrPrivateServerLink) or ""):gsub("^%s+", ""):gsub("%s+$", "")
		local ep = 0; pcall(function() ep = os.time() end)
		local title = ep > 0 and string.format("<t:%d:F> (<t:%d:R>)", ep, ep) or os.date("!%A, %B %d, %Y at %I:%M %p UTC")
		local desc = (kind == "spawn" and "> # Biome Started - " or kind == "ended" and "> # Biome Ended - " or "> # Biome Webhook Test - ") .. (kind == "ended" and prevBiome or currBiome)
		local color = BIOME_COLORS[kind == "ended" and prevBiome or currBiome] or 0x5865F2
		local countBiome = kind == "ended" and prevBiome or currBiome
		local fields = {
			{ name = "Biome Change", value = string.format("%s -> %s", prevBiome, currBiome), inline = true },
			{ name = "Session Time", value = formatSessionTime(), inline = true },
			{ name = "Seen Count (Session / All-Time)", value = string.format("%d / %d (%s)", sessionStats.biomeCounts[countBiome] or 0, persistentStats.biomeCounts[countBiome] or 0, countBiome), inline = true },
		}
		if kind ~= "ended" and psLink ~= "" then table.insert(fields, { name = "Private Server", value = psLink, inline = false }) end
		local embed = { title = title, description = desc, color = color, fields = fields, timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ") }
		local thumbUrl = tostring(BIOME_THUMBNAILS[countBiome] or ""):gsub("^%s+", ""):gsub("%s+$", "")
		if thumbUrl ~= "" then embed.thumbnail = { url = thumbUrl } end
		return embed
	end
	local function flushTransitions(transitions, isTest: boolean?)
		local url = getWebhookUrlTrimmed(); if url == "" then return end
		local debounceSec = math.clamp(tonumber(player:GetAttribute(attrWebhookDebounce)) or 3, 0, 60)
		local now = os.clock(); if not isTest and debounceSec > 0 and (now - lastSendAt < debounceSec) then return end; lastSendAt = now
		local embeds, mentionContent, allowedMentions = {}, "", { parse = {} }
		for _, tr in ipairs(transitions) do
			if tr.kind == "test" then mentionContent, allowedMentions = buildMention(tr.curr); table.insert(embeds, buildEmbed("test", tr.prev, tr.curr))
			elseif tr.kind == "single" then
				if tr.curr ~= "NORMAL" then mentionContent, allowedMentions = buildMention(tr.curr); table.insert(embeds, buildEmbed("spawn", tr.prev, tr.curr))
				elseif tr.prev ~= "NORMAL" then table.insert(embeds, buildEmbed("ended", tr.prev, tr.curr)) end
			elseif tr.kind == "merged" then
				if tr.prev ~= "NORMAL" then table.insert(embeds, buildEmbed("ended", tr.prev, tr.curr)) end
				if tr.curr ~= "NORMAL" then mentionContent, allowedMentions = buildMention(tr.curr); table.insert(embeds, buildEmbed("spawn", tr.prev, tr.curr)) end
			end
		end
		if #embeds == 0 then return end
		local body = HttpService:JSONEncode({ content = mentionContent, embeds = embeds, allowed_mentions = allowedMentions })
		task.spawn(function() local ok, res = httpPostJson(url, body); if not ok then warn("[biome webhook] post failed:", res) end end)
	end
	local testWebhookConn = player:GetAttributeChangedSignal(attrWebhookTestReq):Connect(function()
		if player:GetAttribute(attrSession) ~= bridgeSession then return end
		local req = tonumber(player:GetAttribute(attrWebhookTestReq)) or 0
		if req ~= lastTestSeen then lastTestSeen = req; flushTransitions({ { kind = "test", prev = "NORMAL", curr = normalizeBiomeName(player:GetAttribute(attrBiomeCurrent)) or "WINDY" } }, true) end
	end)
	while player.Parent and player:GetAttribute(attrSession) == bridgeSession do
		pcall(function()
			if player:GetAttribute(attrBiomeScanEnabled) ~= false then
				local curr = scanUiBiome()
				if curr and KNOWN_BIOMES[curr] then
					if curr ~= normalizeBiomeName(player:GetAttribute(attrBiomeCurrent)) then
						player:SetAttribute(attrBiomeCurrent, curr)
						player:SetAttribute(attrBiomeSeq, (tonumber(player:GetAttribute(attrBiomeSeq)) or 0) + 1)
					end
					if curr ~= "GLITCHED" then glitchedLatched = false end
					if lastBiomeState == nil then lastBiomeState = curr; recordBiomeEncounter(curr); if curr == "GLITCHED" then glitchedLatched = true end
					elseif pendingTransition then
						local nextPrev, nextCurr = pendingTransition.prev, curr; pendingTransition = nil; lastBiomeState = nextCurr
						if not (nextCurr == "GLITCHED" and glitchedLatched) then
							local trKind = (nextCurr ~= nextPrev) and "merged" or "single"
							if nextCurr ~= nextPrev then recordBiomeEncounter(nextCurr) end
							if nextCurr == "GLITCHED" then glitchedLatched = true end
							if nextCurr ~= lastNotifiedBiome or trKind == "merged" then lastNotifiedBiome = nextCurr; flushTransitions({ { kind = trKind, prev = nextPrev, curr = nextCurr } }, false) end
						end
					elseif curr ~= lastBiomeState then
						if curr == "GLITCHED" and glitchedLatched then lastBiomeState = curr else pendingTransition = { prev = lastBiomeState, curr = curr } end
					end
				end
			end
		end)
		task.wait(math.max(0.5, math.clamp(tonumber(player:GetAttribute(attrBiomeScanInterval)) or 3, 1, 10) / 2))
	end
	pcall(function() testWebhookConn:Disconnect() end)
end)

-- Standalone Merchant Detector
do
	local merchantEnv = getEnv(); local merchantSessionId = HttpService:GenerateGUID(false)
	merchantEnv.__MerchantDetectorSession = merchantSessionId; player:SetAttribute("__MerchantDetectorSession", merchantSessionId)
	task.spawn(function()
		local function isAlive() return player.Parent ~= nil and merchantEnv.__MerchantDetectorSession == merchantSessionId and player:GetAttribute("__MerchantDetectorSession") == merchantSessionId end
		local function stripRichText(raw: string): string
			local s = tostring(raw or ""):gsub("<[^>]->", ""):gsub("&lt;", "<"):gsub("&gt;", ">"):gsub("&amp;", "&"):gsub("&quot;", '"')
			return s:match("^%s*(.-)%s*$") or ""
		end
		local merchantConn = TextChatService.MessageReceived:Connect(function(msg)
			if not isAlive() or player:GetAttribute(attrMerchantDetectEnabled) == false then return end
			local ch = msg.TextChannel; if ch and not MERCHANT_CHANNELS[tostring(ch.Name or "")] and not tostring(ch.Name or ""):find("RBXGeneral", 1, true) then return end
			local text = stripRichText(tostring(msg.PrefixText or "") .. " " .. tostring(msg.Text or ""))
			local low = text:lower(); if low == "" or low:find("has found", 1, true) or not low:match("%f[%a]merchant%f[^%a]") then return end
			local tag = nil
			for _, kw in ipairs(MERCHANT_KEYWORDS) do if low:match("%f[%a]" .. kw .. "%f[^%a]") then tag = kw:upper(); break end end
			if not tag then return end
			recordMerchantEncounter(tag)
			local url = getWebhookUrlTrimmed(); if url == "" then return end
			local pMap, rMap = decodeMerchantPingMap(player:GetAttribute(attrMerchantPingJson)), decodeMerchantRoleMap(player:GetAttribute(attrMerchantRoleMapJson))
			local mode, roleId = normalizePingMode(pMap[tag]), tostring(rMap[tag] or ""):gsub("%D", "")
			local mentionContent = mode == "Everyone" and "@everyone" or (mode == "Role" and roleId ~= "" and string.format("<@&%s>", roleId) or "")
			local fields = { { name = "Merchant", value = tag, inline = true }, { name = "Seen (Session / All-Time)", value = string.format("%d / %d", sessionStats.merchantCounts[tag] or 0, persistentStats.merchantCounts[tag] or 0), inline = true }, { name = "Session Time", value = formatSessionTime(), inline = true } }
			local ps = tostring(player:GetAttribute(attrPrivateServerLink) or ""):gsub("^%s+", ""):gsub("%s+$", ""); if ps ~= "" then table.insert(fields, { name = "Private Server", value = ps, inline = false }) end
			local embed = { title = "Merchant Detected", description = "> # " .. tag .. "\n" .. text, color = MERCHANT_COLORS[tag] or MERCHANT_DEFAULT_COLOR, fields = fields, timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ") }
			local thumb = tostring(MERCHANT_THUMBNAILS[tag] or MERCHANT_DEFAULT_THUMBNAIL or ""):gsub("^%s+", ""):gsub("%s+$", ""); if thumb ~= "" then embed.thumbnail = { url = thumb } end
			task.spawn(function() httpPostJson(url, HttpService:JSONEncode({ content = mentionContent, embeds = { embed }, allowed_mentions = { parse = {} } })) end)
		end)
		while isAlive() do task.wait(1) end
		pcall(function() merchantConn:Disconnect() end)
	end)
end

-- Branch D: Auto BR / SC Controller (No Keyboard Popup + Clean Minigame Guard)
task.spawn(function()
	local ITEM_CONFIG = {
		openInventoryDelaySec = 0.55, tabSwitchDelaySec = 0.45, searchDebounceSec = 0.75,
		scrollDelaySec = 0.25, selectFocusDelaySec = 0.35, afterSelectDelaySec = 0.55,
		amountFocusDelaySec = 0.35, closeInventoryDelaySec = 0.6, checkDelaySec = 3, lockTimeoutSec = 25,
	}
	local lastCycleUse, firstBootPending = -999999, true
	local lastTestReqSeen = tonumber(player:GetAttribute(attrItemTestReq)) or 0

	local function getCurrentBiomeSafe(): string return normalizeBiomeName(player:GetAttribute(attrBiomeCurrent)) or "NORMAL" end
	local function isProtectedBiome(biomeName: string): boolean return decodeProtectedBiomes(player:GetAttribute(attrItemProtectedBiomesJson))[biomeName] == true end

	local function canRunItemCycleNow(): (boolean, string)
		if player:GetAttribute(attrSelling) == true then return false, "Selling" end
		local lastAct = tostring(player:GetAttribute(attrLastActivity) or "")
		if lastAct:find("^Selling") then return false, lastAct end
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
			local search = items and items:FindFirstChild("Search")
			local content = search and search:FindFirstChild("Content")
			if content and content:IsA("TextBox") and content:IsFocused() then content:ReleaseFocus(false) end
			local useHolder = inv and inv:FindFirstChild("Index") and inv.Index:FindFirstChild("ItemIndex") and inv.Index.ItemIndex:FindFirstChild("UseHolder")
			local useAmount = useHolder and useHolder:FindFirstChild("UseAmount")
			if useAmount and useAmount:IsA("TextBox") and useAmount:IsFocused() then useAmount:ReleaseFocus(false) end
		end)
		pcall(function() GuiService.SelectedObject = nil end)
	end

	local function setTextBoxValueNoKeyboard(box: Instance?, text: string)
		if not box then return end
		pcall(function()
			if box:IsA("TextBox") then
				box.Text = text
				if box:IsFocused() then box:ReleaseFocus(false) end
			elseif box:IsA("TextLabel") then
				box.Text = text
			end
		end)
	end

	local function getInventoryUi()
		local pGui = player:FindFirstChildOfClass("PlayerGui")
		local main = pGui and pGui:FindFirstChild("MainInterface")
		return main and main:FindFirstChild("Inventory") or nil
	end
	local function setInventoryVisible(visible: boolean)
		local inv = getInventoryUi(); if not inv then return end
		pcall(function() (inv :: any).Visible = visible end)
		if not visible then dismissKeyboardQuietly() end
	end
	local function getItemsUi() local inv = getInventoryUi(); return inv and inv:FindFirstChild("Items") or nil end
	local function getUseHolder()
		local inv = getInventoryUi()
		local useHolder = inv and inv:FindFirstChild("Index") and inv.Index:FindFirstChild("ItemIndex") and inv.Index.ItemIndex:FindFirstChild("UseHolder")
		if not useHolder then return nil, nil, nil end
		return useHolder, useHolder:FindFirstChild("UseAmount"), useHolder:FindFirstChild("UseButton")
	end
	local function resolveGuiButton(inst: Instance?): GuiObject?
		if not inst then return nil end
		if inst:IsA("GuiButton") then return inst end
		local btn = inst:FindFirstChild("Button"); if btn and btn:IsA("GuiObject") then return btn end
		local anyBtn = inst:FindFirstChildWhichIsA("GuiButton", true); if anyBtn then return anyBtn end
		return inst:IsA("GuiObject") and inst or nil
	end
	local function scrollToItem(scroll: ScrollingFrame, target: GuiObject)
		local targetY = (target.AbsolutePosition.Y - scroll.AbsolutePosition.Y) + scroll.CanvasPosition.Y
		scroll.CanvasPosition = Vector2.new(scroll.CanvasPosition.X, math.max(0, targetY - (scroll.AbsoluteSize.Y * 0.5) + (target.AbsoluteSize.Y * 0.5)))
	end
	local function triggerGuiObject(target: Instance?): boolean
		local guiObj = resolveGuiButton(target); if not guiObj or not guiObj.Parent then return false end
		local scroll = guiObj:FindFirstAncestorOfClass("ScrollingFrame")
		if scroll then scrollToItem(scroll, guiObj); task.wait(ITEM_CONFIG.scrollDelaySec) end
		task.wait(ITEM_CONFIG.selectFocusDelaySec)
		local g = getEnv()
		if type(g.getconnections) == "function" then
			for _, sigName in ipairs({ "MouseButton1Click", "Activated" }) do
				local okSig, sig = pcall(function() return (guiObj :: any)[sigName] end)
				if okSig and sig then
					local okConn, conns = pcall(g.getconnections, sig)
					if okConn and type(conns) == "table" then
						local fired = false
						for _, c in ipairs(conns) do
							if type(c.Fire) == "function" then pcall(function() c:Fire() end); fired = true
							elseif type(c.Function) == "function" then pcall(c.Function); fired = true end
						end
						if fired then dismissKeyboardQuietly(); return true end
					end
				end
			end
		end
		if guiObj:IsA("TextButton") or guiObj:IsA("ImageButton") then
			local ok = pcall(function() (guiObj :: any):Activate() end)
			dismissKeyboardQuietly()
			return ok
		end
		dismissKeyboardQuietly()
		return true
	end
	local function matchItemName(inst: Instance, queryLower: string): boolean
		if inst.Name:lower():find(queryLower, 1, true) then return true end
		for _, d in ipairs(inst:GetDescendants()) do
			if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text:lower():find(queryLower, 1, true) then return true end
		end
		return false
	end
	local function findInventoryItem(itemName: string): Instance?
		local items = getItemsUi(); if not items then return nil end
		local itemsTab = items:FindFirstChild("ItemsTab"); if itemsTab then triggerGuiObject(itemsTab); task.wait(ITEM_CONFIG.tabSwitchDelaySec) end
		local content = items:FindFirstChild("Search") and items.Search:FindFirstChild("Content")
		if content then setTextBoxValueNoKeyboard(content, itemName); task.wait(ITEM_CONFIG.searchDebounceSec) end
		local scroll = items:FindFirstChild("ItemGrid") and items.ItemGrid:FindFirstChild("ItemGridScrollingFrame")
		if not scroll or not scroll:IsA("ScrollingFrame") then return nil end
		local queryLower = itemName:lower()
		for _, child in ipairs(scroll:GetDescendants()) do
			if (child:IsA("GuiObject") or child:IsA("Frame")) and matchItemName(child, queryLower) then return child end
		end
		return nil
	end
	local function confirmSelectedItemUse(amount: string?): boolean
		local useHolder, useAmount, useButton = getUseHolder()
		if not useHolder or not useButton or not useButton:IsA("GuiObject") then return false end
		setTextBoxValueNoKeyboard(useAmount, tostring(amount or "1"))
		task.wait(ITEM_CONFIG.amountFocusDelaySec)
		local ok = triggerGuiObject(useButton)
		dismissKeyboardQuietly()
		return ok
	end
	local function useItemInOpenInventory(itemName: string, amount: string?): boolean
		local matched = findInventoryItem(itemName); if not matched then return false end
		triggerGuiObject(matched:FindFirstChild("Button") or matched)
		task.wait(ITEM_CONFIG.afterSelectDelaySec)
		return confirmSelectedItemUse(amount or "1")
	end

	local function runBrScCycle(forceTest: boolean?)
		local brEnabled, scEnabled = player:GetAttribute(attrItemBrEnabled) == true, player:GetAttribute(attrItemScEnabled) == true
		if not brEnabled and not scEnabled then setLabelSafe(itemStatusLabel, "Status: Idle (BR & SC OFF)"); return end
		local okWindow, reason = canRunItemCycleNow()
		if not okWindow then setLabelSafe(itemStatusLabel, "Status: Waiting (" .. reason .. ")"); return end
		local startBiome = getCurrentBiomeSafe()
		if not forceTest and isProtectedBiome(startBiome) then
			lastCycleUse = os.clock(); setLabelSafe(itemStatusLabel, "Status: Skipped (Protected Biome: " .. startBiome .. ")"); return
		end

		player:SetAttribute(attrItemBusy, true)
		local releaseTask = task.delay(ITEM_CONFIG.lockTimeoutSec, function() player:SetAttribute(attrItemBusy, false); setInventoryVisible(false) end)
		setInventoryVisible(true); task.wait(ITEM_CONFIG.openInventoryDelaySec)

		local amount = tostring(player:GetAttribute(attrItemAmount) or "1")
		local betweenSec = math.clamp(tonumber(player:GetAttribute(attrItemBetweenSec)) or 2.5, 2, 10)
		local usedAny, usedBr, stoppedByBiome = false, false, false

		if brEnabled then
			local okPre, preReason = canRunItemCycleNow()
			if not okPre then stoppedByBiome = true; setLabelSafe(itemStatusLabel, "Status: Aborted BR (" .. preReason .. ")")
			else
				setLabelSafe(itemStatusLabel, "Status: Using Biome Randomizer...")
				if useItemInOpenInventory("Biome Randomizer", amount) then usedBr, usedAny = true, true end
				local afterBrBiome = getCurrentBiomeSafe()
				if not forceTest and isProtectedBiome(afterBrBiome) then stoppedByBiome = true; setLabelSafe(itemStatusLabel, "Status: Done Early (Biome: " .. afterBrBiome .. ")") end
			end
		end

		if scEnabled and not stoppedByBiome then
			local okMid, midReason = canRunItemCycleNow()
			if not okMid then setLabelSafe(itemStatusLabel, "Status: Aborted SC (" .. midReason .. ")")
			else
				if usedBr then task.wait(betweenSec) end
				if canRunItemCycleNow() then
					setLabelSafe(itemStatusLabel, "Status: Using Strange Controller...")
					if useItemInOpenInventory("Strange Controller", amount) then usedAny = true end
					local afterScBiome = getCurrentBiomeSafe()
					if not forceTest and isProtectedBiome(afterScBiome) then setLabelSafe(itemStatusLabel, "Status: Done Early (Biome: " .. afterScBiome .. ")") end
				end
			end
		end

		task.wait(ITEM_CONFIG.closeInventoryDelaySec)
		setInventoryVisible(false)
		pcall(task.cancel, releaseTask)
		player:SetAttribute(attrItemBusy, false)

		if usedAny or stoppedByBiome then
			lastCycleUse = os.clock()
			if not stoppedByBiome then setLabelSafe(itemStatusLabel, "Status: Cycle Done (Biome: " .. getCurrentBiomeSafe() .. ")") end
		else
			setLabelSafe(itemStatusLabel, "Status: No Item Used")
		end
	end

	while player.Parent and player:GetAttribute(attrSession) == bridgeSession do
		task.wait(ITEM_CONFIG.checkDelaySec)
		if player:GetAttribute(attrItemBusy) == true then continue end
		local testReq = tonumber(player:GetAttribute(attrItemTestReq)) or 0
		if testReq ~= lastTestReqSeen then lastTestReqSeen = testReq; runBrScCycle(true); continue end
		local brEnabled, scEnabled = player:GetAttribute(attrItemBrEnabled) == true, player:GetAttribute(attrItemScEnabled) == true
		if not brEnabled and not scEnabled then continue end
		local okWindow, reason = canRunItemCycleNow()
		if not okWindow then setLabelSafe(itemStatusLabel, "Status: Waiting (" .. reason .. ")"); continue end
		local cycleSec = math.clamp(tonumber(player:GetAttribute(attrItemCycleSec)) or 300, 10, 86400)
		if firstBootPending then firstBootPending = false; runBrScCycle(false)
		elseif (os.clock() - lastCycleUse) >= cycleSec then runBrScCycle(false) end
	end
end)

-- Branch B: Host VIM Bridge + Exit Stats
local hostVimInput = createVimReelInput()
local lastPulseSeen, bridgeStop, exitStatsSent = 0, false, false
local function sendExitStatsOnce()
	if exitStatsSent then return end; exitStatsSent = true
	flushRunningTime(true); postStatsWebhook("Session Ended (Player Leaving)", true)
end
local playerRemovingConn = Players.PlayerRemoving:Connect(function(plr) if plr == player then bridgeStop = true; sendExitStatsOnce() end end)

task.spawn(function()
	local sent = 0
	while not bridgeStop and player.Parent and player:GetAttribute(attrSession) == bridgeSession do
		local isSellingBridge = player:GetAttribute(attrSelling) == true
		local isActiveBridge = player:GetAttribute(attrActive) == true and player:GetAttribute(attrEnabled) == true
		if isActiveBridge and not isSellingBridge then
			local pulse = tonumber(player:GetAttribute(attrPulse)) or 0
			if pulse ~= lastPulseSeen then
				lastPulseSeen = pulse
				if hostVimInput(tonumber(player:GetAttribute(attrHold)) or 0.035, tonumber(player:GetAttribute(attrClickX)) or -1, tonumber(player:GetAttribute(attrClickY)) or -1) then sent += 1 end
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
	if rayfieldWindow and type(Rayfield) == "table" and type(Rayfield.Destroy) == "function" then pcall(function() Rayfield:Destroy() end) end
	print("[host vim] exited | sent:", sent)
end)

-- Branch C: AutoFish Actor Worker
task.spawn(function()
	local aStart = os.clock()
	local actor, err = findActor("ClientHandlers")
	while not actor and player.Parent and player:GetAttribute(attrSession) == bridgeSession do
		task.wait(0.4); actor, err = findActor("ClientHandlers")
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
		local player = Players.LocalPlayer; if not player then return end

		local attrSession, attrEnabled, attrPulse, attrHold, attrActive = "__FishBridgeSession", "__FishBridgeEnabled", "__FishBridgePulse", "__FishBridgeHold", "__FishBridgeActive"
		local attrClickX, attrClickY, attrSelling, attrItemBusy = "__FishBridgeClickX", "__FishBridgeClickY", "__FishBridgeSelling", "__FishItemBusy"
		local attrAutoExec, attrAutoSell, attrBagMaxLimit, attrQueueSync = "__FishAutoExecEnabled", "__FishAutoSellEnabled", "__FishBagMaxLimit", "__FishQueueSync"
		local attrScanReq, attrScanSeq, attrScanOk, attrScanSpotId = "__FishScanNearestReq", "__FishScanResultSeq", "__FishScanResultOk", "__FishScanResultSpotId"
		local attrScanX, attrScanY, attrScanZ, attrScanMsg = "__FishScanResultX", "__FishScanResultY", "__FishScanResultZ", "__FishScanResultMsg"
		local attrSavedSpots, attrSelectedSpot, attrForceSellReq = "__FishSavedSpotsJson", "__FishSelectedSpot", "__FishForceSellReq"
		local attrBagStatus, attrCatchStats, attrLastActivity = "__FishBagStatusText", "__FishCatchStatsText", "__FishLastActivityText"
		local attrTotalCaught, attrTotalFail, attrStatsSyncSeq = "__FishTotalCaught", "__FishTotalFail", "__FishStatsSyncSeq"
		local attrSellEventSeq, attrSellEventJson = "__FishSellEventSeq", "__FishSellEventJson"
		local sessionKey, AUTO_SPOT_LABEL = "__OvernightAutoFish", "Auto (Saved First)"

		local bridgeSession = player:GetAttribute(attrSession)
		if type(bridgeSession) ~= "string" or bridgeSession == "" then bridgeSession = HttpService:GenerateGUID(false); player:SetAttribute(attrSession, bridgeSession) end
		local session = HttpService:GenerateGUID(false); player:SetAttribute(sessionKey, session); task.wait(0.1)

		local okVim, vim = pcall(function() return game:GetService("VirtualInputManager") end)
		local hasActorVim = okVim and vim ~= nil

		local config = {
			arriveDistance = 5, spotLeashDistance = 10, spotScanRadius = 20, savedSpotMatchRadius = 35,
			repathInterval = 0.18, stuckTime = 1.0, resultDismissDelay = 2.0, betweenCasts = 0.4,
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

		local function roundCoordActor(n: any): number? local num = tonumber(n); if not num or num ~= num or num == math.huge or num == -math.huge then return nil end; return math.floor(num * 100 + 0.5) / 100 end
		local function parsePosKeyActor(raw: any): (number?, number?, number?)
			if type(raw) ~= "string" or raw:match("^%s*table:%s*0x[%x]+") then return nil, nil, nil end
			local sx, sy, sz = raw:match("^%s*([%-+%d%.]+)%s*,%s*([%-+%d%.]+)%s*,%s*([%-+%d%.]+)%s*$")
			local x, y, z = roundCoordActor(sx), roundCoordActor(sy), roundCoordActor(sz)
			return (x and y and z) and x or nil, y, z
		end
		local function decodeSavedSpots(raw: any)
			if type(raw) ~= "string" or raw == "" then return {} end
			local ok, decoded = pcall(function() return HttpService:JSONDecode(raw) end); if not ok or type(decoded) ~= "table" then return {} end
			local out = {}
			for _, item in ipairs(decoded) do
				local x, y, z = nil, nil, nil
				if type(item) == "string" then x, y, z = parsePosKeyActor(item)
				elseif type(item) == "table" then x, y, z = roundCoordActor(item.x), roundCoordActor(item.y), roundCoordActor(item.z); if not x or not y or not z then x, y, z = parsePosKeyActor(item.key) end end
				if x and y and z then table.insert(out, { key = string.format("%.2f,%.2f,%.2f", x, y, z), x = x, y = y, z = z }) end
			end
			return out
		end

		local function syncConfigFromBridge()
			config.autoExecuteEnabled = player:GetAttribute(attrAutoExec) ~= false
			config.autoSellEnabled = player:GetAttribute(attrAutoSell) == true
			config.bagMaxLimit = math.max(0, math.floor(tonumber(player:GetAttribute(attrBagMaxLimit)) or 0))
		end
		local queueSeq = 0
		local function syncQueueOnTeleport() player:SetAttribute(attrAutoExec, config.autoExecuteEnabled == true); queueSeq += 1; player:SetAttribute(attrQueueSync, queueSeq) end
		syncQueueOnTeleport()

		local sellEventSeq = tonumber(player:GetAttribute(attrSellEventSeq)) or 0
		local function emitSellEvent(stage: string, reason: string, beforeCount: number, afterCount: number, capacity: number)
			sellEventSeq += 1
			player:SetAttribute(attrSellEventJson, HttpService:JSONEncode({ stage = stage, reason = reason, beforeCount = beforeCount, afterCount = afterCount, capacity = capacity }))
			player:SetAttribute(attrSellEventSeq, sellEventSeq)
		end
		local statsSyncSeq = tonumber(player:GetAttribute(attrStatsSyncSeq)) or 0
		local function pushStatsToHost(totalCaught: number, totalFail: number)
			player:SetAttribute(attrTotalCaught, totalCaught); player:SetAttribute(attrTotalFail, totalFail)
			statsSyncSeq += 1; player:SetAttribute(attrStatsSyncSeq, statsSyncSeq)
		end

		local isSelling, lastSellAttempt, sellFailedStreak = false, 0, 0
		local connections, cleanups = {}, {}
		local function isEnabled() return player:GetAttribute(attrEnabled) ~= false end
		local function running() return isEnabled() and player:GetAttribute(sessionKey) == session and player:GetAttribute(attrSession) == bridgeSession end
		local function isItemBusy() return player:GetAttribute(attrItemBusy) == true end
		local function setMiniActive(state: boolean)
			local active = (state == true) and (not isSelling) and isEnabled()
			player:SetAttribute(attrActive, active)
		end
		local function setSellingState(state: boolean)
			isSelling = state == true; player:SetAttribute(attrSelling, isSelling)
			if isSelling then setMiniActive(false); player:SetAttribute(attrLastActivity, "Selling") end
		end
		local function track(conn) table.insert(connections, conn); return conn end
		local function onCleanup(fn) table.insert(cleanups, fn) end
		local function cleanupAll()
			setSellingState(false); setMiniActive(false); player:SetAttribute(attrEnabled, false); player:SetAttribute(attrLastActivity, "Paused")
			for _, conn in ipairs(connections) do pcall(function() conn:Disconnect() end) end; table.clear(connections)
			for _, fn in ipairs(cleanups) do pcall(fn) end; table.clear(cleanups)
		end

		track(player:GetAttributeChangedSignal(attrEnabled):Connect(function()
			if not isEnabled() then setMiniActive(false); player:SetAttribute(attrLastActivity, "Paused") end
		end))
		track(player:GetAttributeChangedSignal(attrAutoSell):Connect(syncConfigFromBridge))
		track(player:GetAttributeChangedSignal(attrBagMaxLimit):Connect(syncConfigFromBridge))
		track(player:GetAttributeChangedSignal(attrAutoExec):Connect(function() syncConfigFromBridge(); syncQueueOnTeleport() end))

		local forceSellPending = false; local lastForceSellSeen = tonumber(player:GetAttribute(attrForceSellReq)) or 0
		track(player:GetAttributeChangedSignal(attrForceSellReq):Connect(function()
			local req = tonumber(player:GetAttribute(attrForceSellReq)) or 0; if req ~= lastForceSellSeen then lastForceSellSeen = req; forceSellPending = true end
		end))

		local function waitChildNoTimeout(parent: Instance?, childName: string)
			if not parent then return nil end
			local inst = parent:FindFirstChild(childName); if not inst then inst = parent:WaitForChild(childName) end; return inst
		end
		local function safeRequire(m: Instance?) if not m then return nil end; local ok, r = pcall(require, m); return ok and r or nil end

		local SimplePath
		do
			local okSrc, src = pcall(function() return game:HttpGet("https://raw.githubusercontent.com/ahmicy/simplepath/main/src/SimplePath.lua") end)
			if okSrc and type(src) == "string" then local ld = loadstring(src); if type(ld) == "function" then local okM, m = pcall(ld); if okM and type(m) == "table" then SimplePath = m end end end
		end
		if not SimplePath then return end

		local modulesFolder = waitChildNoTimeout(ReplicatedStorage, "Modules")
		local uiFolder = waitChildNoTimeout(modulesFolder, "UI")
		local packetsFolder = waitChildNoTimeout(ReplicatedStorage, "Packets")
		local Fishing = safeRequire(waitChildNoTimeout(packetsFolder, "Fishing"))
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
		if not (Fishing and FishUI and fishingPoints) then return end

		local function getCharacter()
			local character = player.Character; if not character or not character.Parent then character = player.CharacterAdded:Wait() end
			local humanoid = character:WaitForChild("Humanoid") :: Humanoid; local root = character:WaitForChild("HumanoidRootPart") :: BasePart
			character.PrimaryPart = root; return character, humanoid, root
		end
		local function getBagStats()
			local count, capacity = 0, 0
			if FishingInventoryUI and FishingInventoryUI.Store then count = tonumber(FishingInventoryUI.Store.Fishes) or 0; capacity = tonumber(FishingInventoryUI.Store.MaxCapacity) or 0 end
			player:SetAttribute(attrBagStatus, tostring(count) .. "/" .. tostring(capacity)); return count, capacity
		end
		local function findShopPromptAndPos()
			local prompt = (shopPrompt and shopPrompt:IsA("ProximityPrompt")) and shopPrompt or nil
			local targetPos = shopNpc and (shopNpc:IsA("Model") and shopNpc:GetPivot().Position or (shopNpc:IsA("BasePart") and shopNpc.Position or nil)) or nil
			return prompt, targetPos, config.sellArriveDistance
		end

		local function createPathController()
			local path, pathCharacter = nil, nil
			local function stopPath(cp) local t = cp or path; if t and t.Status == SimplePath.StatusType.Active then pcall(function() t:Stop() end) end end
			local function walkTo(goal: Vector3, distance: number, invalid: (() -> boolean)?)
				local character, humanoid, root = getCharacter()
				if pathCharacter ~= character then pathCharacter = character; path = SimplePath.new(character, { AgentRadius = 2, AgentHeight = 5, AgentCanJump = true, AgentCanClimb = true, WaypointSpacing = 4 }) end
				while running() do
					if invalid and invalid() then stopPath(path); return false, "invalid" end
					if (root.Position - goal).Magnitude <= distance then stopPath(path); return true, "arrived" end
					pcall(function() path:Run(goal) end); task.wait(config.repathInterval)
				end
				stopPath(path); return false, "stopped"
			end
			return { walkTo = walkTo, stop = stopPath, destroy = function() stopPath(nil) end }
		end

		local FishAdapter = {}
		function FishAdapter.read(ui)
			if not ui then return {} end
			local ok, snap = pcall(function()
				return { visible = ui.visible == true, isFishing = ui.isFishing == true, isMinigameMode = ui.isMinigameMode == true, isMinigameStarted = ui.isMinigameStarted == true, isResultMode = ui.isResultMode == true, rewardType = ui.rewardType, successPosition = tonumber(ui.successPosition) or 0.5, successWidth = tonumber(ui.successWidth) or 0.1, fishProgress = tonumber(ui.fishProgress) or 0 }
			end)
			return ok and snap or {}
		end

		local pulseCounter = 0
		local function triggerHostClickAt(x: number, y: number, holdSec: number?)
			player:SetAttribute(attrHold, holdSec or 0.04); player:SetAttribute(attrClickX, math.floor(x)); player:SetAttribute(attrClickY, math.floor(y))
			pulseCounter += 1; player:SetAttribute(attrPulse, pulseCounter)
		end
		local function normalizeUiText(str: string?): string return type(str) == "string" and (str:gsub("[%[%]]", ""):gsub("%s+", " "):lower():match("^%s*(.-)%s*$") or "") or "" end
		local function getButtonLabelText(btn: Instance): string
			local parts = {}; for _, d in ipairs(btn:GetDescendants()) do if d:IsA("TextLabel") or d:IsA("TextButton") then local t = normalizeUiText(d.Text); if t ~= "" then table.insert(parts, t) end end end
			return table.concat(parts, " ")
		end
		local function focusAndPress(btn: GuiObject?): boolean
			if not btn or not btn.Parent then return false end
			pcall(function() GuiService.SelectedObject = btn end); task.wait(config.sellStepDelay)
			if hasActorVim then pcall(function() vim:SendKeyEvent(true, Enum.KeyCode.Return, false, game) end); task.wait(0.05); pcall(function() vim:SendKeyEvent(false, Enum.KeyCode.Return, false, game) end) end
			return true
		end
		local function dismissResultIfStuck()
			if not FishAdapter.read(FishUI).isResultMode then return true end
			task.wait(config.resultDismissDelay); if type(FishUI) == "table" then pcall(function() FishUI.isResultMode = false end) end
			return not FishAdapter.read(FishUI).isResultMode
		end

		local pathCtrl = createPathController()
		onCleanup(pathCtrl.destroy)

		local function runMinigame(ui)
			setMiniActive(false)
			local rng = Random.new()
			local dropCheckAt = os.clock() + 3
			while running() do
				local snap = FishAdapter.read(ui)
				if snap.isResultMode then setMiniActive(false); return "result" end
				if snap.isMinigameMode and snap.isMinigameStarted then break end
				if not snap.isFishing and os.clock() >= dropCheckAt then setMiniActive(false); return "cast_dropped" end
				task.wait(0.05)
			end
			while running() and not isSelling do
				local snap = FishAdapter.read(ui)
				if snap.isResultMode or not snap.isMinigameMode then break end
				if not snap.isMinigameStarted then setMiniActive(false); task.wait(0.03); continue end
				player:SetAttribute(attrLastActivity, "In Minigame")
				local width = math.max(snap.successWidth, 0.05)
				local leftTarget = math.clamp(snap.successPosition + (width * config.leftBias), 0, 1)
				if snap.fishProgress >= (leftTarget + config.leftStopLead) then
					setMiniActive(false); task.wait(rng:NextNumber(config.stopHoldMin, config.stopHoldMax)); continue
				end
				setMiniActive(true)
				local cam = workspace.CurrentCamera; local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
				local x, y = math.max(0, math.floor(vp.X - config.reelClickEdgeMargin)), math.max(0, math.floor(vp.Y - config.reelClickEdgeMargin))
				if hasActorVim then
					pcall(function() vim:SendMouseButtonEvent(x, y, Enum.UserInputType.MouseButton1.Value, true, game, 1) end); task.wait(config.holdSec)
					pcall(function() vim:SendMouseButtonEvent(x, y, Enum.UserInputType.MouseButton1.Value, false, game, 1) end)
				else
					triggerHostClickAt(x, y, config.holdSec)
				end
				task.wait(rng:NextNumber(config.minTapDelay, config.maxTapDelay))
			end
			setMiniActive(false)
			player:SetAttribute(attrLastActivity, "Idle")
			return "completed"
		end

		local function runSellAllCycle(reason: string?)
			local startCount, startCap = getBagStats()
			setSellingState(true); lastSellAttempt = os.clock(); pathCtrl.stop()
			emitSellEvent("started", reason or "auto", startCount, startCount, startCap)
			local _, _, root = getCharacter(); local prompt, shopPos, arriveRadius = findShopPromptAndPos()
			if shopPos and (root.Position - shopPos).Magnitude > arriveRadius then pathCtrl.walkTo(shopPos, math.max(2.5, arriveRadius - 1), function() return not running() end) end
			if prompt then pcall(function() if type(fireproximityprompt) == "function" then fireproximityprompt(prompt) end end) end
			task.wait(0.8)
			local store = FishingShopUI and FishingShopUI.Store
			local sellAllGui = store and store.SellAllButton
			if typeof(sellAllGui) == "Instance" and sellAllGui:IsA("GuiObject") then focusAndPress(sellAllGui) end
			pcall(function() if FishingShopUI and FishingShopUI.Window then FishingShopUI.Window.Visible = false end end)
			setSellingState(false)
			local endCount, endCap = getBagStats()
			emitSellEvent("completed", reason or "auto", startCount, endCount, endCap)
		end

		local scanResultSeq, lastScanReqSeen = tonumber(player:GetAttribute(attrScanSeq)) or 0, tonumber(player:GetAttribute(attrScanReq)) or 0
		track(player:GetAttributeChangedSignal(attrScanReq):Connect(function()
			local req = tonumber(player:GetAttribute(attrScanReq)) or 0; if req == lastScanReqSeen then return end; lastScanReqSeen = req
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?; scanResultSeq += 1
			if not root then player:SetAttribute(attrScanOk, false); player:SetAttribute(attrScanSeq, scanResultSeq); return end
			local closest, dist = nil, math.huge
			for _, spot in ipairs(fishingPoints:GetChildren()) do if spot:IsA("Model") then local d = (root.Position - spot:GetPivot().Position).Magnitude; if d <= config.spotScanRadius and d < dist then closest, dist = spot, d end end
			if not closest then player:SetAttribute(attrScanOk, false); player:SetAttribute(attrScanSeq, scanResultSeq); return end
			local p = closest:GetPivot().Position
			player:SetAttribute(attrScanOk, true); player:SetAttribute(attrScanX, roundCoordActor(p.X) or 0); player:SetAttribute(attrScanY, roundCoordActor(p.Y) or 0); player:SetAttribute(attrScanZ, roundCoordActor(p.Z) or 0); player:SetAttribute(attrScanSeq, scanResultSeq)
		end))

		local catches, failures, totalCaught, totalFail = 0, 0, tonumber(player:GetAttribute(attrTotalCaught)) or 0, tonumber(player:GetAttribute(attrTotalFail)) or 0
		while player:GetAttribute(sessionKey) == session and player:GetAttribute(attrSession) == bridgeSession do
			if not isEnabled() then setMiniActive(false); player:SetAttribute(attrLastActivity, "Paused"); task.wait(0.25); continue end
			syncConfigFromBridge()
			local count, gameCap = getBagStats()
			local cap = config.bagMaxLimit > 0 and (gameCap > 0 and math.min(config.bagMaxLimit, gameCap) or config.bagMaxLimit) or gameCap
			if (config.failSafeFullSell and gameCap > 0 and count >= gameCap) or (config.autoSellEnabled and cap > 0 and count >= cap) or forceSellPending then
				forceSellPending = false; pcall(runSellAllCycle, "auto"); task.wait(0.25); continue
			end
			local _, _, root = getCharacter()
			local spots = decodeSavedSpots(player:GetAttribute(attrSavedSpots))
			local chosenSpot = tostring(player:GetAttribute(attrSelectedSpot) or AUTO_SPOT_LABEL)
			local targetPos = nil
			if chosenSpot ~= AUTO_SPOT_LABEL then local sx, sy, sz = parsePosKeyActor(chosenSpot); if sx and sy and sz then targetPos = Vector3.new(sx, sy, sz) end
			elseif #spots > 0 then targetPos = Vector3.new(spots[1].x, spots[1].y, spots[1].z) end
			if targetPos and (root.Position - targetPos).Magnitude > config.spotLeashDistance then
				player:SetAttribute(attrLastActivity, "Walking to Spot")
				pathCtrl.walkTo(targetPos, config.arriveDistance, function() return not running() or forceSellPending end)
				continue
			end
			local preSnap = FishAdapter.read(FishUI)
			if preSnap.isResultMode then dismissResultIfStuck(); task.wait(config.betweenCasts); continue end
			if preSnap.isFishing or preSnap.isMinigameMode then task.wait(0.35); continue end
			while running() and isItemBusy() and not isSelling do player:SetAttribute(attrLastActivity, "Waiting Item"); task.wait(0.25) end
			if not running() or isSelling then continue end

			player:SetAttribute(attrLastActivity, "Waiting Minigame")
			pcall(function() Fishing.start.send(nil) end)
			local status = runMinigame(FishUI)
			setMiniActive(false)
			if status == "result" then
				if FishAdapter.read(FishUI).rewardType == "Fish" then catches += 1; totalCaught += 1 else failures += 1; totalFail += 1 end
				player:SetAttribute(attrCatchStats, string.format("Caught: %d | Fail: %d", catches, failures))
				pushStatsToHost(totalCaught, totalFail); dismissResultIfStuck()
			end
			task.wait(config.betweenCasts)
		end
		cleanupAll()
	]==])
end)
