Msg( "// Plugin Logs 0.1           //\n" )

-- Reports the plugin's startup and the warnings and errors it hits to Tebex's
-- plugin logs service, as the Rust and DayZ plugins do. Identical events are
-- aggregated by signature (level + message + trace prefix) with a count, so a
-- recurring failure is sent as one entry rather than flooding the buffer.
-- Disable with "autoReportLogs": false in data/tebex/config.txt.

TebexPluginLogs = {}

TebexPluginLogs.url = "https://plugin-logs.tebex.io/events"
TebexPluginLogs.gameId = "gmod"
TebexPluginLogs.frameworkId = "GLua"

TebexPluginLogs.flushThreshold = 10
TebexPluginLogs.bufferMax = 500
TebexPluginLogs.minFlushSeconds = 30
TebexPluginLogs.defaultFlushSeconds = 120

TebexPluginLogs.events = {} -- signature -> event
TebexPluginLogs.order = {}  -- signatures, oldest first
TebexPluginLogs.startupSent = false

local function now()
    return os.date("!%Y-%m-%dT%H:%M:%SZ")
end

local function signature(level, message, trace)
    return level .. "|" .. string.sub(message, 1, 120) .. "|" .. string.sub(trace, 1, 200)
end

function TebexPluginLogs.enabled()
    return config ~= nil and config:get("autoReportLogs") == true
end

function TebexPluginLogs.flushSeconds()
    local seconds = tonumber(config and config:get("telemetryFlushSeconds")) or TebexPluginLogs.defaultFlushSeconds
    return math.max(seconds, TebexPluginLogs.minFlushSeconds)
end

function TebexPluginLogs.count()
    return #TebexPluginLogs.order
end

function TebexPluginLogs.clear()
    TebexPluginLogs.events = {}
    TebexPluginLogs.order = {}
end

local function insert(sig, ev)
    TebexPluginLogs.events[sig] = ev
    table.insert(TebexPluginLogs.order, sig)
    while #TebexPluginLogs.order > TebexPluginLogs.bufferMax do
        TebexPluginLogs.events[table.remove(TebexPluginLogs.order, 1)] = nil
    end
end

-- level is "INFO", "WARNING" or "ERROR" (the service rejects anything else).
-- metadata is an optional table of extra fields sent with the event.
function TebexPluginLogs.report(level, message, trace, metadata)
    if not TebexPluginLogs.enabled() then return end

    message = tostring(message or "")
    trace = tostring(trace or "")

    local sig = signature(level, message, trace)
    local stamp = now()
    local existing = TebexPluginLogs.events[sig]
    if existing then
        existing.count = existing.count + 1
        existing.lastSeen = stamp
        if metadata then existing.metadata = metadata end
    else
        insert(sig, {
            level = level,
            message = message,
            trace = trace,
            count = 1,
            firstSeen = stamp,
            lastSeen = stamp,
            metadata = metadata
        })
    end

    if TebexPluginLogs.count() >= TebexPluginLogs.flushThreshold then
        TebexPluginLogs.flush()
    end
end

-- Puts a batch that could not be delivered back in the buffer, merging it with
-- anything reported since.
function TebexPluginLogs.rebuffer(batch)
    if not TebexPluginLogs.enabled() then return end

    for _, ev in ipairs(batch) do
        local sig = signature(ev.level, ev.message, ev.trace)
        local existing = TebexPluginLogs.events[sig]
        if existing then
            existing.count = existing.count + ev.count
            if ev.firstSeen < existing.firstSeen then existing.firstSeen = ev.firstSeen end
        elseif TebexPluginLogs.count() < TebexPluginLogs.bufferMax then
            insert(sig, ev)
        end
    end
end

function TebexPluginLogs.buildPayload(batch)
    local serverId = ""
    if TebexInformation and TebexInformation.serverId and TebexInformation.serverId ~= 0 then
        serverId = tostring(TebexInformation.serverId)
    end

    local payload = {}
    for _, ev in ipairs(batch) do
        local metadata = {
            count = tostring(ev.count),
            first_seen = ev.firstSeen,
            last_seen = ev.lastSeen
        }
        if ev.metadata then
            for key, value in pairs(ev.metadata) do
                metadata[key] = tostring(value)
            end
        end

        table.insert(payload, {
            game_id = TebexPluginLogs.gameId,
            framework_id = TebexPluginLogs.frameworkId,
            framework_version = tostring(VERSIONSTR or VERSION or ""),
            runtime_version = jit and jit.version or _VERSION,
            plugin_version = Tebex.version,
            server_id = serverId,
            store_url = TebexInformation and TebexInformation.domain or "",
            event_level = ev.level,
            event_message = ev.message,
            trace = ev.trace,
            -- The service only accepts metadata as a string.
            metadata = util.TableToJSON(metadata)
        })
    end
    return payload
end

-- Sends everything buffered. Delivery failures are not reported as events
-- themselves, so a broken logs endpoint cannot feed its own buffer.
function TebexPluginLogs.flush()
    if TebexPluginLogs.count() == 0 then return end
    if not TebexPluginLogs.enabled() then
        TebexPluginLogs.clear()
        return
    end

    local batch = {}
    for _, sig in ipairs(TebexPluginLogs.order) do
        table.insert(batch, TebexPluginLogs.events[sig])
    end
    TebexPluginLogs.clear()

    local headers = { ["Accept"] = "application/json" }
    local secret = config:get("secret")
    if secret and secret ~= "" then
        headers["X-Tebex-Secret"] = secret
    end

    HTTP({
        url = TebexPluginLogs.url,
        method = "POST",
        type = "application/json",
        body = util.TableToJSON(TebexPluginLogs.buildPayload(batch)),
        headers = headers,
        timeout = 15,
        success = function(code)
            -- A 4xx other than 429 means the request itself was refused and
            -- would be refused again, so it is dropped rather than retried.
            if code == 429 or code >= 500 then
                TebexPluginLogs.rebuffer(batch)
            end
        end,
        failed = function()
            TebexPluginLogs.rebuffer(batch)
        end
    })
end

local function platformName()
    if system.IsWindows() then return "windows" end
    if system.IsLinux() then return "linux" end
    if system.IsOSX() then return "osx" end
    return "unknown"
end

function TebexPluginLogs.startupMetadata()
    return {
        gmod_version = tostring(VERSIONSTR or ""),
        gmod_build = tostring(VERSION or ""),
        gmod_branch = tostring(BRANCH or ""),
        os = platformName(),
        arch = jit and jit.arch or "",
        dedicated = tostring(game.IsDedicated()),
        gamemode = engine.ActiveGamemode(),
        map = game.GetMap(),
        max_players = tostring(game.MaxPlayers()),
        game_type = TebexInformation.gameType
    }
end

-- Sends one INFO event the first time a secret key is verified this session,
-- straight away rather than with the next periodic flush.
function TebexPluginLogs.reportStartup()
    if TebexPluginLogs.startupSent then return end
    TebexPluginLogs.startupSent = true

    TebexPluginLogs.report("INFO", "Plugin started with a valid secret key for server '" .. TebexInformation.serverName .. "'", "", TebexPluginLogs.startupMetadata())
    TebexPluginLogs.flush()
end

local function pack(...)
    return { n = select("#", ...), ... }
end

-- Wraps a callback that the game calls into Tebex code (timer, hook, console
-- command, HTTP response) so that a Lua error inside it is printed and
-- reported as an ERROR with its stack trace.
function TebexPluginLogs.protect(name, fn)
    return function(...)
        local args = pack(...)
        local results = pack(xpcall(function()
            return fn(unpack(args, 1, args.n))
        end, function(err)
            return { message = tostring(err), trace = debug.traceback(tostring(err), 2) }
        end))

        if results[1] then
            return unpack(results, 2, results.n)
        end

        local err = results[2]
        ErrorNoHalt("[Tebex] " .. err.trace .. "\n")
        TebexPluginLogs.report("ERROR", name .. " threw: " .. err.message, err.trace)
    end
end
