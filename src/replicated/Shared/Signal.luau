--!strict

-- Lightweight typed Signal with safe disconnect & deferred-friendly firing.

export type Connection = {
	Connected: boolean,
	Disconnect: (self: Connection) -> (),
}

export type Signal<T...> = {
	Connect: (self: Signal<T...>, fn: (T...) -> ()) -> Connection,
	Once: (self: Signal<T...>, fn: (T...) -> ()) -> Connection,
	Fire: (self: Signal<T...>, T...) -> (),
	Wait: (self: Signal<T...>) -> T...,
	Destroy: (self: Signal<T...>) -> (),
}

local SignalClass = {}
SignalClass.__index = SignalClass

function SignalClass.new<T...>(): Signal<T...>
	local self = setmetatable({
		_listeners = {} :: { [number]: (...any) -> () },
		_nextId = 0,
	}, SignalClass)
	return (self :: any) :: Signal<T...>
end

function SignalClass:Connect(fn: (...any) -> ()): Connection
	self._nextId += 1
	local id = self._nextId
	self._listeners[id] = fn

	local conn: Connection
	conn = {
		Connected = true,
		Disconnect = function()
			if not conn.Connected then
				return
			end
			conn.Connected = false
			self._listeners[id] = nil
		end,
	}
	return conn
end

function SignalClass:Once(fn: (...any) -> ()): Connection
	local conn: Connection
	conn = self:Connect(function(...)
		conn:Disconnect()
		fn(...)
	end)
	return conn
end

function SignalClass:Fire(...: any)
	local snapshot: { (...any) -> () } = {}
	for _, fn in self._listeners do
		table.insert(snapshot, fn)
	end
	for _, fn in snapshot do
		task.spawn(fn, ...)
	end
end

function SignalClass:Wait(): ...any
	local thread = coroutine.running()
	self:Once(function(...)
		if coroutine.status(thread) == "suspended" then
			task.spawn(thread, ...)
		end
	end)
	return coroutine.yield()
end

function SignalClass:Destroy()
	table.clear(self._listeners)
end

return SignalClass
