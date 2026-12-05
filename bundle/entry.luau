--!nocheck
local OpenRooms = require("../src/OpenRooms")
local WebSocket = require("../src/lib/WebSocket")

OpenRooms._configureTransport(WebSocket)

return OpenRooms