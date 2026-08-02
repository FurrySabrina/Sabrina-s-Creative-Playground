COMMAND_MANAGER = {}

---------------------------------------------------------------------

local function convertArguments(arguments)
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
    test = {
        arguments = {
            {
                name = "arg1",
                type = "bool",
                required = false
            }
        },
        hostOnly = true,
        help = "Simple command for development",

        onCallerClient = function(GameClass, params)
            -- code ran on the caller's client
            print("Test command executed on caller's client!", params)
        end,
        server = function(GameClass, params, player)
            -- code ran on server.
            print("Test command executed on server!", params, player)
        end,
        client = function(GameClass, params, player)
            -- code ran on all clients.
            print("Test command executed on client!", params, player)
        end
    }
}

function COMMAND_MANAGER.registerCommands()
    for commandName, commandData in pairs(commands) do
        local arguments = convertArguments(commandData.arguments)
        local isAllowed = not commandData.hostOnly or sm.isHost
        if isAllowed then
            print("Added command:", commandName)
            sm.game.bindChatCommand("/" .. commandName, arguments, "client_onCallerCommand", commandData.help)
        end
    end
end

function COMMAND_MANAGER.client_onCallerCommand(GameClass, params)
    local commandName, commandParams = separateParams(params)
    if not commands[commandName] then return end

    local commandData = commands[commandName]
    local callerClientFunc = commandData.onCallerClient
    local serverFunc = commandData.server
    local clientFunc = commandData.client
    if callerClientFunc then
        callerClientFunc(GameClass, commandParams)
    end
    if serverFunc or clientFunc then
        GameClass.network:sendToServer("server_onChatCommand", params)
    end
end

function COMMAND_MANAGER.client_onChatCommand(GameClass, params, player)
    local commandName, commandParams = separateParams(params)
    if not commands[commandName] then return end

    local commandData = commands[commandName]
    local clientFunc = commandData.client
    if clientFunc then
        clientFunc(GameClass, commandParams, player)
    end
end

function COMMAND_MANAGER.server_onChatCommand(GameClass, params, player)
    local commandName, commandParams = separateParams(params)
    if not commands[commandName] then return end

    local commandData = commands[commandName]
    local serverFunc = commandData.server
    local clientFunc = commandData.client
    if serverFunc then
        serverFunc(GameClass, commandParams, player)
    end
    if clientFunc then
        GameClass.network:sendToClients("client_onChatCommand", {
            params = params,
            player = player
        })
    end
end

---------------------------------------------------------------------
