local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local player = Players.LocalPlayer

-- 1. Create the ScreenGui and Button automatically
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "MorphGui"
screenGui.ResetOnSpawn = false
screenGui.Parent = player:WaitForChild("PlayerGui") -- Use CoreGui if running in an executor

local morphButton = Instance.new("TextButton")
morphButton.Name = "MorphButton"
morphButton.Size = UDim2.new(0, 160, 0, 50)
morphButton.Position = UDim2.new(0.5, -80, 0.85, 0) -- Bottom center of screen
morphButton.BackgroundColor3 = Color3.fromRGB(35, 130, 255)
morphButton.TextColor3 = Color3.fromRGB(255, 255, 255)
morphButton.Font = Enum.Font.GothamBold
morphButton.TextSize = 18
morphButton.Text = "Morph Character"
morphButton.Parent = screenGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = morphButton

-- 2. Morph Function (Loads a Creator Store Model by Asset ID)
local ASSET_ID = 1141057741 -- Replace with your Creator Store model ID

local function applyMorph()
	local character = player.Character
	local rootPart = character and character:FindFirstChild("HumanoidRootPart")
	if not rootPart then return end

	-- Load the model (Works in Studio / games allowing InsertService or GetObjects)
	local success, objects = pcall(function()
		return game:GetObjects("rbxassetid://" .. tostring(ASSET_ID))
	end)

	if not success or not objects or #objects == 0 then
		morphButton.Text = "Failed to Load Model"
		return
	end

	local morphModel = objects[1]
	local currentCFrame = rootPart.CFrame

	-- Unanchor all parts in the morph
	for _, item in ipairs(morphModel:GetDescendants()) do
		if item:IsA("BasePart") then
			item.Anchored = false
			item.CanCollide = false
		end
	end

	-- Attach the morph visually to your character (Client-safe method)
	morphModel.Parent = character
	if morphModel.PrimaryPart or morphModel:FindFirstChild("HumanoidRootPart") then
		local morphRoot = morphModel.PrimaryPart or morphModel:FindFirstChild("HumanoidRootPart")
		morphModel:PivotTo(currentCFrame)

		local weld = Instance.new("WeldConstraint")
		weld.Part0 = rootPart
		weld.Part1 = morphRoot
		weld.Parent = morphRoot
	end

	-- Hide original avatar parts
	for _, part in ipairs(character:GetChildren()) do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
			part.Transparency = 1
		elseif part:IsA("Accessory") and part:FindFirstChild("Handle") then
			part.Handle.Transparency = 1
		end
	end

	morphButton.Text = "Morphed!"
end

-- 3. Connect Button Click
morphButton.MouseButton1Click:Connect(applyMorph)
