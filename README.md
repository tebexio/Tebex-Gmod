# Tebex_Gmod

Tebex_Gmod is the official Garry's Mod plugin for the [Tebex](https://www.tebex.io) server monitization platform.

This plugin is a complete plugin to check for purchases from the Tebex platform and execute commands in game.

## Alpha

This library is currently in development, so should be considered alpha - functions may change without warning or be untested.

## Support

Please don't raise support issues on this repo. For support with the plugin or any Tebex issues, please [contact support](http://help.buycraft.net)

## Contributing

We welcome contributions from the community. Please refer to the CONTRIBUTING.md file for more details. By submitting code to us, you agree to the
terms set out in the CONTRIBUTING.md file

## Installation
We recommend downloading the latest build from your Tebex Control Panel. If you wish to use the git verson, the entire contents of the repository should be downloaded into a directory inside your server garrysmod/addons/ directory

## Configuration
The plugin stores its settings in `garrysmod/data/tebex/config.txt`, which is created on first start. Settings added in newer versions are filled in with their defaults the next time the server starts.

| Setting | Default | Description |
| --- | --- | --- |
| `secret` | `""` | Your server's secret key. Set it with `tebex:secret <key>` from the server console. |
| `buyCommand` | `!donate` | Chat command that sends players to your webstore. |
| `autoReportLogs` | `true` | Sends plugin errors, warnings and failed requests to Tebex so we can fix problems faster, plus one startup notice once your secret key is verified. |
| `telemetryFlushSeconds` | `120` | How often reports are sent. Minimum 30. |

## Plugin logs
When `autoReportLogs` is on, the plugin reports to `https://plugin-logs.tebex.io`:

- **Startup:** once per server start, after the secret key is verified: the Garry's Mod version and branch, operating system, gamemode, map, player slots and your store's game type.
- **Warnings and errors:** failed requests to Tebex, error responses and Lua errors raised inside the plugin, with their stack traces.

Each report includes the plugin version, your Tebex server ID and webstore URL. Repeats of the same event are grouped and counted rather than sent one by one. Your secret key is sent only in the request header that identifies your store, never in a report. To turn reporting off, set `"autoReportLogs": false` in the config file and restart the server.
