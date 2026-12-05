--!nocheck
local coreModule = script:WaitForChild("OpenRooms") :: ModuleScript
local libraryModule = script:WaitForChild("lib") :: Folder
local webSocketModule = libraryModule:WaitForChild("WebSocket") :: ModuleScript

local OpenRooms = require(coreModule)
local WebSocket = require(webSocketModule)

OpenRooms._configureTransport(WebSocket)

return OpenRooms