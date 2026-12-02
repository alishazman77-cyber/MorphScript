
--[[
    CREATOR MORPH SYSTEM
    ONE-PASTE INSTALLER

    Run in Roblox Studio Command Bar,
    while NOT playing the game.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local StarterPlayer = game:GetService("StarterPlayer")

local StarterPlayerScripts =
    StarterPlayer:WaitForChild("StarterPlayerScripts")

-- Remove old installation
local oldRemote = ReplicatedStorage:FindFirstChild("CreatorMorphFunction")
if oldRemote then
    oldRemote:Destroy()
end

local oldServer = ServerScriptService:FindFirstChild("CreatorMorphServer")
if oldServer then
    oldServer:Destroy()
end

local oldClient = StarterPlayerScripts:FindFirstChild("CreatorMorphClient")
if oldClient then
    oldClient:Destroy()
end

-- Remote communication
local remote = Instance.new("RemoteFunction")
remote.Name = "CreatorMorphFunction"
remote.Parent = ReplicatedStorage

-- SERVER SCRIPT
local serverSource = [==[

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local AssetService = game:GetService("AssetService")

local remote = ReplicatedStorage:WaitForChild("CreatorMorphFunction")

local lastSearch = {}
local lastMorph = {}

local function response(success, message, extra)
    local result = {
        ok = success,
        message = message
    }

    if extra then
        for key, value in pairs(extra) do
            result[key] = value
        end
    end

    return result
end

-- CREATOR STORE SEARCH
local function searchModels(query)

    if type(query) ~= "string" then
        return response(false, "Invalid search.")
    end

    query = string.sub(query, 1, 60)

    if #query < 2 then
        return response(false, "Enter at least 2 characters.")
    end

    local url =
        "https://apis.roblox.com/toolbox-service/v2/assets:search"
        .. "?searchCategoryType=Model"
        .. "&query=" .. HttpService:UrlEncode(query)
        .. "&maxPageSize=12"
        .. "&sortCategory=Relevance"
        .. "&sortDirection=Descending"
        .. "&searchView=Full"

    local success, decoded = pcall(function()
        local body = HttpService:GetAsync(url)
        return HttpService:JSONDecode(body)
    end)

    if not success then
        return response(
            false,
            "Search failed. Check HTTP Requests. " .. tostring(decoded)
        )
    end

    local assets = decoded.creatorStoreAssets or decoded.data

    if type(assets) ~= "table" then
        return response(false, "Unexpected Creator Store response.")
    end

    local results = {}

    for _, entry in ipairs(assets) do

        local asset = entry.asset or entry
        local assetId = tonumber(asset.id or entry.id)

        if assetId then

            local name = asset.name or "Unnamed Model"

            local creator = "Unknown Creator"

            if type(entry.creator) == "table" then
                creator = entry.creator.name or creator
            end

            table.insert(results, {
                id = assetId,
                name = tostring(name),
                creator = tostring(creator)
            })
        end

    end

    return response(
        true,
        "Found " .. #results .. " models.",
        {results = results}
    )
end

-- REMOVE MODEL SCRIPTS
local function removeModelScripts(model)

    for _, object in ipairs(model:GetDescendants()) do

        if object:IsA("Script")
            or object:IsA("LocalScript")
            or object:IsA("ModuleScript") then

            object:Destroy()
        end

    end
end

local function getHumanoid(model)
    return model:FindFirstChildWhichIsA("Humanoid", true)
end

local function getRoot(model)
    local root = model:FindFirstChild("HumanoidRootPart", true)

    if root and root:IsA("BasePart") then
        return root
    end

    return nil
end

local function isCharacterRig(model)
    return getHumanoid(model) ~= nil
        and getRoot(model) ~= nil
end

-- FIND A MODEL INSIDE THE LOADED ASSET
local function findModel(loaded)

    if isCharacterRig(loaded) then
        return loaded
    end

    for _, object in ipairs(loaded:GetDescendants()) do

        if object:IsA("Model") and isCharacterRig(object) then
            return object
        end

    end

    return loaded
end

-- PREPARE MODEL AS A CHARACTER
local function prepareCharacter(model)

    local humanoid = getHumanoid(model)
    local root = getRoot(model)

    local parts = {}

    for _, object in ipairs(model:GetDescendants()) do
        if object:IsA("BasePart") then
            table.insert(parts, object)
        end
    end

    if #parts == 0 then
        return false, "This model has no usable parts."
    end

    -- If it already has a compatible character rig,
    -- preserve its existing body joints.
    if humanoid and root then

        if humanoid.Parent ~= model then
            humanoid.Parent = model
        end

        for _, part in ipairs(parts) do
            part.Anchored = false
        end

        model.PrimaryPart = root

        return true, humanoid, root
    end

    -- Otherwise, make a basic controllable character.
    -- Old joints are removed because the replacement
    -- uses a simple welded assembly.

    for _, object in ipairs(model:GetDescendants()) do

        if object:IsA("JointInstance")
            or object:IsA("WeldConstraint") then

            object:Destroy()
        end

    end

    local modelPivot = model:GetPivot()

    if not humanoid then
        humanoid = Instance.new("Humanoid")
        humanoid.Parent = model
    elseif humanoid.Parent ~= model then
        humanoid.Parent = model
    end

    if not root then

        root = Instance.new("Part")
        root.Name = "HumanoidRootPart"
        root.Size = Vector3.new(2, 2, 1)
        root.Transparency = 1
        root.CanCollide = true
        root.CanTouch = false
        root.CanQuery = false
        root.Anchored = false
        root.CFrame = modelPivot
        root.Parent = model

    end

    root.CanCollide = true
    root.Anchored = false
    root.Massless = false

    for _, part in ipairs(parts) do

        if part ~= root then

            part.Anchored = false
            part.CanCollide = false
            part.Massless = true

            local weld = Instance.new("WeldConstraint")
            weld.Part0 = root
            weld.Part1 = part
            weld.Parent = root

        end

    end

    model.PrimaryPart = root

    return true, humanoid, root
end

-- MORPH PLAYER
local function morphPlayer(player, id)

    id = tonumber(id)

    if not id or id <= 0 or id % 1 ~= 0
        or id > 9007199254740991 then

        return response(false, "Enter a valid numeric ModelID.")
    end

    local oldCharacter = player.Character

    local spawnPivot = CFrame.new(0, 6, 0)

    if oldCharacter then
        pcall(function()
            spawnPivot = oldCharacter:GetPivot()
        end)
    end

    -- Load model from Creator Store
    local success, loaded = pcall(function()
        return AssetService:LoadAssetAsync(id)
    end)

    if not success or not loaded then
        return response(
            false,
            "Model loading failed. Check the ID and asset permissions. "
            .. tostring(loaded)
        )
    end

    if not loaded:IsA("Model") then
        loaded:Destroy()
        return response(false, "The asset is not a Model.")
    end

    local model = findModel(loaded)

    -- Detach nested character models if necessary.
    if model ~= loaded then
        model.Parent = nil
        loaded:Destroy()
    end

    -- Never run scripts supplied inside a downloaded model.
    removeModelScripts(model)

    local prepared, humanoid, root = prepareCharacter(model)

    if not prepared then
        model:Destroy()
        return response(false, humanoid)
    end

    -- Place the new character.
    model.Name = player.Name
    model:PivotTo(spawnPivot)
    model.Parent = workspace

    humanoid.PlatformStand = false
    humanoid.Sit = false
    humanoid.Health = humanoid.MaxHealth

    player.Character = model

    pcall(function()
        root:SetNetworkOwner(player)
    end)

    -- Remove old character after replacement.
    if oldCharacter and oldCharacter ~= model then

        task.delay(0.25, function()

            if oldCharacter.Parent then
                oldCharacter:Destroy()
            end

        end)

    end

    return response(true, "Successfully morphed! ModelID: " .. id)
end

remote.OnServerInvoke = function(player, action, value)

    if action == "Search" then

        local now = os.clock()

        if now - (lastSearch[player] or 0) < 1.5 then
            return response(false, "Please wait before searching again.")
        end

        lastSearch[player] = now

        return searchModels(value)

    elseif action == "Morph" then

        local now = os.clock()

        if now - (lastMorph[player] or 0) < 2 then
            return response(false, "Please wait before morphing again.")
        end

        lastMorph[player] = now

        return morphPlayer(player, value)

    end

    return response(false, "Unknown action.")
end

Players.PlayerRemoving:Connect(function(player)
    lastSearch[player] = nil
    lastMorph[player] = nil
end)

print("Creator Morph Server loaded.")

]==]

-- CLIENT SCRIPT
local clientSource = [==[

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("CreatorMorphFunction")

local gui = Instance.new("ScreenGui")
gui.Name = "CreatorMorphGUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 100
gui.Parent = player:WaitForChild("PlayerGui")

local function create(class, parent, properties)

    local object = Instance.new(class)

    for key, value in pairs(properties) do
        object[key] = value
    end

    object.Parent = parent

    return object
end

local function round(object, radius)
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, radius)
    corner.Parent = object
end

local function button(parent, text, position, size, color)

    local object = create("TextButton", parent, {
        Text = text,
        Position = position,
        Size = size,
        BackgroundColor3 = color,
        TextColor3 = Color3.fromRGB(255, 255, 255),
        Font = Enum.Font.GothamBold,
        TextSize = 13,
        BorderSizePixel = 0,
        AutoButtonColor = true
    })

    round(object, 8)

    return object
end

-- TOP MORPH BUTTON
local toggleButton = button(
    gui,
    "MORPH  ▲",
    UDim2.fromOffset(18, 85),
    UDim2.fromOffset(125, 38),
    Color3.fromRGB(65, 105, 225)
)

-- MAIN WINDOW
local frame = create("Frame", gui, {
    Name = "MorphWindow",
    Position = UDim2.fromOffset(18, 130),
    Size = UDim2.fromOffset(340, 475),
    BackgroundColor3 = Color3.fromRGB(25, 27, 35),
    BorderSizePixel = 0,
    Visible = true
})

round(frame, 12)

local outline = Instance.new("UIStroke")
outline.Color = Color3.fromRGB(75, 85, 115)
outline.Thickness = 1
outline.Parent = frame

-- HEADER
create("TextLabel", frame, {
    Text = "CREATOR MORPH",
    Position = UDim2.fromOffset(15, 9),
    Size = UDim2.fromOffset(300, 27),
    BackgroundTransparency = 1,
    TextColor3 = Color3.fromRGB(255, 255, 255),
    Font = Enum.Font.GothamBold,
    TextSize = 19,
    TextXAlignment = Enum.TextXAlignment.Left
})

create("TextLabel", frame, {
    Text = "Search Creator Store models or use ModelID.",
    Position = UDim2.fromOffset(15, 37),
    Size = UDim2.fromOffset(310, 20),
    BackgroundTransparency = 1,
    TextColor3 = Color3.fromRGB(165, 170, 185),
    Font = Enum.Font.Gotham,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left
})

-- SEARCH BOX
local searchBox = create("TextBox", frame, {
    PlaceholderText = "Search models...",
    Text = "",
    Position = UDim2.fromOffset(14, 70),
    Size = UDim2.fromOffset(218, 38),
    BackgroundColor3 = Color3.fromRGB(42, 45, 57),
    TextColor3 = Color3.fromRGB(255, 255, 255),
    PlaceholderColor3 = Color3.fromRGB(155, 160, 175),
    Font = Enum.Font.Gotham,
    TextSize = 13,
    ClearTextOnFocus = false,
    BorderSizePixel = 0
})

round(searchBox, 8)

local searchButton = button(
    frame,
    "SEARCH",
    UDim2.fromOffset(240, 70),
    UDim2.fromOffset(86, 38),
    Color3.fromRGB(65, 105, 225)
)

-- RESULTS LABEL
create("TextLabel", frame, {
    Text = "SEARCH RESULTS",
    Position = UDim2.fromOffset(15, 117),
    Size = UDim2.fromOffset(300, 18),
    BackgroundTransparency = 1,
    TextColor3 = Color3.fromRGB(185, 190, 205),
    Font = Enum.Font.GothamBold,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left
})

-- RESULTS SCROLLING FRAME
local results = create("ScrollingFrame", frame, {
    Position = UDim2.fromOffset(14, 140),
    Size = UDim2.fromOffset(312, 225),
    BackgroundColor3 = Color3.fromRGB(34, 36, 46),
    BorderSizePixel = 0,
    ScrollBarThickness = 5,
    CanvasSize = UDim2.fromOffset(0, 0)
})

round(results, 8)

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = results

local padding = Instance.new("UIPadding")
padding.PaddingTop = UDim.new(0, 7)
padding.PaddingLeft = UDim.new(0, 7)
padding.PaddingRight = UDim.new(0, 7)
padding.PaddingBottom = UDim.new(0, 7)
padding.Parent = results

layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
    results.CanvasSize = UDim2.fromOffset(
        0,
        layout.AbsoluteContentSize.Y + 15
    )
end)

-- MODEL ID SECTION AT BOTTOM
create("TextLabel", frame, {
    Text = "MODEL ID",
    Position = UDim2.fromOffset(15, 373),
    Size = UDim2.fromOffset(300, 18),
    BackgroundTransparency = 1,
    TextColor3 = Color3.fromRGB(185, 190, 205),
    Font = Enum.Font.GothamBold,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left
})

local idBox = create("TextBox", frame, {
    PlaceholderText = "Enter ModelID...",
    Text = "",
    Position = UDim2.fromOffset(14, 395),
    Size = UDim2.fromOffset(190, 38),
    BackgroundColor3 = Color3.fromRGB(42, 45, 57),
    TextColor3 = Color3.fromRGB(255, 255, 255),
    PlaceholderColor3 = Color3.fromRGB(155, 160, 175),
    Font = Enum.Font.Gotham,
    TextSize = 13,
    ClearTextOnFocus = false,
    BorderSizePixel = 0
})

round(idBox, 8)

local morphButton = button(
    frame,
    "MORPH",
    UDim2.fromOffset(211, 395),
    UDim2.fromOffset(115, 38),
    Color3.fromRGB(35, 155, 100)
)

-- STATUS
local status = create("TextLabel", frame, {
    Text = "Ready.",
    Position = UDim2.fromOffset(14, 441),
    Size = UDim2.fromOffset(312, 25),
    BackgroundTransparency = 1,
    TextColor3 = Color3.fromRGB(170, 185, 200),
    Font = Enum.Font.Gotham,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextWrapped = true
})

local function setStatus(message, isError)

    status.Text = tostring(message)

    if isError then
        status.TextColor3 = Color3.fromRGB(255, 105, 105)
    else
        status.TextColor3 = Color3.fromRGB(110, 220, 155)
    end

end

local function invokeServer(action, value)

    local success, result = pcall(function()
        return remote:InvokeServer(action, value)
    end)

    if not success then
        return {
            ok = false,
            message = tostring(result)
        }
    end

    return result
end

-- CLEAR OLD SEARCH RESULTS
local function clearResults()

    for _, child in ipairs(results:GetChildren()) do

        if child:IsA("TextButton") then
            child:Destroy()
        end

    end

end

-- MORPH USING MODEL ID
local morphBusy = false

local function morphById(id)

    id = tostring(id or ""):match("^%s*(%d+)%s*$")

    if not id then
        setStatus("Please enter a numeric ModelID.", true)
        return
    end

    if morphBusy then
        return
    end

    morphBusy = true
    morphButton.Text = "LOADING..."
    setStatus("Loading model...", false)

    task.spawn(function()

        local result = invokeServer("Morph", id)

        if result and result.ok then
            setStatus(result.message, false)
        else
            setStatus(
                result and result.message or "Morph failed.",
                true
            )
        end

        morphButton.Text = "MORPH"
        morphBusy = false

    end)

end

-- SEARCH BUTTON
local searchBusy = false

local function searchModels()

    if searchBusy then
        return
    end

    if searchBox.Text:gsub("%s", "") == "" then
        setStatus("Enter a model name first.", true)
        return
    end

    searchBusy = true
    searchButton.Text = "..."
    clearResults()

    setStatus("Searching Creator Store...", false)

    task.spawn(function()

        local result = invokeServer("Search", searchBox.Text)

        if not result or not result.ok then

            setStatus(
                result and result.message or "Search failed.",
                true
            )

        else

            local models = result.results or {}

            setStatus(result.message, false)

            for index, model in ipairs(models) do

                local row = button(
                    results,
                    model.name .. "\nID: " .. tostring(model.id)
                        .. " | " .. model.creator,
                    UDim2.fromOffset(0, 0),
                    UDim2.new(1, 0, 0, 49),
                    Color3.fromRGB(48, 53, 70)
                )

                row.LayoutOrder = index
                row.TextSize = 11
                row.TextWrapped = true
                row.TextXAlignment = Enum.TextXAlignment.Left

                row.Activated:Connect(function()

                    idBox.Text = tostring(model.id)

                    setStatus(
                        "Selected " .. model.name .. ". Press MORPH.",
                        false
                    )

                end)

            end

        end

        searchButton.Text = "SEARCH"
        searchBusy = false

    end)

end

searchButton.Activated:Connect(searchModels)

searchBox.FocusLost:Connect(function(enterPressed)

    if enterPressed then
        searchModels()
    end

end)

morphButton.Activated:Connect(function()
    morphById(idBox.Text)
end)

idBox.FocusLost:Connect(function(enterPressed)

    if enterPressed then
        morphById(idBox.Text)
    end

end)

-- TOGGLE GUI
toggleButton.Activated:Connect(function()

    frame.Visible = not frame.Visible

    if frame.Visible then
        toggleButton.Text = "MORPH  ▲"
    else
        toggleButton.Text = "MORPH  ▼"
    end

end)

print("Creator Morph GUI loaded.")

]==]

-- INSTALL SERVER SCRIPT
local serverScript = Instance.new("Script")
serverScript.Name = "CreatorMorphServer"
serverScript.Source = serverSource
serverScript.Parent = ServerScriptService

-- INSTALL CLIENT SCRIPT
local clientScript = Instance.new("LocalScript")
clientScript.Name = "CreatorMorphClient"
clientScript.Source = clientSource
clientScript.Parent = StarterPlayerScripts

print("--------------------------------------")
print("CREATOR MORPH SYSTEM INSTALLED!")
print("Server: ServerScriptService")
print("Client: StarterPlayerScripts")
print("Remote: ReplicatedStorage")
print("Press Play to test.")
print("--------------------------------------")
