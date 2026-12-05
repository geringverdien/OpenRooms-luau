-- selene: allow(undefined_variable)
local existingWebSocket = WebSocket
if existingWebSocket ~= nil then
	return existingWebSocket
end

local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

assert(RunService:IsStudio(), "WebStreamClient fallback is only available in Roblox Studio")

local WebSocketClient = {}
WebSocketClient.__index = WebSocketClient

local function createSignal()
	local listeners = {}
	local signal = {}

	function signal:Connect(callback)
		assert(type(callback) == "function", "callback must be a function")
		local connection = { Connected = true }
		local entry = { callback = callback, connection = connection }
		table.insert(listeners, entry)

		connection.Disconnect = function()
			connection.Connected = false
		end

		return connection
	end

	function signal:Fire(...)
		for _, entry in ipairs(listeners) do
			if entry.connection.Connected then
				local ok, err = pcall(entry.callback, ...)
				if not ok then
					warn("WebSocket listener failed:", err)
				end
			end
		end
	end

	return signal
end

function WebSocketClient:Send(message)
	assert(type(message) == "string", "WebSocket message must be a string")
	assert(not self._closed, "WebSocket is closed")
	self._client:Send(message)
end

function WebSocketClient:Close()
	if self._closed then
		return
	end
	self._client:Close()
end

local function connect(url)
	assert(type(url) == "string", "WebSocket URL must be a string")

	local client = HttpService:CreateWebStreamClient(Enum.WebStreamClientType.WebSocket, {
		Url = url,
	})
	local messageSignal = createSignal()
	local closeSignal = createSignal()
	local internalConnections = {}

	local socket = setmetatable({
		_client = client,
		_closed = false,
		OnMessage = messageSignal,
		OnClose = closeSignal,
	}, WebSocketClient)

	table.insert(internalConnections, client.MessageReceived:Connect(function(message)
		if not socket._closed then
			messageSignal:Fire(message, false)
		end
	end))
	table.insert(internalConnections, client.Closed:Connect(function()
		if socket._closed then
			return
		end

		socket._closed = true
		closeSignal:Fire()
		for _, connection in ipairs(internalConnections) do
			connection:Disconnect()
		end
	end))

	return socket
end

return {
	connect = connect,
}