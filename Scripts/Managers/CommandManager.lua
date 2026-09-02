CommandManager = {}

local colors = {
    error = "#C70000",
    edited = "#14b514"
}

---------------------------------------------------------------------

local function convertArguments(arguments)
    if not arguments then return {} end
    local convertedArguments = {}
    for _, argumentData in ipairs(arguments) do
        table.insert(convertedArguments, {
            argumentData.type,
            argumentData.name,
            not argumentData.required -- engine expects optional flag, not required
        })
    end
    return convertedArguments
end

local function separateParams(params)
    if type(params) ~= "table" then return "", {} end
    local commandName = string.sub(params[1], 2)
    local commandParams = {}
    for i = 2, #params do
        table.insert(commandParams, params[i])
    end
    return commandName, commandParams
end

local function convertFloatToTime(float)
    float = (float % 1.0) + 1e-7
    local totalseconds = math.floor(float * 86400)
    local hour = math.floor(totalseconds / 3600)
    local minute = math.floor((totalseconds % 3600) / 60)
    local isPM = hour >= 12
    local period = isPM and "PM" or "AM"
    local displayHour = hour % 12
    if displayHour == 0 then
        displayHour = 12
    end
    return string.format("%d:%02d %s", displayHour, minute, period)
end

---------------------------------------------------------------------

local TIME_STRINGS = {
    day = 0.475,
    night = 0.85,
    midnight = 0
}

local commands = {
    setTime = {
        arguments = {
            {
                name = "time",
                type = "string",
                required = true
            }
        },
        client = function(params, caller)
            local timeString = params[1]
            local callerName = caller.name
            local timeNumber = tonumber(timeString)
            local callerClient = caller == sm.localPlayer.getPlayer()
            if timeNumber then
                local time = sm.util.clamp(timeNumber, 0, 1)
                sm.game.setTimeOfDay(time)

                if not callerClient then
                    sm.gui.chatMessage(string.format("#ff8000%s#eeeeee set the time of day to %s%s",
                        callerName,
                        colors.edited,
                        convertFloatToTime(time)
                    ))
                end
                return
            end
            local lookupTime = TIME_STRINGS[string.lower(timeString)]
            if lookupTime then
                sm.game.setTimeOfDay(lookupTime)

                if not callerClient then
                    sm.gui.chatMessage(string.format("#ff8000%s#eeeeee set the time of day to %s%s (%s)",
                        callerName,
                        colors.edited,
                        string.lower(timeString),
                        convertFloatToTime(lookupTime)
                    ))
                end
                return
            end
            sm.gui.chatMessage(colors.error .. "Invalid time parameter")
        end
    }
}

---------------------------------------------------------------------

function CommandManager.registerCommands()
    for commandName, commandData in pairs(commands) do
        local arguments = convertArguments(commandData.arguments)
        local isAllowed = not commandData.hostOnly or sm.isHost
        if isAllowed then
            print("Added command:", commandName)
            sm.game.bindChatCommand("/" .. commandName, arguments, "client_onCallerCommand", commandData.help or "")
        end
    end
end

-- Runs on the caller's client
function CommandManager.client_onCallerCommand(GameClass, params)
    local commandName, commandParams = separateParams(params)
    if not commands[commandName] then return end

    local commandData = commands[commandName]
    local caller = commandData.caller
    local serverFunc = commandData.server
    local clientFunc = commandData.client
    if caller then
        caller(commandParams)
    end
    if serverFunc or clientFunc then
        GameClass.network:sendToServer("server_onChatCommand", params)
    end
end

-- runs on all clients
function CommandManager.client_onChatCommand(GameClass, params, caller)
    local commandName, commandParams = separateParams(params)
    if not commands[commandName] then return end

    local commandData = commands[commandName]
    local clientFunc = commandData.client
    if clientFunc then
        clientFunc(commandParams, caller)
    end
end

-- runs on the server
function CommandManager.server_onChatCommand(GameClass, params, caller)
    local commandName, commandParams = separateParams(params)
    if not commands[commandName] then return end

    local commandData = commands[commandName]
    if commandData.hostOnly then
        if caller ~= sm.player.getHostPlayer() then
            return -- running a protected command
        end
    end

    local serverFunc = commandData.server
    local clientFunc = commandData.client
    if serverFunc then
        serverFunc(commandParams, caller)
    end
    if clientFunc then
        GameClass.network:sendToClients("client_onChatCommand", {
            params = params,
            player = caller
        })
    end
end
