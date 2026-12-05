local a={cache={}::any}do do local function __modImpl()










local b=game:GetService"HttpService"
local c={}
local d={}
d.__index=d
local e

function c._configureTransport(f)
assert(type(f)=="table"and type(f.connect)=="function","transport must provide connect(url)")
e=f
end

local f="wss://relay.open-rooms.dev"

local function normalizeRoomName(g)
assert(type(g)=="string","room name must be a string")
local h=g:match"^%s*(.-)%s*$"or""
local i=h:lower()
assert(#i>=1 and#i<=63,"room name must be 1 to 63 characters")
assert(i:match"^[a-z0-9][a-z0-9_%-]*$","room name may contain only letters, numbers, hyphens, and underscores")
return i
end

local function makeRoomUrl(g,h)
local i=g or f
i=i:gsub("/$","")
i=i:gsub("^https://","wss://"):gsub("^http://","ws://")
if i:match"/rooms$"then
return i.."/"..h
end
return i.."/rooms/"..h
end

function d._emit(g,h,...)
local i=g._listeners[h]
if not i then
return
end

for j,k in ipairs(i)do
local l,m=pcall(k,...)
if not l then
warn("OpenRooms listener failed:",m)
end
end
end






function d.on(g,h,i)
assert(type(h)=="string","event name must be a string")
assert(type(i)=="function","callback must be a function")
local j=g._listeners[h]
if not j then
j={}
g._listeners[h]=j
end
table.insert(j,i)

local k=true
return{
Disconnect=function()
if not k then
return
end
k=false
for l,m in ipairs(j)do
if m==i then
table.remove(j,l)
break
end
end
end,
}
end






function d.off(g,h,i)
local j=g._listeners[h]
if not j then
return false
end

for k,l in ipairs(j)do
if l==i then
table.remove(j,k)
return true
end
end
return false
end

function d._setPeer(g,h)
if type(h)~="table"or type(h.slug)~="string"then
return
end
g._peers[h.slug]=h
end

function d._handleFrame(g,h)
local i,j=pcall(b.JSONDecode,b,h)
if not i or type(j)~="table"then
g:_emit("error","Invalid JSON frame",h)
return
end

if j.type=="welcome"then
g.selfPeer=j.self
g._peers={}
for k,l in ipairs(j.peers or{})do
g:_setPeer(l)
end
if j.self then
g:_setPeer(j.self)
end
g.ready=true
g:_emit("connect",j)
return
end

if j.type=="peer:join"or j.type=="peer:update"then
local k=j.peer or j
g:_setPeer(k)
g:_emit(j.type,k)
return
end

if j.type=="peer:leave"then
local k=j.peer or j
if k.slug then
g._peers[k.slug]=nil
end
g:_emit("peer:leave",k)
return
end

if j.type=="error"then
g.lastError=j
g:_emit("error",j)
return
end

if j.kind=="message"then
g:_emit("message",{
id=j.id,
from=j.from,
to=j.to,
data=j.payload,
})
end
end






function d.WaitForWelcome(g,h)
local i=h and(os.clock()+h)or nil
while not g.ready and not g.closed do
if i and os.clock()>=i then
return false,"Timed out waiting for room welcome"
end
task.wait()
end
if g.ready then
return true
end
return false,g.lastError or"Connection closed before room welcome"
end




function d.peers(g)
local h={}
for i,j in pairs(g._peers)do
table.insert(h,j)
end
table.sort(h,function(i,j)
return i.slug<j.slug
end)
return h
end





function d.peer(g,h)
return g._peers[h]
end








function d.send(g,h,i)
if g.closed then
return false,"Room is disconnected"
end
if not g.ready then
return false,"Room has not received its welcome frame yet"
end

local j="*"
if type(i)=="string"then
j={i}
elseif type(i)=="table"then
j=i
elseif i~=nil then
return false,"recipients must be a slug or an array of slugs"
end

local k={
v=1,
id=b:GenerateGUID(false),
kind="message",
to=j,
encrypted=false,
payload=h,
}
local l,m=pcall(b.JSONEncode,b,k)
if not l then
return false,m
end

local n,o=pcall(function()
g._socket:Send(m)
end)
if not n then
return false,o
end
return true,k.id
end



function d.disconnect(g)
if g.closed then
return
end
g.closed=true
pcall(function()
g._socket:Close()
end)
g:_emit"disconnect"
end

function c.openRoom(g,h)
h=h or{}
assert(e~=nil,"OpenRooms transport has not been configured")
local i=normalizeRoomName(g)
local j=e.connect(makeRoomUrl(h.relayUrl,i))
local k=setmetatable({
name=i,
ready=false,
closed=false,
selfPeer=nil,
lastError=nil,
_peers={},
_listeners={},
_socket=j,
},d)

j.OnMessage:Connect(function(l,m)
if not m then
k:_handleFrame(l)
end
end)
j.OnClose:Connect(function()
if not k.closed then
k.closed=true
k:_emit"disconnect"
end
end)

local l={type="hello"}
if h.slug then
l.slug=h.slug
end
if h.description then
l.description=h.description
end
local m=b:JSONEncode(l)
local n,o=pcall(function()
j:Send(m)
end)
if not n then
k.lastError=o
k:disconnect()
end

return k
end

c.createRoom=c.openRoom
c.joinRoom=c.openRoom

return c end function a.a():typeof(__modImpl())local b=a.cache.a if not b then b={c=__modImpl()}a.cache.a=b end return b.c end end do local function __modImpl()

local b=WebSocket
if b~=nil then
return b
end

local c=game:GetService"HttpService"
local d=game:GetService"RunService"

assert(d:IsStudio(),"WebStreamClient fallback is only available in Roblox Studio")

local e={}
e.__index=e

local function createSignal()
local f={}
local g={}

function g.Connect(h,i)
assert(type(i)=="function","callback must be a function")
local j={Connected=true}
local k={callback=i,connection=j}
table.insert(f,k)

j.Disconnect=function()
j.Connected=false
end

return j
end

function g.Fire(h,...)
for i,j in ipairs(f)do
if j.connection.Connected then
local k,l=pcall(j.callback,...)
if not k then
warn("WebSocket listener failed:",l)
end
end
end
end

return g
end

function e.Send(f,g)
assert(type(g)=="string","WebSocket message must be a string")
assert(not f._closed,"WebSocket is closed")
f._client:Send(g)
end

function e.Close(f)
if f._closed then
return
end
f._client:Close()
end

local function connect(f)
assert(type(f)=="string","WebSocket URL must be a string")

local g=c:CreateWebStreamClient(Enum.WebStreamClientType.WebSocket,{
Url=f,
})
local h=createSignal()
local i=createSignal()
local j={}

local k=setmetatable({
_client=g,
_closed=false,
OnMessage=h,
OnClose=i,
},e)

table.insert(j,g.MessageReceived:Connect(function(l)
if not k._closed then
h:Fire(l,false)
end
end))
table.insert(j,g.Closed:Connect(function()
if k._closed then
return
end

k._closed=true
i:Fire()
for l,m in ipairs(j)do
m:Disconnect()
end
end))

return k
end

return{
connect=connect,
}end function a.b():typeof(__modImpl())local b=a.cache.b if not b then b={c=__modImpl()}a.cache.b=b end return b.c end end end

local b=a.a()
local c=a.b()

b._configureTransport(c)

return b