Msg( "// Command tebex:secret      //\n" )


Tebex.commands["secret"] = function(args)
    if (args[3] == nil) then
        Tebex.err( "No secret provided" )
        return
    end

    config:set("secret", args[3])
    apiclient = TebexApiClient:init(config:get("baseUrl"), config:get("secret"))
    apiclient:get("/information", function(response)
        TebexInformation.update(response)
        TebexPluginLogs.reportStartup()

        Tebex.ok("Your secret key has been validated! Webstore Name: " .. TebexInformation.name);
    end, function(body, code)
        Tebex.err (TebexApiClient.describeError(body, code))
    end)

    apiclient = nil
end