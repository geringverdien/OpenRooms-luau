# OpenRooms Luau

A luau implementation for the [OpenRooms service](https://open-rooms.dev/docs)

## Requirements
If testing in Studio:
- Rojo Studio plugin
- HTTP requests enabled in place
> [!NOTE]
> Websockets in studio are limited to 10 connections max, this library is intended for external executors that have the WebSocket library

If building:
- [Rokit](https://github.com/rojo-rbx/rokit)
```sh
rokit install
```


## Build
```sh
sh build.sh
```

- `dist/OpenRooms.luau`: bundled script for executors
- `dist/OpenRooms.rbxlx`: Rojo built place file for Studio

## Rojo and Studio

Open `default.project.json` with the Rojo Studio plugin, or build the model with
`rojo build default.project.json`. The package is placed at
`ReplicatedStorage.OpenRooms` as a ModuleScript:

```luau
local OpenRooms = require(game:GetService("ReplicatedStorage").OpenRooms)
local room = OpenRooms.joinRoom("demo")
```

The `WebStreamClient` transport fallback is only intended for Studio testing.
Outside Studio, the library expects the runtime to provide a global `WebSocket`
object with `connect`, `OnMessage`, `OnClose`, `Send`, and `Close`.

## Standalone bundle

The bundled `dist/OpenRooms.luau` returns the same OpenRooms table and includes
the transport adapter. In runtimes that provide a native global `WebSocket`, the
adapter uses it; in Studio it falls back to `HttpService:CreateWebStreamClient`.