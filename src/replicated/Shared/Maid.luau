--!strict

-- Maid / Janitor cleanup utility: tracks RBXScriptConnections, Instances, Tweens, threads,
-- cleanup functions, and nested Maids so every cutscene, UI modal, and session leaks zero memory.

export type TaskItem =
	RBXScriptConnection
	| Instance
	| (() -> ())
	| thread
	| { Destroy: (self: any) -> () }
	| { DoCleaning: (self: any) -> () }
	| { Cancel: (self: any) -> () }

export type Maid = {
	GiveTask: <T>(self: Maid, taskItem: T) -> T,
	Connect: (self: Maid, signal: RBXScriptSignal, fn: (...any) -> ()) -> RBXScriptConnection,
	Set: (self: Maid, key: string, taskItem: TaskItem?) -> (),
	DoCleaning: (self: Maid) -> (),
	Destroy: (self: Maid) -> (),
}

local MaidClass = {}
MaidClass.__index = MaidClass

local function cleanOne(item: any)
	if item == nil then
		return
	end
	local t = typeof(item)
	if t == "RBXScriptConnection" then
		if item.Connected then
			item:Disconnect()
		end
	elseif t == "Instance" then
		if item.Parent ~= nil then
			item:Destroy()
		else
			pcall(item.Destroy, item)
		end
	elseif t == "function" then
		item()
	elseif t == "thread" then
		if coroutine.status(item) ~= "dead" then
			pcall(task.cancel, item)
		end
	elseif t == "table" then
		if type(item.DoCleaning) == "function" then
			item:DoCleaning()
		elseif type(item.Destroy) == "function" then
			item:Destroy()
		elseif type(item.Cancel) == "function" then
			item:Cancel()
		end
	end
end

function MaidClass.new(): Maid
	local self = setmetatable({
		_tasks = {} :: { [any]: any },
	}, MaidClass)
	return (self :: any) :: Maid
end

function MaidClass:GiveTask<T>(taskItem: T): T
	if taskItem == nil then
		return taskItem
	end
	table.insert(self._tasks, taskItem)
	return taskItem
end

function MaidClass:Connect(signal: RBXScriptSignal, fn: (...any) -> ()): RBXScriptConnection
	local conn = signal:Connect(fn)
	table.insert(self._tasks, conn)
	return conn
end

function MaidClass:Set(key: string, taskItem: TaskItem?)
	local old = self._tasks[key]
	if old ~= nil and old ~= taskItem then
		self._tasks[key] = nil
		cleanOne(old)
	end
	if taskItem ~= nil then
		self._tasks[key] = taskItem
	end
end

function MaidClass:DoCleaning()
	local tasks = self._tasks
	for key, item in pairs(tasks) do
		if typeof(item) == "RBXScriptConnection" then
			tasks[key] = nil
			cleanOne(item)
		end
	end
	local k, v = next(tasks)
	while v ~= nil do
		tasks[k] = nil
		cleanOne(v)
		k, v = next(tasks)
	end
end

function MaidClass:Destroy()
	self:DoCleaning()
end

return MaidClass
