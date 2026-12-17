Msg( "// API Client 0.1            //\n" )

TebexApiClient = {}
TebexApiClient.__index = TebexApiClient

function TebexApiClient:init(baseUrl, secret, timeout)
    local apiclient = {}

    setmetatable(apiclient,TebexApiClient)

    apiclient.baseUrl = baseUrl
    apiclient.secret = secret;

    if (timeout == nil) then
        timeout = 5000
    end

    apiclient.timeout = timeout

    return apiclient

end

-- The API's error message from a response body, or the HTTP status if it has none.
function TebexApiClient.describeError(body, code)
    if (type(body) == "table" and body["error_message"]) then
        return tostring(body["error_message"])
    end

    return "HTTP " .. tostring(code)
end

function TebexApiClient:request(method, endpoint, success, failure)
    -- Without the query string, so that repeats of a failure are grouped together.
    local request = method .. " " .. string.match(endpoint, "^[^?]*")

    HTTP(
        {
            failed = function (reason)
                Tebex.warn("There was a problem sending a request to Tebex (" .. request .. "): " .. tostring(reason) .. ". Please try again")
            end,
            success = TebexPluginLogs.protect("Callback for " .. request, function (code, body)
                local tBody = util.JSONToTable(body)
                if (code == 200 or code == 204) then
                    success(tBody)
                    return
                end

                if (failure) then
                    failure(tBody, code)
                else
                    Tebex.warn(request .. " failed: " .. TebexApiClient.describeError(tBody, code))
                end
            end),
            method = method,
            url = self.baseUrl .. endpoint,
            headers = {
                ['X-Buycraft-Secret'] = self.secret
            }
        }
    )
end

function TebexApiClient:get(endpoint, success, failure)
    self:request("GET", endpoint, success, failure)
end

function TebexApiClient:delete(endpoint, success, failure)
    self:request("DELETE", endpoint, success, failure)
end
