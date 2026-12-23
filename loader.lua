--[=[
	UniversalSynSaveInstance loader with a BetterIris GUI.

	Loads BetterIris from its own loader, then loads `saveinstance.luau` from this
	repository and drives it from a window. Nothing is saved until you press `Save`.

	```lua
	loadstring(game:HttpGet("https://raw.githubusercontent.com/ZeroTen15378/UniversalSynSaveInstance/main/loader.lua"))()
	```
]=]

local irisLoader = "https://raw.githubusercontent.com/Night5449791/BetterIris/main/loader.lua"
local ussiSource = "https://raw.githubusercontent.com/ZeroTen15378/UniversalSynSaveInstance/main/saveinstance.luau"

local function fetch(url, label)
	local ok, body = pcall(game.HttpGet, game, url, true)
	if not ok then
		error(("USSI loader: could not fetch the %s: %s"):format(label, tostring(body)), 0)
	end
	if type(body) ~= "string" or body == "" then
		error(("USSI loader: empty response for the %s"):format(label), 0)
	end
	return body
end

local function compile(source, name)
	local chunk, compileError = loadstring(source, "=" .. name)
	if not chunk then
		error(("USSI loader: %s failed to compile: %s"):format(name, tostring(compileError)), 0)
	end

	local ok, result = pcall(chunk)
	if not ok then
		error(("USSI loader: %s failed to load: %s"):format(name, tostring(result)), 0)
	end
	return result
end

local globalEnv = getgenv and getgenv() or _G or shared
local windowTitle = "UniversalSynSaveInstance"

-- * Reloading the loader must not leave the old BetterIris loop and windows running.
local previousWindow = globalEnv.USSI_Window
if previousWindow and previousWindow.state then
	local position = previousWindow.state.position
	local size = previousWindow.state.size
	if position and size then
		globalEnv.USSI_WindowState = { position = position.value, size = size.value }
	end
end

local function isOwnIrisRoot(instance)
	if instance.Name == "USSI_Iris_Root" then
		return true
	end
	if instance.Name ~= "Iris_Root" then
		return false
	end
	for _, descendant in ipairs(instance:GetDescendants()) do
		if descendant:IsA("TextLabel") and descendant.Name == "Title" and descendant.Text == windowTitle then
			return true
		end
	end
	return false
end

local player = game:GetService("Players").LocalPlayer
local playerGui = player and player:FindFirstChild("PlayerGui")
local ownRoots = {}
if playerGui then
	for _, child in ipairs(playerGui:GetChildren()) do
		if isOwnIrisRoot(child) then
			table.insert(ownRoots, child)
		end
	end
end

local previousIris = globalEnv.USSI_Iris
if not previousIris and #ownRoots > 0 then
	local sharedIris = globalEnv.Iris
	if type(sharedIris) == "table" and type(sharedIris.Shutdown) == "function" then
		previousIris = sharedIris
	end
end
if previousIris and type(previousIris.Shutdown) == "function" then
	pcall(previousIris.Shutdown)
end
for _, root in ipairs(ownRoots) do
	if root.Parent then
		root:Destroy()
	end
end
globalEnv.USSI_Iris = nil
globalEnv.USSI_Window = nil

local Iris = compile(fetch(irisLoader, "BetterIris loader"), "BetterIris")
Iris.Init()
globalEnv.USSI_Iris = Iris
if Iris.Internal and Iris.Internal._rootInstance then
	Iris.Internal._rootInstance.Name = "USSI_Iris_Root"
end

local synsaveinstance = compile(fetch(ussiSource, "saveinstance"), "saveinstance")

local mode = Iris.State("optimized")
local filePath = Iris.State("")
local binary = Iris.State(true)
local decompile = Iris.State(true)
local isolatePlayers = Iris.State(false)
local savePlayerCharacters = Iris.State(false)
local resume = Iris.State(false)
local status = Iris.State("Ready.")
local running = Iris.State(false)

local function collectOptions()
	local options = {
		mode = mode:get(),
		Binary = binary:get(),
		Decompile = decompile:get(),
		IsolatePlayers = isolatePlayers:get(),
		SavePlayerCharacters = savePlayerCharacters:get(),
		Resume = resume:get(),
		ShowStatus = true,
	}

	if filePath:get() ~= "" then
		options.FilePath = filePath:get()
	end
	return options
end

local restoredWindow = false

Iris:Connect(function()
	local window = Iris.Window({ windowTitle })
	globalEnv.USSI_Window = window

	local windowState = window.state
	if windowState and windowState.position and windowState.size then
		if not restoredWindow then
			restoredWindow = true
			local viewport = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
			if viewport.X <= 0 or viewport.Y <= 0 then
				viewport = Vector2.new(1280, 720)
			end
			local saved = globalEnv.USSI_WindowState
			local size = saved and saved.size or Vector2.new(400, 300)
			local maxWidth = math.max(120, viewport.X - 20)
			local maxHeight = math.max(80, viewport.Y - 20)
			size = Vector2.new(math.min(math.max(size.X, 120), maxWidth), math.min(math.max(size.Y, 80), maxHeight))
			local position = saved and saved.position or Vector2.new(150, 250)
			position = Vector2.new(
				math.clamp(position.X, 0, math.max(0, viewport.X - size.X)),
				math.clamp(position.Y, 0, math.max(0, viewport.Y - size.Y))
			)
			if windowState.size.value ~= size then
				windowState.size:set(size)
			end
			if windowState.position.value ~= position then
				windowState.position:set(position)
			end
		end

		local pos, size = windowState.position.value, windowState.size.value
		local saved = globalEnv.USSI_WindowState
		if not saved or saved.position ~= pos or saved.size ~= size then
			globalEnv.USSI_WindowState = { position = pos, size = size }
		end
	end

		Iris.Text({ "Save what" })
		Iris.Combo({ "Mode" }, { index = mode })
			Iris.Selectable({ "optimized: the main services", "optimized" }, { index = mode })
			Iris.Selectable({ "full: everything under game", "full" }, { index = mode })
			Iris.Selectable({ "scripts: parts that hold a script", "scripts" }, { index = mode })
		Iris.End()

		Iris.InputText({ "File name", "auto" }, { text = filePath })

		Iris.Checkbox({ "Binary file (.rbxl / .rbxm)" }, { isChecked = binary })
		Iris.Checkbox({ "Decompile scripts" }, { isChecked = decompile })
		Iris.Checkbox({ "Isolate players into a Players folder" }, { isChecked = isolatePlayers })
		Iris.Checkbox({ "Save player characters" }, { isChecked = savePlayerCharacters })
		Iris.Checkbox({ "Skip objects that crashed an earlier save" }, { isChecked = resume })

		Iris.Text({ status:get() })

		if Iris.Button({ "Save" }).clicked() and not running:get() then
			running:set(true)
			status:set("Saving...")
			task.spawn(function()
				local ok, err = pcall(synsaveinstance, collectOptions())
				running:set(false)
				status:set(ok and "Saved." or ("Failed: " .. tostring(err)))
			end)
		end

	Iris.End()
end)

globalEnv.Iris = Iris
globalEnv.USSI = function(...)
	return synsaveinstance(...)
end
