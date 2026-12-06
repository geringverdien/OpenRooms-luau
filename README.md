# OpenRooms Luau

A luau implementation for the [OpenRooms service](https://open-rooms.dev)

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
Unix:
```sh
sh build.sh
```

Windows:
```bat
build.bat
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

## Executors

Use the `dist/OpenRooms.luau` bundled script as a module via loadstring:

```luau
local OpenRooms = loadstring(game:HttpGet("https://raw.githubusercontent.com/geringverdien/OpenRooms-luau/refs/heads/main/dist/OpenRooms.luau"))()
local room = OpenRooms.joinRoom("demo")
```

## Usage

Check [`docs/example.luau`](https://github.com/geringverdien/OpenRooms-luau/blob/main/docs/example.luau) for example code or clone the repo and open `docs/api/index.html` in a browser

> [!TIP]
> To see request limits, exact protocol behavior, etc. please check the [official OpenRooms docs](https://open-rooms.dev/docs). Note that features like Actions, encryption, locking and Media are not currently implemented in this library.