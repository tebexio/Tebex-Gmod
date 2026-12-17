Msg( "// Information Model         //\n" )

TebexInformation = {
    id = 0,
    name = "",
    domain = "",
    currency = "",
    currencySymbol = "",
    gameType = "",
    serverName = "",
    serverId = 0
}

-- Stores the account and server details from a GET /information response.
function TebexInformation.update(response)
    TebexInformation.id = response["account"]["id"]
    TebexInformation.domain = response["account"]["domain"]
    TebexInformation.gameType = response["account"]["game_type"]
    TebexInformation.name = response["account"]["name"]
    TebexInformation.currency = response["account"]["currency"]["iso_4217"]
    TebexInformation.currencySymbol = response["account"]["currency"]["symbol"]
    TebexInformation.serverId = response["server"]["id"]
    TebexInformation.serverName = response["server"]["name"]
end
