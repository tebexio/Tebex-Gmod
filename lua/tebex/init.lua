if not Tebex then
	Tebex = {}
	Tebex.commands = {}
	Tebex.version = "0.4"

	Tebex.nextCheck = 15 * 60
	Tebex.lastCalled = os.time() - 14 * 60

	-- info and ok only print. warn and err also report the message to Tebex's
	-- plugin logs (see tebex/client/pluginlogs.lua).
	Tebex.info = function ( msg )
		print (msg)
	end

	Tebex.warn = function ( msg )
		print (msg)
		if TebexPluginLogs then TebexPluginLogs.report("WARNING", msg) end
	end

	Tebex.err = function ( msg )
		print (msg)
		if TebexPluginLogs then TebexPluginLogs.report("ERROR", msg) end
	end

	Tebex.ok = function ( msg )
		print (msg)
	end

	if not Tebex.consoleCommand then Tebex.consoleCommand = game.ConsoleCommand end

	file.CreateDir( "tebex" )

	Msg( "\n///////////////////////////////\n" )
	Msg( "//      TebexGmod v " .. Tebex.version .. "      //\n" )
	Msg( "//   https://www.tebex.io/   //\n" )
	Msg( "///////////////////////////////\n" )
	Msg( "// Loading...                //\n" )

	include( "tebex/client/apiclient.lua" )
	include( "tebex/client/pluginlogs.lua" )
	include( "tebex/models/config.lua" )

	include( "tebex/commands/secret.lua" )
	include( "tebex/commands/info.lua" )
	include( "tebex/commands/forcecheck.lua" )

	include( "tebex/models/information.lua" )
	include( "tebex/models/commandrunner.lua" )
	include( "tebex/models/buycommand.lua" )
	Msg( "///////////////////////////////\n\n" )

	config = TebexConfig:init()

	concommand.Add("tebex", TebexPluginLogs.protect("tebex console command", function(ply, cmd, args)
		 -- Only allow commands directly from the server
		if (IsValid(ply)) then return end

		if (args[2] == nil) then
			--Help!
			return
		end

		if (Tebex.commands[args[2]] == nil) then
			Msg( "Unknown command \"tebex:" .. args[2] .. "\"" )
			return
		end

		Tebex.commands[args[2]](args);

	end))


	Tebex.doCheck = function ()
		-- Without a secret key every check would be refused.
		if (config:get("secret") == "") then return end

		if ((os.time() - Tebex.lastCalled) > Tebex.nextCheck) then
			Tebex.lastCalled = os.time()
			Tebex.commands["forcecheck"](nil, {":", "forcecheck"})
		end
	end


	hook.Add( "Initialize", "StartUp", TebexPluginLogs.protect("Initialize hook", function()
		if (config:get("secret") == "") then
			-- Not reported: without a secret key the event cannot be tied to a store.
			Tebex.info( "You have not yet defined your secret key. Use tebex:secret <secret> to define your key" )
		else
			Tebex.ok("Starting Tebex_Gmod " .. Tebex.version)
			timer.Simple(5, TebexPluginLogs.protect("startup information check", function()
				Tebex.commands["info"](nil, {":", "info"})
			end))

		end

		timer.Create( "checker", 10, 0, TebexPluginLogs.protect("queue check timer", Tebex.doCheck) )
		timer.Start("checker")

		timer.Create( "Tebex.PluginLogs", TebexPluginLogs.flushSeconds(), 0, TebexPluginLogs.flush )
	end ) )

	-- Best effort: the request may not complete before the server exits.
	hook.Add( "ShutDown", "Tebex.PluginLogs", TebexPluginLogs.flush )

end
