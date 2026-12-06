local OpenRooms = require(script.Parent.OpenRooms) -- loadstring(game:HttpGet("https://raw.githubusercontent.com/geringverdien/OpenRooms-luau/refs/heads/main/dist/OpenRooms.luau"))()

local room = OpenRooms.joinRoom("demo", {
    slug = "luau-client",
    description = "Roblox Luau client",
})

room:on("message", function(message) -- NOTE: this also fires for the client's own messages, slugs should be checked if this is undesired
    print("Message from", message.from, message.data)
end)

room:on("peer:join", function(peer)
    print(peer.slug, "joined")
end)

room:on("peer:leave", function(peer)
    print(peer.slug, "left")
end)

room:on("disconnect", function()
    print("Disconnected from", room.name)
end)

local connected, err = room:WaitForWelcome(10)
if not connected then
    error(err)
end

print("Connected peers:")
for _, peer in ipairs(room:peers()) do
    print(peer.slug, peer.id)
end

local sent, messageId = room:send({ hello = "world" }) -- send to all
if not sent then
    warn("Could not send message:", messageId)
end

local sent2, messageId2 = room:send({ hello = "world" }, "device2") -- send to specific slug
if not sent2 then
    warn("Could not send message:", messageId2)
end

local sent3, messageId3 = room:send({ hello = "world" }, {"device2", "device3"}) -- send to multiple slugs
if not sent3 then
    warn("Could not send message:", messageId3)
end

room:disconnect()
-- Use OpenRooms.createRoom("demo", options) to use the same implicit-create behavior explicitly.