local TARGET_URL = "https://raw.githubusercontent.com/OlOlOlBAKA/Utilities/refs/heads/main/TestingFishing.lua"

local ScriptContext = game:GetService("ScriptContext")
local LogService = game:GetService("LogService")

local function extractLineFromTrace(msg: string, trace: string?): string
	local line = tostring(msg or ""):match(":(%d+):")
	if line then
		return line
	end
	if type(trace) == "string" then
		line = trace:match(":(%d+):")
		if line then
			return line
		end
	end
	return "?"
end

local function logCrash(sourceTag: string, err: any, trace: string?)
	local errStr = tostring(err or "unknown error")
	local lineNum = extractLineFromTrace(errStr, trace)
	warn(string.format("[ERR:%s] line=%s | %s", sourceTag, lineNum, errStr))
	if type(trace) == "string" and trace ~= "" then
		warn("[TRACE]\n" .. trace)
	end
end

local errorConn = ScriptContext.Error:Connect(function(message, stackTrace, scriptRef)
	local srcName = scriptRef and scriptRef:GetFullName() or "executor/chunk"
	local lineNum = extractLineFromTrace(message, stackTrace)
	warn(string.format("[ScriptContext.Error] script=%s | line=%s | %s", srcName, lineNum, tostring(message)))
	if stackTrace and stackTrace ~= "" then
		warn("[ScriptContext.Trace]\n" .. tostring(stackTrace))
	end
end)

local logConn = LogService.MessageOut:Connect(function(message, messageType)
	if messageType == Enum.MessageType.MessageError then
		local lineNum = extractLineFromTrace(message, nil)
		warn(string.format("[LogService.Error] line=%s | %s", lineNum, tostring(message)))
	end
end)

task.delay(180, function()
	pcall(function() errorConn:Disconnect() end)
	pcall(function() logConn:Disconnect() end)
end)

local okFetch, sourceOrErr = pcall(function()
	return game:HttpGet(TARGET_URL, true)
end)
if not okFetch or type(sourceOrErr) ~= "string" or sourceOrErr == "" then
	logCrash("HttpGet", sourceOrErr, debug.traceback("", 2))
	return
end

local chunk, loadErr = loadstring(sourceOrErr, "@TestingFishing.lua")
if type(chunk) ~= "function" then
	logCrash("loadstring", loadErr, debug.traceback("", 2))
	return
end

local okRun = xpcall(chunk, function(err)
	logCrash("runtime", err, debug.traceback("", 2))
end)

if not okRun then
	warn("[Runner] TestingFishing.lua stopped due to error above")
end
