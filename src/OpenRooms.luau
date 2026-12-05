--- Client library for opening rooms on an OpenRooms relay.
-- @module OpenRooms

--- Opens or joins a room on the configured relay.
-- Room names are trimmed, lowercased, and limited to letters, numbers, hyphens, and underscores.
-- The same function is also exported as createRoom and joinRoom.
-- @function openRoom
-- @tparam string roomName Name of the room to open or join.
-- @tparam[opt] table options fields: relayUrl, slug, and description.
-- @treturn table Room handle with name, ready, closed, selfPeer, and lastError fields; use WaitForWelcome to await readiness.

local HttpService = game:GetService("HttpService")
local OpenRooms = {}
local Room = {}
Room.__index = Room
local WebSocket

function OpenRooms._configureTransport(transport)
	assert(type(transport) == "table" and type(transport.connect) == "function", "transport must provide connect(url)")
	WebSocket = transport
end

local DEFAULT_RELAY_URL = "wss://relay.open-rooms.dev"

local function normalizeRoomName(name)
	assert(type(name) == "string", "room name must be a string")
	local trimmed = name:match("^%s*(.-)%s*$") or ""
	local normalized = trimmed:lower()
	assert(#normalized >= 1 and #normalized <= 63, "room name must be 1 to 63 characters")
	assert(normalized:match("^[a-z0-9][a-z0-9_%-]*$"), "room name may contain only letters, numbers, hyphens, and underscores")
	return normalized
end

local function makeRoomUrl(relayUrl, roomName)
	local base = relayUrl or DEFAULT_RELAY_URL
	base = base:gsub("/$", "")
	base = base:gsub("^https://", "wss://"):gsub("^http://", "ws://")
	if base:match("/rooms$") then
		return base .. "/" .. roomName
	end
	return base .. "/rooms/" .. roomName
end

function Room:_emit(eventName, ...)
	local listeners = self._listeners[eventName]
	if not listeners then
		return
	end

	for _, callback in ipairs(listeners) do
		local ok, err = pcall(callback, ...)
		if not ok then
			warn("OpenRooms listener failed:", err)
		end
	end
end

--- Registers a listener for a room event.
-- @tparam string eventName Event name: connect, message, peer:join, peer:update, peer:leave, error, or disconnect.
-- @tparam func callback Function called with event data; message events provide id, from, to, and data fields.
-- @treturn table Handle with a Disconnect method used to remove this listener.
-- @within Room
function Room:on(eventName, callback)
	assert(type(eventName) == "string", "event name must be a string")
	assert(type(callback) == "function", "callback must be a function")
	local listeners = self._listeners[eventName]
	if not listeners then
		listeners = {}
		self._listeners[eventName] = listeners
	end
	table.insert(listeners, callback)

	local connected = true
	return {
		Disconnect = function()
			if not connected then
				return
			end
			connected = false
			for index, listener in ipairs(listeners) do
				if listener == callback then
					table.remove(listeners, index)
					break
				end
			end
		end,
	}
end

--- Removes a previously registered listener.
-- @tparam string eventName Event name used when registering the listener.
-- @tparam func callback The same callback passed to on.
-- @treturn boolean Whether the listener was found and removed.
-- @within Room
function Room:off(eventName, callback)
	local listeners = self._listeners[eventName]
	if not listeners then
		return false
	end

	for index, listener in ipairs(listeners) do
		if listener == callback then
			table.remove(listeners, index)
			return true
		end
	end
	return false
end

function Room:_setPeer(peer)
	if type(peer) ~= "table" or type(peer.slug) ~= "string" then
		return
	end
	self._peers[peer.slug] = peer
end

function Room:_handleFrame(rawMessage)
	local ok, frame = pcall(HttpService.JSONDecode, HttpService, rawMessage)
	if not ok or type(frame) ~= "table" then
		self:_emit("error", "Invalid JSON frame", rawMessage)
		return
	end

	if frame.type == "welcome" then
		self.selfPeer = frame.self
		self._peers = {}
		for _, peer in ipairs(frame.peers or {}) do
			self:_setPeer(peer)
		end
		if frame.self then
			self:_setPeer(frame.self)
		end
		self.ready = true
		self:_emit("connect", frame)
		return
	end

	if frame.type == "peer:join" or frame.type == "peer:update" then
		local peer = frame.peer or frame
		self:_setPeer(peer)
		self:_emit(frame.type, peer)
		return
	end

	if frame.type == "peer:leave" then
		local peer = frame.peer or frame
		if peer.slug then
			self._peers[peer.slug] = nil
		end
		self:_emit("peer:leave", peer)
		return
	end

	if frame.type == "error" then
		self.lastError = frame
		self:_emit("error", frame)
		return
	end

	if frame.kind == "message" then
		self:_emit("message", {
			id = frame.id,
			from = frame.from,
			to = frame.to,
			data = frame.payload,
		})
	end
end

--- Waits until the room receives its welcome frame or closes.
-- @tparam[opt] number timeoutSeconds Timeout in seconds.
-- @treturn boolean Whether the room became ready before closing or timing out.
-- @return A timeout message or connection error when the first return value is false.
-- @within Room
function Room:WaitForWelcome(timeoutSeconds)
	local deadline = timeoutSeconds and (os.clock() + timeoutSeconds) or nil
	while not self.ready and not self.closed do
		if deadline and os.clock() >= deadline then
			return false, "Timed out waiting for room welcome"
		end
		task.wait()
	end
	if self.ready then
		return true
	end
	return false, self.lastError or "Connection closed before room welcome"
end

--- Returns the known peers sorted by slug.
-- @treturn table Snapshot of the current peer records, each containing a slug.
-- @within Room
function Room:peers()
	local peers = {}
	for _, peer in pairs(self._peers) do
		table.insert(peers, peer)
	end
	table.sort(peers, function(left, right)
		return left.slug < right.slug
	end)
	return peers
end

--- Looks up a known peer by slug.
-- @tparam string slug Peer slug to find.
-- @return The matching peer record, or nil if it is not known.
-- @within Room
function Room:peer(slug)
	return self._peers[slug]
end

--- Sends a JSON-compatible payload to one or more peers.
-- Messages are broadcast when recipients is omitted.
-- @param data JSON-compatible payload to send.
-- @param recipients Peer slug or list of peer slugs; omit to broadcast.
-- @treturn boolean Whether the message was sent successfully.
-- @return The message ID on success, or an error message on failure.
-- @within Room
function Room:send(data, recipients)
	if self.closed then
		return false, "Room is disconnected"
	end
	if not self.ready then
		return false, "Room has not received its welcome frame yet"
	end

	local to = "*"
	if type(recipients) == "string" then
		to = { recipients }
	elseif type(recipients) == "table" then
		to = recipients
	elseif recipients ~= nil then
		return false, "recipients must be a slug or an array of slugs"
	end

	local envelope = {
		v = 1,
		id = HttpService:GenerateGUID(false),
		kind = "message",
		to = to,
		encrypted = false,
		payload = data,
	}
	local ok, encoded = pcall(HttpService.JSONEncode, HttpService, envelope)
	if not ok then
		return false, encoded
	end

	local sent, sendError = pcall(function()
		self._socket:Send(encoded)
	end)
	if not sent then
		return false, sendError
	end
	return true, envelope.id
end

--- Closes the room connection and emits the disconnect event.
-- @within Room
function Room:disconnect()
	if self.closed then
		return
	end
	self.closed = true
	pcall(function()
		self._socket:Close()
	end)
	self:_emit("disconnect")
end

function OpenRooms.openRoom(roomName, options)
	options = options or {}
	assert(WebSocket ~= nil, "OpenRooms transport has not been configured")
	local normalizedName = normalizeRoomName(roomName)
	local socket = WebSocket.connect(makeRoomUrl(options.relayUrl, normalizedName))
	local room = setmetatable({
		name = normalizedName,
		ready = false,
		closed = false,
		selfPeer = nil,
		lastError = nil,
		_peers = {},
		_listeners = {},
		_socket = socket,
	}, Room)

	socket.OnMessage:Connect(function(message, binary)
		if not binary then
			room:_handleFrame(message)
		end
	end)
	socket.OnClose:Connect(function()
		if not room.closed then
			room.closed = true
			room:_emit("disconnect")
		end
	end)

	local hello = { type = "hello" }
	if options.slug then
		hello.slug = options.slug
	end
	if options.description then
		hello.description = options.description
	end
	local encodedHello = HttpService:JSONEncode(hello)
	local sent, sendError = pcall(function()
		socket:Send(encodedHello)
	end)
	if not sent then
		room.lastError = sendError
		room:disconnect()
	end

	return room
end

OpenRooms.createRoom = OpenRooms.openRoom
OpenRooms.joinRoom = OpenRooms.openRoom

return OpenRooms