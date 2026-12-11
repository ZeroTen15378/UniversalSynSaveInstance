--[=[
	UniversalSynSaveInstance loader with a BetterIris GUI.

	Loads BetterIris from its own loader, then loads `saveinstance.luau` from this
	repository and drives it from a window. Nothing is saved until you press `Save`.

	```lua
	loadstring(game:HttpGet("https://raw.githubusercontent.com/ZeroTen15378/UniversalSynSaveInstance/main/loader.lua"))()
	```
]=]

local IRIS_LOADER = "https://raw.githubusercontent.com/Night5449791/BetterIris/main/loader.lua"
local USSI_SOURCE = "https://raw.githubusercontent.com/ZeroTen15378/UniversalSynSaveInstance/main/saveinstance.luau"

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

local Iris = compile(fetch(IRIS_LOADER, "BetterIris loader"), "BetterIris")
Iris.Init()

local synsaveinstance = compile(fetch(USSI_SOURCE, "saveinstance"), "saveinstance")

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

Iris:Connect(function()
	Iris.Window({ "UniversalSynSaveInstance" })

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

getgenv().Iris = Iris
getgenv().USSI = function(...)
	return synsaveinstance(...)
end
