Msg( "// CommandRunner v0.1        //\n" )

TebexCommandRunner = {}
TebexCommandRunner.deleteAfter = 3

TebexCommandRunner.doOfflineCommands = function()
    apiclient = TebexApiClient:init(config:get("baseUrl"), config:get("secret"))
    apiclient:get("/queue/offline-commands", function(response)
        commands = response.commands
        exCount = 0
        executedCommands = {}

        for key,cmd in pairs(commands) do
            commandToRun = TebexCommandRunner.buildCommand(cmd["command"], cmd["player"]["name"], cmd["player"]["uuid"], cmd["player"]["meta"]["steamID"]);
            commandToRun = commandToRun:Trim()

            -- Prevent escaping console commands
            if (commandToRun:find(";")) then
                continue
            end

            Tebex.info("Run command " .. commandToRun)
            RunConsoleCommand(unpack(string.Explode(" ", commandToRun)))

            table.insert(executedCommands, cmd["id"])
            exCount = exCount + 1

            if (exCount % TebexCommandRunner.deleteAfter == 0) then
                TebexCommandRunner.deleteCommands(executedCommands)
                executedCommands = {}
            end
        end

        Tebex.ok(exCount .. " offline commands executed")
        if (exCount % TebexCommandRunner.deleteAfter > 0) then
            TebexCommandRunner.deleteCommands(executedCommands)
            executedCommands = {}
        end
    end, function(body, code)
        Tebex.warn("offline-commands fetch failed: " .. TebexApiClient.describeError(body, code))
    end)
    apiclient = nil

end

TebexCommandRunner.doOnlineCommands = function(playerPluginId, playerName, playerId)
    Tebex.info("Running online commands for " .. playerName .. " (" .. playerId .. ")");
    apiclient = TebexApiClient:init(config:get("baseUrl"), config:get("secret"))
    apiclient:get("/queue/online-commands/" .. playerPluginId, function(response)
        commands = response.commands
        exCount = 0
        executedCommands = {}

        for key,cmd in pairs(commands) do
            commandToRun = TebexCommandRunner.buildCommand(cmd["command"], playerName, playerId, response.player.meta.steamID)
            commandToRun = commandToRun:Trim()

            -- Prevent escaping console commands
            if (commandToRun:find(";")) then
                continue
            end

            Tebex.info("Run command " .. commandToRun)
            RunConsoleCommand(unpack(string.Explode(" ", commandToRun)))

            table.insert(executedCommands, cmd["id"])
            exCount = exCount + 1

            if (exCount % TebexCommandRunner.deleteAfter == 0) then
                TebexCommandRunner.deleteCommands(executedCommands)
                executedCommands = {}
            end
        end

        Tebex.ok(exCount .. " online commands executed for " .. playerName)
        if (exCount % TebexCommandRunner.deleteAfter > 0) then
            TebexCommandRunner.deleteCommands(executedCommands)
            executedCommands = {}
        end
    end, function(body, code)
        Tebex.warn("online-commands fetch failed for " .. playerPluginId .. ": " .. TebexApiClient.describeError(body, code))
    end)

    apiclient = nil

end


TebexCommandRunner.buildCommand = function(cmd, username, id, steamid)
    cmd = cmd:gsub("{id}", id);
    cmd = cmd:gsub("{username}", username);
    cmd = cmd:gsub("{steamid}", steamid);

    return cmd;
end

TebexCommandRunner.deleteCommands = function(commandIds)
    endpoint = "/queue?"
    amp = ""
    for key,commandId in pairs(commandIds) do
        endpoint = endpoint .. amp .. "ids[]=" .. commandId;
        amp = "&"
    end

    apiclient = TebexApiClient:init(config:get("baseUrl"), config:get("secret"))
    apiclient:delete(endpoint, function(response)
    end, function(body, code)
        Tebex.warn("Could not mark commands [" .. table.concat(commandIds, ",") .. "] as executed: " .. TebexApiClient.describeError(body, code))
    end)
    apiclient = nil
end