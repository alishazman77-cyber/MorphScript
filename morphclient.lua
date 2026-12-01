
--[[
    CREATOR MORPH GUI
    Location: StarterPlayer > StarterPlayerScripts
    Type: LocalScript
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("CreatorMorphRemote")

-- GUI HELPERS
local function create(className, properties, parent)
	local object = Instance.new(className)

	for property, value in pairs(properties) do
		object[property] = value
	end

	object.Parent = parent
	return object
end

local function addCorner(object, radius)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = object
end

-- SCREEN GUI
local gui = create("ScreenGui", {
	Name = "CreatorMorphGui",
	ResetOnSpawn = false,
	IgnoreGuiInset = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling
}, player:WaitForChild("PlayerGui"))

-- MAIN MORPH BUTTON
local toggle = create("TextButton", {
	Name = "MorphToggle",
	Size = UDim2.fromOffset(135, 42),
	Position = UDim2.new(0.5, -67, 0, 12),
	BackgroundColor3 = Color3.fromRGB(90, 75, 220),
	Text = "MORPH",
	TextColor3 = Color3.new(1, 1, 1),
	TextSize = 17,
	Font = Enum.Font.GothamBold,
	AutoButtonColor = true
}, gui)

addCorner(toggle, 10)

-- MAIN WINDOW
local main = create("Frame", {
	Name = "MorphWindow",
	Size = UDim2.fromOffset(440, 530),
	Position = UDim2.new(0.5, -220, 0.5, -265),
	BackgroundColor3 = Color3.fromRGB(25, 27, 39),
	BorderSizePixel = 0,
	Visible = false
}, gui)

addCorner(main, 14)

-- HEADER
local title = create("TextLabel", {
	Size = UDim2.new(1, -65, 0, 38),
	Position = UDim2.fromOffset(16, 10),
	BackgroundTransparency = 1,
	Text = "Creator Store Morphs",
	TextColor3 = Color3.new(1, 1, 1),
	TextSize = 20,
	Font = Enum.Font.GothamBold,
	TextXAlignment = Enum.TextXAlignment.Left
}, main)

local closeButton = create("TextButton", {
	Size = UDim2.fromOffset(36, 36),
	Position = UDim2.new(1, -48, 0, 10),
	BackgroundColor3 = Color3.fromRGB(190, 60, 65),
	Text = "X",
	TextColor3 = Color3.new(1, 1, 1),
	TextSize = 17,
	Font = Enum.Font.GothamBold
}, main)

addCorner(closeButton, 8)

-- SEARCH BOX
local searchBox = create("TextBox", {
	Size = UDim2.new(1, -115, 0, 38),
	Position = UDim2.fromOffset(16, 55),
	BackgroundColor3 = Color3.fromRGB(42, 45, 61),
	PlaceholderText = "Search models...",
	PlaceholderColor3 = Color3.fromRGB(170, 170, 185),
	Text = "",
	TextColor3 = Color3.new(1, 1, 1),
	TextSize = 14,
	Font = Enum.Font.Gotham,
	ClearTextOnFocus = false
}, main)

addCorner(searchBox, 8)

local searchButton = create("TextButton", {
	Size = UDim2.fromOffset(83, 38),
	Position = UDim2.new(1, -99, 0, 55),
	BackgroundColor3 = Color3.fromRGB(90, 75, 220),
	Text = "SEARCH",
	TextColor3 = Color3.new(1, 1, 1),
	TextSize = 13,
	Font = Enum.Font.GothamBold
}, main)

addCorner(searchButton, 8)

-- RESULTS SCROLLING FRAME
local resultsFrame = create("ScrollingFrame", {
	Name = "SearchResults",
	Size = UDim2.new(1, -32, 0, 320),
	Position = UDim2.fromOffset(16, 105),
	BackgroundColor3 = Color3.fromRGB(34, 36, 50),
	BorderSizePixel = 0,
	ScrollBarThickness = 5,
	CanvasSize = UDim2.new(0, 0, 0, 0)
}, main)

addCorner(resultsFrame, 9)

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 6)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = resultsFrame

local padding = Instance.new("UIPadding")
padding.PaddingTop = UDim.new(0, 7)
padding.PaddingBottom = UDim.new(0, 7)
padding.PaddingLeft = UDim.new(0, 7)
padding.PaddingRight = UDim.new(0, 7)
padding.Parent = resultsFrame

local function updateCanvas()
	resultsFrame.CanvasSize = UDim2.new(
		0, 0, 0,
		listLayout.AbsoluteContentSize.Y + 14
	)
end

listLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(updateCanvas)

-- MANUAL ASSET ID
local assetBox = create("TextBox", {
	Size = UDim2.new(1, -145, 0, 38),
	Position = UDim2.fromOffset(16, 438),
	BackgroundColor3 = Color3.fromRGB(42, 45, 61),
	PlaceholderText = "Enter Model Asset ID...",
	PlaceholderColor3 = Color3.fromRGB(170, 170, 185),
	Text = "",
	TextColor3 = Color3.new(1, 1, 1),
	TextSize = 13,
	Font = Enum.Font.Gotham,
	ClearTextOnFocus = false
}, main)

addCorner(assetBox, 8)

local idMorphButton = create("TextButton", {
	Size = UDim2.fromOffset(120, 38),
	Position = UDim2.new(1, -136, 0, 438),
	BackgroundColor3 = Color3.fromRGB(50, 155, 100),
	Text = "MORPH ID",
	TextColor3 = Color3.new(1, 1, 1),
	TextSize = 13,
	Font = Enum.Font.GothamBold
}, main)

addCorner(idMorphButton, 8)

-- STATUS LABEL
local status = create("TextLabel", {
	Size = UDim2.new(1, -32, 0, 42),
	Position = UDim2.fromOffset(16, 480),
	BackgroundTransparency = 1,
	Text = "Search for free Creator Store models!",
	TextColor3 = Color3.fromRGB(190, 195, 215),
	TextSize = 12,
	TextWrapped = true,
	Font = Enum.Font.Gotham,
	TextXAlignment = Enum.TextXAlignment.Left
}, main)

-- GUI VISIBILITY
toggle.Activated:Connect(function()
	main.Visible = not main.Visible
end)

closeButton.Activated:Connect(function()
	main.Visible = false
end)

-- CLEAR SEARCH RESULTS
local function clearResults()
	for _, child in ipairs(resultsFrame:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end

	updateCanvas()
end

local morphBusy = false

-- MORPH FUNCTION
local function morphAsset(assetId)
	if morphBusy then
		return
	end

	morphBusy = true
	status.Text = "Loading model... Please wait."

	task.spawn(function()
		local success, result = pcall(function()
			return remote:InvokeServer("Morph", assetId)
		end)

		if success and result and result.success then
			status.Text = "Successfully morphed!"

		elseif success and result then
			status.Text = result.message or "Morph failed."

		else
			status.Text = "Server error. Try again."
		end

		morphBusy = false
	end)
end

-- CREATE SEARCH RESULT BUTTONS
local function addResult(item, order)
	local name = tostring(item.Name or "Unknown Model")
	local creator = tostring(item.CreatorName or "Unknown")
	local assetId = item.AssetId

	local button = create("TextButton", {
		Name = "Result_" .. tostring(assetId),
		Size = UDim2.new(1, -2, 0, 44),
		BackgroundColor3 = Color3.fromRGB(53, 56, 76),
		Text = "  " .. string.sub(name, 1, 45)
			.. "  |  " .. string.sub(creator, 1, 20)
			.. "  •  " .. tostring(assetId),
		TextColor3 = Color3.new(1, 1, 1),
		TextSize = 12,
		Font = Enum.Font.GothamSemibold,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = order,
		AutoButtonColor = true
	}, resultsFrame)

	addCorner(button, 7)

	button.Activated:Connect(function()
		morphAsset(assetId)
	end)
end

-- SEARCH FUNCTION
local searchBusy = false

local function searchModels()
	if searchBusy then
		return
	end

	searchBusy = true
	clearResults()

	status.Text = "Searching Creator Store..."

	task.spawn(function()
		local success, result = pcall(function()
			return remote:InvokeServer("Search", searchBox.Text)
		end)

		if not success or not result then
			status.Text = "Search request failed."
			searchBusy = false
			return
		end

		if not result.success then
			status.Text = result.message or "No models found."
			searchBusy = false
			return
		end

		local results = result.results or {}

		for index, item in ipairs(results) do
			addResult(item, index)
		end

		updateCanvas()

		resultsFrame.CanvasPosition = Vector2.zero

		status.Text = result.message or "Search completed!"

		searchBusy = false
	end)
end

searchButton.Activated:Connect(searchModels)

searchBox.FocusLost:Connect(function(enterPressed)
	if enterPressed then
		searchModels()
	end
end)

-- MANUAL ASSET ID BUTTON
idMorphButton.Activated:Connect(function()
	local id = tonumber(assetBox.Text)

	if not id then
		status.Text = "Please enter a valid numeric Asset ID."
		return
	end

	morphAsset(id)
end)

-- UPDATE CAMERA AFTER MORPHING
local function updateCamera(character)
	local humanoid = character:WaitForChild("Humanoid", 10)

	if humanoid then
		local camera = workspace.CurrentCamera

		if camera then
			camera.CameraType = Enum.CameraType.Custom
			camera.CameraSubject = humanoid
		end
	end
end

player.CharacterAdded:Connect(updateCamera)

if player.Character then
	task.spawn(updateCamera, player.Character)
end

print("Creator Morph GUI loaded!")
