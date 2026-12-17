Msg( "// Command tebex:info        //\n" )


Tebex.commands["info"] = function(args)
    apiclient = TebexApiClient:init(config:get("baseUrl"), config:get("secret"))
    apiclient:get("/information", function(response)
        TebexInformation.update(response)
        TebexPluginLogs.reportStartup()

        Tebex.ok("Server Information");
        Tebex.ok("=================");
        Tebex.ok("Server " .. TebexInformation.serverName .. " for webstore " .. TebexInformation.name);
        Tebex.ok("Server prices are in " .. TebexInformation.currency);
        Tebex.ok("Webstore domain: " .. TebexInformation.domain);
    end, function(body, code)
        Tebex.err (TebexApiClient.describeError(body, code))
    end)

    apiclient = nil
end