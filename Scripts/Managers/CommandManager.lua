CommandManager = class()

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

---------------------------------------------------------------------

local commands = {
    setTime = {
        arguments = {
            {
                name = "time",
                type = "string",
                required = true
            }
        },
        caller = function(params)
            print("caller", params)
        end,
        server = function(params, caller)
            print("server", params, caller)
        end,
        client = function(params, caller)
            print("client", params, caller)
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
