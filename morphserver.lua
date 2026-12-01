
--[[
    CREATOR MORPH SYSTEM
    Location: ServerScriptService > MorphServer

    Searches free Creator Store models.
    Loads models and converts ordinary models into character morphs.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local InsertService = game:GetService("InsertService")
local AssetService = game:GetService("AssetService")

-- SETTINGS
local MAX_MODEL_PARTS = 200
local SEARCH_COOLDOWN = 2
local MORPH_COOLDOWN = 8
local MAX_RESULTS = 15

-- Create RemoteFunction
local remote = ReplicatedStorage:FindFirstChild("CreatorMorphRemote")

if remote and not remote:IsA("RemoteFunction") then
	remote:Destroy()
	remote = nil
end

if not remote then
	remote = Instance.new("RemoteFunction")
	remote.Name = "CreatorMorphRemote"
	remote.Parent = ReplicatedStorage
end

local lastSearch = {}
local lastMorph = {}

local function response(success, message, results)
	return {
		success = success,
		message = message,
		results = results or {}
	}
end

-- SEARCH FREE CREATOR STORE MODELS
local function searchModels(player, query)
	if typeof(query) ~= "string" then
		return response(false, "Invalid search.")
	end

	query = query:match("^%s*(.-)%s*$") or ""
	query = string.sub(query, 1, 50)

	if #query < 2 then
		return response(false, "Enter at least 2 characters.")
	end

	local now = os.clock()

	if lastSearch[player] and now - lastSearch[player] < SEARCH_COOLDOWN then
		return response(false, "Please wait before searching again.")
	end

	lastSearch[player] = now

	local success, data = pcall(function()
		return InsertService:GetFreeModelsAsync(query, 0)
	end)

	if not success then
		warn("Morph search error:", data)
		return response(false, "Search failed. Try another keyword.")
	end

	if typeof(data) ~= "table" then
		return response(false, "No search results returned.")
	end

	-- Roblox wraps the page inside another table.
	local page = data[1] or data
	local items = page.Results or {}

	local results = {}

	for _, item in ipairs(items) do
		local assetId = tonumber(item.AssetId)

		if assetId and assetId > 0 then
			table.insert(results, {
				Name = tostring(item.Name or "Unknown Model"),
				AssetId = assetId,
				CreatorName = tostring(item.CreatorName or "Unknown Creator")
			})
		end

		if #results >= MAX_RESULTS then
			break
		end
	end

	if #results == 0 then
		return response(false, "No free models found. Try another search.")
	end

	return response(true, "Found " .. #results .. " models!", results)
end

-- REMOVE SCRIPTS FROM IMPORTED MODELS
local function removeModelScripts(model)
	for _, object in ipairs(model:GetDescendants()) do
		if object:IsA("Script")
			or object:IsA("LocalScript")
			or object:IsA("ModuleScript") then

			object:Destroy()
		end
	end
end

-- CONVERT AN ASSET INTO A CHARACTER
local function prepareCharacter(model)
	local parts = {}

	for _, object in ipairs(model:GetDescendants()) do
		if object:IsA("BasePart") then
			table.insert(parts, object)
		end
	end

	if #parts == 0 then
		error("This model contains no physical parts.")
	end

	if #parts > MAX_MODEL_PARTS then
		error("This model has too many parts.")
	end

	local humanoid = model:FindFirstChildWhichIsA("Humanoid", true)

	if not humanoid then
		humanoid = Instance.new("Humanoid")
		humanoid.Parent = model
	else
		humanoid.Parent = model
	end

	local root = model:FindFirstChild("HumanoidRootPart", true)

	if root and not root:IsA("BasePart") then
		root = nil
	end

	-- Keep complete existing character rigs.
	local isRigged = humanoid and root

	if isRigged then
		root.Parent = model

		for _, part in ipairs(parts) do
			part.Anchored = false
		end

		root.CanCollide = false

	else
		-- Convert ordinary models into a rigid character.
		-- Remove old joints before creating our own welds.
		for _, object in ipairs(model:GetDescendants()) do
			if object:IsA("JointInstance")
				or object:IsA("Constraint") then

				object:Destroy()
			end
		end

		-- Create an invisible root if one doesn't exist.
		if not root then
			local boxCFrame = model:GetBoundingBox()

			root = Instance.new("Part")
			root.Name = "HumanoidRootPart"
			root.Size = Vector3.new(2, 3, 1)
			root.CFrame = boxCFrame
			root.Parent = model
		else
			root.Parent = model
			root.Name = "HumanoidRootPart"
		end

		root.Transparency = 1
		root.CastShadow = false
		root.Anchored = false
		root.CanCollide = true
		root.Massless = false

		humanoid.RequiresNeck = false
		humanoid.AutoRotate = true

		-- Attach every model part to the root.
		for _, part in ipairs(parts) do
			part.Anchored = false

			if part ~= root then
				part.CanCollide = false
				part.Massless = true

				local weld = Instance.new("WeldConstraint")
				weld.Part0 = root
				weld.Part1 = part
				weld.Parent = root
			end
		end
	end

	model.PrimaryPart = root

	humanoid.Name = "Humanoid"
	humanoid.BreakJointsOnDeath = false
	humanoid.MaxHealth = 100
	humanoid.Health = 100
	humanoid.DisplayName = "Morph"

	return humanoid, root
end

-- MORPH PLAYER
local function morphPlayer(player, rawAssetId)
	local now = os.clock()

	if lastMorph[player] and now - lastMorph[player] < MORPH_COOLDOWN then
		return response(false, "Wait a few seconds before morphing again.")
	end

	local assetId = tonumber(rawAssetId)

	if not assetId or assetId < 1 or assetId % 1 ~= 0 then
		return response(false, "Invalid Asset ID.")
	end

	lastMorph[player] = now

	-- Load the selected model.
	local loaded, model = pcall(function()
		return AssetService:LoadAssetAsync(assetId)
	end)

	if not loaded or not model then
		warn("Morph loading failed:", model)

		return response(
			false,
			"Unable to load this model. Check Third Party Asset permissions and the Asset ID."
		)
	end

	if not model:IsA("Model") then
		model:Destroy()
		return response(false, "This asset is not a model.")
	end

	-- Imported scripts are never executed.
	removeModelScripts(model)

	-- Prepare the character.
	local prepared, humanoid, root = pcall(function()
		return prepareCharacter(model)
	end)

	if not prepared then
		warn("Morph preparation failed:", humanoid)
		model:Destroy()

		return response(false, tostring(humanoid))
	end

	local oldCharacter = player.Character

	-- Save the player's current position.
	local spawnCFrame = CFrame.new(0, 10, 0)

	if oldCharacter then
		local pivotSuccess, pivot = pcall(function()
			return oldCharacter:GetPivot()
		end)

		if pivotSuccess then
			spawnCFrame = pivot
		end
	end

	-- Replace character.
	local replaced, replaceError = pcall(function()
		model.Name = player.Name
		model.Parent = workspace
		model:PivotTo(spawnCFrame)

		player.Character = model
	end)

	if not replaced then
		warn("Character replacement failed:", replaceError)
		model:Destroy()

		return response(false, "Could not replace your character.")
	end

	if oldCharacter and oldCharacter ~= model then
		oldCharacter:Destroy()
	end

	return response(true, "Successfully morphed!")
end

-- REMOTE HANDLER
remote.OnServerInvoke = function(player, action, value)
	if action == "Search" then
		return searchModels(player, value)

	elseif action == "Morph" then
		return morphPlayer(player, value)
	end

	return response(false, "Unknown request.")
end

Players.PlayerRemoving:Connect(function(player)
	lastSearch[player] = nil
	lastMorph[player] = nil
end)

print("Creator Morph System loaded!")