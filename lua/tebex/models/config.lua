Msg( "// Config Library 0.1        //\n" )

TebexConfig = {}
TebexConfig.__index = TebexConfig

TebexConfig.defaults = {
    buyEnabled = false,
    secret = "",
    buyCommand = "!donate",
    baseUrl = "https://plugin.buycraft.net",
    autoReportLogs = true,
    telemetryFlushSeconds = 120
}

function TebexConfig:init()
    local config = {
        cfg = table.Copy(TebexConfig.defaults)
    }


    if (file.Exists("tebex/config.txt", "DATA") == false) then
       print ( "No config exists, create" )

        configJson = util.TableToJSON(config)

        file.Write("tebex/config.txt", configJson)

    else
        configJson = file.Read("tebex/config.txt")
        config = util.JSONToTable(configJson)

        -- Settings added after the file was written get their defaults, and are
        -- saved so that they show up in the file.
        local added = false
        for key, value in pairs(TebexConfig.defaults) do
            if (config.cfg[key] == nil) then
                config.cfg[key] = value
                added = true
            end
        end

        if (added) then
            file.Write("tebex/config.txt", util.TableToJSON(config))
        end

        print( "Config Loaded" )

    end

    setmetatable(config,TebexConfig)

    return config

end

function TebexConfig:get(key)
    if (self.cfg[key] == nil) then
        return false
    end

    return self.cfg[key]
end

function TebexConfig:set(key, value)
    self.cfg[key] = value
    configJson = util.TableToJSON(self)
    file.Write("tebex/config.txt", configJson)
end