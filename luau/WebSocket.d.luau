type WebSocketConnection = {
	Disconnect: (self: WebSocketConnection) -> (),
}

type WebSocketMessageSignal = {
	Connect: (
		self: WebSocketMessageSignal,
		callback: (message: string, binary: boolean) -> ()
	) -> WebSocketConnection,
}

type WebSocketCloseSignal = {
	Connect: (
		self: WebSocketCloseSignal,
		callback: () -> ()
	) -> WebSocketConnection,
}

type WebSocketClient = {
	OnMessage: WebSocketMessageSignal,
	OnClose: WebSocketCloseSignal,
	Send: (self: WebSocketClient, message: string) -> (),
	Close: (self: WebSocketClient) -> (),
}

declare WebSocket: {
	connect: (url: string) -> WebSocketClient,
}