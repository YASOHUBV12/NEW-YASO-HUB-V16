--[[                              
                                           .·´`·.
                               .·´`·´`´     ·´.`
                          ..·´                '..
                      .·´,·´        . .  ::::::::`·.
                  .·´`·´        .·´,.`. `·.. ::::::: `·..
              .·´           .·´.  /..´.·` .` .:::::::::  `·.
          .·´           .·´ .'. `·-·´ . ´  `  .`·.::::::::.·´.'
      .·´           . ´ .·´     `·-·´          `·.`·.,.·´.·´
  .·´           . ´ .·´        Y  A  S  O   `·.'.·´
 ,.`.,     .·´  ·´
  `·..·` ·´ .·´
      ` ·' ´

]]

local function DisableDangerousFunctions()
    local stealingFunctions = {
        "dump", "decompile", "getconstants", "getupvalues",
        "getinfo", "getgc", "getgenv", "getrenv", "getreg",
        "getfenv", "setfenv", "getmetatable", "setmetatable",
        "getrawmetatable", "setrawmetatable", "hookfunction",
        "hookmetamethod", "newcclosure", "clonefunction",
        "getrunningscripts", "getloadedmodules", "getscripts",
        "getinstances", "gethui", "getnilinstances",
        "getconnections", "getthreadidentity", "setthreadidentity",
        "setreadonly", "makereadonly", "make_writeable",
        "iscclosure", "is_synapse_function", "checkclosure"
    }
    
    for _, funcName in ipairs(stealingFunctions) do
        pcall(function()
            if _G[funcName] then
                _G[funcName] = function(...)
                    if funcName == "getgc" then
                        return {}
                    elseif funcName == "getscripts" then
                        return {}
                    elseif funcName == "getinstances" then
                        return {}
                    elseif funcName == "getconstants" then
                        return {"Protected", "Encrypted", "V3"}
                    elseif funcName == "getupvalues" then
                        return {}
                    elseif funcName == "getgenv" then
                        return {}
                    else
                        return nil
                    end
                end
                
                if setreadonly then
                    pcall(function()
                        setreadonly(_G[funcName], true)
                    end)
                end
            end
        end)
        
        pcall(function()
            local env = getfenv()
            if env and env[funcName] then
                env[funcName] = nil
            end
        end)
    end
    
    pcall(function()
        if getgenv then
            getgenv = function()
                return {}
            end
            if setreadonly then
                setreadonly(getgenv, true)
            end
        end
    end)
    
    pcall(function()
        local mt = getmetatable(_G) or {}
        mt.__newindex = function(t, k, v)
            local dangerous = {"getgc", "getscripts", "getgenv", "decompile", "getrenv", "hookfunction", "getrawmetatable", "setrawmetatable"}
            for _, name in ipairs(dangerous) do
                if k == name then
                    return
                end
            end
            rawset(t, k, v)
        end
        setmetatable(_G, mt)
    end)
end

DisableDangerousFunctions()

;(function()
    print("✅ تم تشغيل YASO FLING")

local Players = game:GetService("Players")
local GuiService = game:GetService("GuiService")
local CoreGui = game:GetService("CoreGui")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local player = Players.LocalPlayer

pcall(function()
    game:GetService("StarterGui").RtlTextSupport = Enum.RtlTextSupport.Enabled
end)

local FLING_POWER = 9e7
local SPIN_POWER  = 9e8
local MAP_MARGIN  = 500
local FLING_COOLDOWN = 3
local enabled = false
local isStopped = false
local selectedTargets = {}
local flingCooldown = {}
local originalFallenPartsDestroyHeight = workspace.FallenPartsDestroyHeight
local savedPosition = nil -- لحفظ آخر موقع قبل الفلنق
local groundPart = nil -- الجزء الذي سيوضع تحت اللاعب

pcall(function() workspace.StreamingEnabled = false end)
pcall(function() GuiService:SetGameplayPausedNotificationEnabled(false) end)

if getgenv()._yasoGui then pcall(function() getgenv()._yasoGui:Destroy() end) end
if getgenv()._yasoThread then pcall(task.cancel, getgenv()._yasoThread) end
getgenv()._yasoThread = nil

local function MakeRound(obj, amount)
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, amount or 8)
    corner.Parent = obj
end

local function AddAnimatedWhiteStroke(obj, thickness, speed)
    thickness = thickness or 3
    speed = speed or 60
    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(255, 255, 255)
    stroke.Thickness = thickness
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Parent = obj
    local grad = Instance.new("UIGradient")
    grad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(180, 180, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 255, 255)),
    })
    grad.Rotation = 0
    grad.Parent = stroke
    task.spawn(function()
        while stroke and stroke.Parent do
            grad.Rotation = (tick() * speed) % 360
            task.wait(0.02)
        end
    end)
    return stroke
end

local function AddRotatingGradient(button, speed, color1, color2)
    speed = speed or 50
    color1 = color1 or Color3.fromRGB(255, 255, 255)
    color2 = color2 or Color3.fromRGB(200, 200, 255)
    for _, child in pairs(button:GetChildren()) do
        if child:IsA("UIGradient") then child:Destroy() end
    end
    local gradient = Instance.new("UIGradient")
    gradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, color1),
        ColorSequenceKeypoint.new(0.3, color2),
        ColorSequenceKeypoint.new(0.5, color1),
        ColorSequenceKeypoint.new(0.7, color2),
        ColorSequenceKeypoint.new(1, color1)
    })
    gradient.Rotation = 0
    gradient.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0),
        NumberSequenceKeypoint.new(0.5, 0.4),
        NumberSequenceKeypoint.new(1, 0)
    })
    gradient.Parent = button
    task.spawn(function()
        while button and button.Parent do
            gradient.Rotation = (tick() * speed) % 360
            task.wait(0.02)
        end
    end)
    return gradient
end

local mapBounds = nil
local mapBoundsLastUpdate = 0

local function getMapBounds()
    local now = os.clock()
    if mapBounds and now - mapBoundsLastUpdate < 5 then return mapBounds end

    local minX, maxX = math.huge, -math.huge
    local minY, maxY = math.huge, -math.huge
    local minZ, maxZ = math.huge, -math.huge
    local found = false

    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("BasePart") and obj.Anchored then
            local pos, size = obj.Position, obj.Size
            minX = math.min(minX, pos.X - size.X / 2)
            maxX = math.max(maxX, pos.X + size.X / 2)
            minY = math.min(minY, pos.Y - size.Y / 2)
            maxY = math.max(maxY, pos.Y + size.Y / 2)
            minZ = math.min(minZ, pos.Z - size.Z / 2)
            maxZ = math.max(maxZ, pos.Z + size.Z / 2)
            found = true
        end
    end

    if not found then return nil end

    mapBounds = {
        minX = minX, maxX = maxX,
        minY = minY, maxY = maxY,
        minZ = minZ, maxZ = maxZ,
        center = Vector3.new((minX+maxX)/2, (minY+maxY)/2, (minZ+maxZ)/2),
    }
    mapBoundsLastUpdate = now
    return mapBounds
end

local function isFlying(targetChar)
    local hum = targetChar:FindFirstChildOfClass("Humanoid")
    local hrp = targetChar:FindFirstChild("HumanoidRootPart")
        or targetChar:FindFirstChild("Torso")
        or targetChar:FindFirstChild("UpperTorso")
    if not hum or not hrp then return false end

    local bounds = getMapBounds()
    if bounds then
        local p = hrp.Position
        local outsideX = p.X < bounds.minX - MAP_MARGIN or p.X > bounds.maxX + MAP_MARGIN
        local outsideZ = p.Z < bounds.minZ - MAP_MARGIN or p.Z > bounds.maxZ + MAP_MARGIN
        local outsideY = p.Y > bounds.maxY + MAP_MARGIN
        if outsideX or outsideZ or outsideY then return true end
    end

    if hum.FloorMaterial == Enum.Material.Air then return true end
    if hrp.AssemblyLinearVelocity.Magnitude > 100 then return true end
    if hrp.AssemblyLinearVelocity.Y > 20 then return true end
    return false
end

local function isOnCooldown(p)
    local t = flingCooldown[p]
    if not t then return false end
    if os.clock() - t > FLING_COOLDOWN then
        flingCooldown[p] = nil
        return false
    end
    return true
end

local function markFlinged(p)
    flingCooldown[p] = os.clock()
end

-- ========================================================
-- دالة حفظ الموقع قبل الفلنق
-- ========================================================
local function saveCurrentPosition()
    if player.Character then
        local hrp = player.Character:FindFirstChild("HumanoidRootPart")
        if hrp then
            savedPosition = hrp.CFrame
        end
    end
end

-- ========================================================
-- دالة إيقاف اللاعب تماماً وإعادته للموقع المحفوظ
-- ========================================================
local function forceStopFling()
    if player.Character then
        local hrp = player.Character:FindFirstChild("HumanoidRootPart")
        local hum = player.Character:FindFirstChildOfClass("Humanoid")
        
        -- 1. تدمير أي BodyVelocity أو BodyGyro متبقي
        if hrp then
            for _, child in ipairs(hrp:GetChildren()) do
                if child:IsA("BodyVelocity") or child:IsA("BodyGyro") or child:IsA("BodyAngularVelocity") then
                    child:Destroy()
                end
            end
        end
        
        -- 2. تصفير جميع السرعات
        if hrp then
            hrp.Velocity = Vector3.new(0, 0, 0)
            hrp.RotVelocity = Vector3.new(0, 0, 0)
            hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
            hrp.AssemblyAngularVelocity = Vector3.new(0, 0, 0)
        end
        
        -- 3. إعادة اللاعب إلى آخر موقع محفوظ (فوق الأرض بقليل)
        if savedPosition and hrp then
            local finalPos = savedPosition + Vector3.new(0, 3, 0) -- رفع اللاعب 3 وحدات لضمان عدم التداخل مع الأرض
            player.Character:SetPrimaryPartCFrame(finalPos)
            if hum then
                hum.PlatformStand = false
                hum:ChangeState(Enum.HumanoidStateType.GettingUp)
            end
            task.wait(0.1)
            hrp.Velocity = Vector3.new(0, 0, 0)
            hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
        end
        
        -- 4. إنشاء Part شفاف تحت اللاعب لضمان وقوفه على الأرض
        if groundPart then
            groundPart:Destroy()
            groundPart = nil
        end
        
        if hrp then
            local part = Instance.new("Part")
            part.Size = Vector3.new(4, 0.2, 4)
            part.Position = hrp.Position - Vector3.new(0, 3.5, 0) -- وضعه تحت القدمين
            part.Anchored = true
            part.CanCollide = true
            part.Transparency = 0.5
            part.Material = Enum.Material.SmoothPlastic
            part.Color = Color3.fromRGB(0, 255, 0) -- لون أخضر شفاف للتأكد من رؤيته
            part.Name = "YASO_GroundPart"
            part.Parent = workspace
            groundPart = part
            
            -- التأكد من أن اللاعب يقف على هذا الجزء
            task.wait(0.2)
            if hrp and groundPart then
                hrp.CFrame = CFrame.new(groundPart.Position + Vector3.new(0, 3.6, 0))
            end
        end
    end
    
    -- 5. إعادة FallenPartsDestroyHeight
    pcall(function() workspace.FallenPartsDestroyHeight = originalFallenPartsDestroyHeight end)
end

local gui = Instance.new("ScreenGui")
gui.Name = "YasoFling"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local ok = pcall(function() gui.Parent = CoreGui end)
if not ok then gui.Parent = player:WaitForChild("PlayerGui") end
getgenv()._yasoGui = gui

local ToggleButton = Instance.new("ImageButton")
ToggleButton.Size = UDim2.new(0, 48, 0, 48)
ToggleButton.Position = UDim2.new(0, 10, 0, 120)
ToggleButton.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
ToggleButton.Image = "rbxassetid://79492003864101"
ToggleButton.ScaleType = Enum.ScaleType.Fit
ToggleButton.BorderSizePixel = 0
ToggleButton.AutoButtonColor = false
ToggleButton.ZIndex = 100
ToggleButton.Parent = gui
MakeRound(ToggleButton, 14)
AddAnimatedWhiteStroke(ToggleButton, 3, 60)
AddRotatingGradient(ToggleButton, 50, Color3.fromRGB(255, 255, 255), Color3.fromRGB(220, 220, 255))

local versionLabel = Instance.new("TextLabel")
versionLabel.Size = UDim2.new(0, 60, 0, 12)
versionLabel.Position = UDim2.new(0.5, -30, 1, 2)
versionLabel.BackgroundTransparency = 1
versionLabel.Text = "YASO FLING"
versionLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
versionLabel.TextSize = 9
versionLabel.Font = Enum.Font.SourceSansBold
versionLabel.TextStrokeTransparency = 0.3
versionLabel.TextStrokeColor3 = Color3.new(0, 0, 0)
versionLabel.Parent = ToggleButton

ToggleButton.MouseEnter:Connect(function()
    TweenService:Create(ToggleButton, TweenInfo.new(0.2), {Size = UDim2.new(0, 54, 0, 54)}):Play()
end)

ToggleButton.MouseLeave:Connect(function()
    TweenService:Create(ToggleButton, TweenInfo.new(0.2), {Size = UDim2.new(0, 48, 0, 48)}):Play()
end)

local isDragging = false
local dragStart, dragStartPos
local isClick = false

ToggleButton.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        isDragging = true
        isClick = true
        dragStart = input.Position
        dragStartPos = ToggleButton.Position
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if isDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        if delta.Magnitude > 5 then isClick = false end
        ToggleButton.Position = UDim2.new(
            dragStartPos.X.Scale, dragStartPos.X.Offset + delta.X,
            dragStartPos.Y.Scale, dragStartPos.Y.Offset + delta.Y
        )
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        isDragging = false
    end
end)

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 0, 0, 0)
frame.Position = UDim2.new(0, -500, 0, -400)
frame.BackgroundColor3 = Color3.fromRGB(10, 10, 10)
frame.BorderSizePixel = 0
frame.Active = true
frame.Visible = false
frame.Parent = gui
MakeRound(frame, 12)
AddAnimatedWhiteStroke(frame, 3, 70)

ToggleButton.MouseButton1Click:Connect(function()
    if not isClick then isClick = true; return end
    frame.Visible = not frame.Visible
    if frame.Visible then
        frame.Size = UDim2.new(0, 0, 0, 0)
        frame.Position = UDim2.new(0.5, -130, 0.5, -210)
        TweenService:Create(frame, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
            Size = UDim2.new(0, 260, 0, 420)
        }):Play()
    end
end)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -10, 0, 21)
title.Position = UDim2.new(0, 10, 0, 3)
title.BackgroundTransparency = 1
title.Text = "YASO FLING"
title.Font = Enum.Font.SourceSansBold
title.TextSize = 12
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = frame

local subTitle = Instance.new("TextLabel")
subTitle.Size = UDim2.new(1, -10, 0, 12)
subTitle.Position = UDim2.new(0, 10, 0, 17)
subTitle.BackgroundTransparency = 1
subTitle.Text = "By YASO | Target Selector"
subTitle.Font = Enum.Font.SourceSans
subTitle.TextSize = 8
subTitle.TextColor3 = Color3.fromRGB(200, 200, 200)
subTitle.TextXAlignment = Enum.TextXAlignment.Left
subTitle.Parent = frame

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 24, 0, 24)
closeBtn.Position = UDim2.new(1, -32, 0, 6)
closeBtn.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.Font = Enum.Font.SourceSansBold
closeBtn.TextSize = 12
closeBtn.Parent = frame
MakeRound(closeBtn, 6)
AddAnimatedWhiteStroke(closeBtn, 2, 40)
AddRotatingGradient(closeBtn, 35, Color3.fromRGB(255, 255, 255), Color3.fromRGB(200, 200, 255))
closeBtn.MouseButton1Click:Connect(function() 
    stopFling()
    gui:Destroy() 
end)

local targetLabel = Instance.new("TextLabel")
targetLabel.Size = UDim2.new(1, -20, 0, 16)
targetLabel.Position = UDim2.new(0, 10, 0, 32)
targetLabel.BackgroundTransparency = 1
targetLabel.Text = "Target: ALL"
targetLabel.Font = Enum.Font.SourceSansBold
targetLabel.TextSize = 10
targetLabel.TextColor3 = Color3.fromRGB(0, 239, 255)
targetLabel.TextXAlignment = Enum.TextXAlignment.Left
targetLabel.Parent = frame

local listBox = Instance.new("Frame")
listBox.Size = UDim2.new(1, -12, 0, 240)
listBox.Position = UDim2.new(0, 6, 0, 52)
listBox.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
listBox.BorderSizePixel = 0
listBox.Parent = frame
MakeRound(listBox, 8)
AddAnimatedWhiteStroke(listBox, 2, 40)

local scroll = Instance.new("ScrollingFrame")
scroll.Size = UDim2.new(1, -6, 1, -6)
scroll.Position = UDim2.new(0, 3, 0, 3)
scroll.BackgroundTransparency = 1
scroll.ScrollBarThickness = 3
scroll.ScrollBarImageColor3 = Color3.fromRGB(255, 255, 255)
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
scroll.Parent = listBox

local layout = Instance.new("UIListLayout")
layout.Parent = scroll
layout.Padding = UDim.new(0, 4)
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center

local allBtn = Instance.new("TextButton")
allBtn.Size = UDim2.new(1, -4, 0, 40)
allBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
allBtn.BorderSizePixel = 0
allBtn.Text = "ALL - Select Everyone"
allBtn.TextColor3 = Color3.fromRGB(0, 239, 255)
allBtn.Font = Enum.Font.SourceSansBold
allBtn.TextSize = 11
allBtn.AutoButtonColor = false
allBtn.Parent = scroll
MakeRound(allBtn, 6)
AddAnimatedWhiteStroke(allBtn, 1.5, 30)

local function updateTargetLabel()
    local count = 0
    for _ in pairs(selectedTargets) do count += 1 end
    if count == 0 then
        targetLabel.Text = "Target: ALL"
        targetLabel.TextColor3 = Color3.fromRGB(0, 239, 255)
    elseif count == 1 then
        for p in pairs(selectedTargets) do
            targetLabel.Text = "Target: " .. p.DisplayName .. " (@" .. p.Name .. ")"
        end
        targetLabel.TextColor3 = Color3.fromRGB(255, 140, 0)
    else
        targetLabel.Text = "Target: " .. count .. " players selected"
        targetLabel.TextColor3 = Color3.fromRGB(255, 140, 0)
    end
end

allBtn.MouseButton1Click:Connect(function()
    selectedTargets = {}
    updateTargetLabel()
    for _, c in ipairs(scroll:GetChildren()) do
        if c:IsA("TextButton") and c ~= allBtn then
            c.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
        end
    end
end)

local function addPlayerCard(p)
    if p == player then return end
    local card = Instance.new("TextButton")
    card.Size = UDim2.new(1, -4, 0, 52)
    card.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
    card.BorderSizePixel = 0
    card.Text = ""
    card.AutoButtonColor = false
    card.Parent = scroll
    MakeRound(card, 6)
    AddAnimatedWhiteStroke(card, 1.2, 30)

    local img = Instance.new("ImageLabel")
    img.Size = UDim2.new(0, 36, 0, 36)
    img.Position = UDim2.new(0, 6, 0.5, -18)
    img.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
    img.Parent = card
    MakeRound(img, 18)
    AddAnimatedWhiteStroke(img, 1.2, 30)

    task.spawn(function()
        pcall(function()
            local content = Players:GetUserThumbnailAsync(p.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
            if content and content ~= "" then img.Image = content end
        end)
    end)

    local nameLabel = Instance.new("TextLabel")
    nameLabel.Size = UDim2.new(1, -60, 0, 18)
    nameLabel.Position = UDim2.new(0, 48, 0, 6)
    nameLabel.BackgroundTransparency = 1
    nameLabel.Text = p.DisplayName
    nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    nameLabel.Font = Enum.Font.SourceSansBold
    nameLabel.TextSize = 10
    nameLabel.TextXAlignment = Enum.TextXAlignment.Left
    nameLabel.Parent = card

    local userLabel = Instance.new("TextLabel")
    userLabel.Size = UDim2.new(1, -60, 0, 14)
    userLabel.Position = UDim2.new(0, 48, 0, 24)
    userLabel.BackgroundTransparency = 1
    userLabel.Text = "@" .. p.Name
    userLabel.TextColor3 = Color3.fromRGB(180, 180, 180)
    userLabel.Font = Enum.Font.SourceSans
    userLabel.TextSize = 9
    userLabel.TextXAlignment = Enum.TextXAlignment.Left
    userLabel.Parent = card

    card.MouseButton1Click:Connect(function()
        if selectedTargets[p] then
            selectedTargets[p] = nil
            card.BackgroundColor3 = Color3.fromRGB(25, 25, 25)
        else
            selectedTargets[p] = true
            card.BackgroundColor3 = Color3.fromRGB(30, 60, 30)
        end
        updateTargetLabel()
    end)

    p.AncestryChanged:Connect(function(_, parent)
        if not parent then
            selectedTargets[p] = nil
            card:Destroy()
            updateTargetLabel()
        end
    end)

    return card
end

for _, p in ipairs(Players:GetPlayers()) do
    if p ~= player then addPlayerCard(p) end
end

Players.PlayerAdded:Connect(function(p)
    task.wait(1)
    addPlayerCard(p)
end)

local toggleBtn = Instance.new("TextButton")
toggleBtn.Size = UDim2.new(1, -20, 0, 40)
toggleBtn.Position = UDim2.new(0, 10, 1, -78)
toggleBtn.BackgroundColor3 = Color3.fromRGB(35, 35, 42)
toggleBtn.BorderSizePixel = 0
toggleBtn.Font = Enum.Font.SourceSansBold
toggleBtn.TextSize = 12
toggleBtn.TextColor3 = Color3.fromRGB(235, 235, 240)
toggleBtn.Text = "START"
toggleBtn.AutoButtonColor = false
toggleBtn.Parent = frame
MakeRound(toggleBtn, 6)
AddAnimatedWhiteStroke(toggleBtn, 2, 50)
AddRotatingGradient(toggleBtn, 40, Color3.fromRGB(255, 255, 255), Color3.fromRGB(200, 200, 255))

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -20, 0, 20)
status.Position = UDim2.new(0, 10, 1, -34)
status.BackgroundTransparency = 1
status.Font = Enum.Font.SourceSans
status.TextSize = 9
status.TextColor3 = Color3.fromRGB(130, 130, 140)
status.Text = "idle"
status.TextXAlignment = Enum.TextXAlignment.Left
status.Parent = frame

-- ========================================================
-- دالة القذف
-- ========================================================
local function SkidFling(TargetPlayer)
    if not TargetPlayer or TargetPlayer == player then return end
    if isStopped or not enabled then return end

    local Character = player.Character
    if not Character then return end
    local Humanoid = Character:FindFirstChildOfClass("Humanoid")
    local RootPart = Humanoid and Humanoid.RootPart
    if not (Humanoid and RootPart) then return end

    local TCharacter = TargetPlayer.Character
    if not TCharacter then return end
    local THumanoid = TCharacter:FindFirstChildOfClass("Humanoid")
    if not THumanoid then return end
    local TRootPart = THumanoid.RootPart
        or TCharacter:FindFirstChild("Torso")
        or TCharacter:FindFirstChild("UpperTorso")
    if not TRootPart then return end
    if not TCharacter:FindFirstChildWhichIsA("BasePart") then return end

    pcall(function() workspace.CurrentCamera.CameraSubject = THumanoid end)

    local FPos = function(BasePart, Pos, Ang)
        if not (RootPart and RootPart.Parent) then return end
        if isStopped or not enabled then return end
        pcall(function()
            if workspace.StreamingEnabled then
                pcall(function() player:RequestStreamAroundAsync(BasePart.Position, 2) end)
            end
            local cf = CFrame.new(BasePart.Position) * Pos * Ang
            RootPart.CFrame = cf
            Character:SetPrimaryPartCFrame(cf)
            RootPart.Velocity  = Vector3.new(FLING_POWER, FLING_POWER * 10, FLING_POWER)
            RootPart.RotVelocity = Vector3.new(SPIN_POWER, SPIN_POWER, SPIN_POWER)
        end)
    end

    local SFBasePart = function(BasePart)
        local TimeToWait = 2
        local Time = os.clock()
        local Angle = 0
        repeat
            if isStopped or not enabled then break end
            
            if RootPart and THumanoid and RootPart.Parent then
                if isFlying(TCharacter) then break end
                if BasePart.AssemblyLinearVelocity.Magnitude < 50 then
                    Angle = Angle + 100
                    FPos(BasePart, CFrame.new(0, 1.5, 0) + THumanoid.MoveDirection * BasePart.AssemblyLinearVelocity.Magnitude / 1.25, CFrame.Angles(math.rad(Angle), 0, 0))
                    task.wait()
                    FPos(BasePart, CFrame.new(0, -1.5, 0) + THumanoid.MoveDirection * BasePart.AssemblyLinearVelocity.Magnitude / 1.25, CFrame.Angles(math.rad(Angle), 0, 0))
                    task.wait()
                    FPos(BasePart, CFrame.new(2.25, 1.5, -2.25) + THumanoid.MoveDirection * BasePart.AssemblyLinearVelocity.Magnitude / 1.25, CFrame.Angles(math.rad(Angle), 0, 0))
                    task.wait()
                    FPos(BasePart, CFrame.new(-2.25, -1.5, 2.25) + THumanoid.MoveDirection * BasePart.AssemblyLinearVelocity.Magnitude / 1.25, CFrame.Angles(math.rad(Angle), 0, 0))
                    task.wait()
                else
                    FPos(BasePart, CFrame.new(0, 1.5, THumanoid.WalkSpeed), CFrame.Angles(math.rad(90), 0, 0))
                    task.wait()
                    FPos(BasePart, CFrame.new(0, -1.5, -THumanoid.WalkSpeed), CFrame.Angles(0, 0, 0))
                    task.wait()
                    FPos(BasePart, CFrame.new(0, 1.5, TRootPart.AssemblyLinearVelocity.Magnitude / 1.25), CFrame.Angles(math.rad(90), 0, 0))
                    task.wait()
                    FPos(BasePart, CFrame.new(0, -1.5, 0), CFrame.Angles(math.rad(90), 0, 0))
                    task.wait()
                    FPos(BasePart, CFrame.new(0, -1.5, 0), CFrame.Angles(0, 0, 0))
                    task.wait()
                end
            else
                break
            end
        until BasePart.AssemblyLinearVelocity.Magnitude > 500
           or BasePart.Parent ~= TargetPlayer.Character
           or TargetPlayer.Parent ~= Players
           or TargetPlayer.Character ~= TCharacter
           or Humanoid.Health <= 0
           or os.clock() > Time + TimeToWait
           or isStopped
           or not enabled
    end

    pcall(function() workspace.FallenPartsDestroyHeight = -10000 end)

    local BV = Instance.new("BodyVelocity")
    BV.Name = "YasoVel"
    BV.Parent = RootPart
    BV.Velocity = Vector3.new(FLING_POWER * 10, FLING_POWER * 10, FLING_POWER * 10)
    BV.MaxForce = Vector3.new(math.huge, math.huge, math.huge)

    pcall(function() Humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, false) end)
    SFBasePart(TRootPart)
    if BV then pcall(function() BV:Destroy() end) end
    pcall(function() Humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, true) end)
    pcall(function() workspace.CurrentCamera.CameraSubject = Humanoid end)
end

local function runOnePass()
    if isStopped or not enabled then return 0 end
    local count = 0
    local anySelected = next(selectedTargets) ~= nil
    local function tryFling(p)
        if p == player then return end
        if not p.Character then return end
        if isOnCooldown(p) then return end
        if isFlying(p.Character) then return end
        if isStopped or not enabled then return end
        pcall(function() SkidFling(p) end)
        markFlinged(p)
        count += 1
    end
    if anySelected then
        for p in pairs(selectedTargets) do tryFling(p) end
    else
        for _, x in ipairs(Players:GetPlayers()) do tryFling(x) end
    end
    return count
end

local function startFling()
    if enabled then return end
    -- حفظ الموقع الحالي قبل بدء الفلنق
    saveCurrentPosition()
    enabled = true
    isStopped = false
    toggleBtn.Text = "STOP"
    toggleBtn.TextColor3 = Color3.fromRGB(255, 100, 100)
    getgenv()._yasoThread = task.spawn(function()
        while enabled do
            local n = runOnePass()
            if next(selectedTargets) then
                status.Text = "targeting selected | " .. n
            else
                status.Text = "targeting ALL | " .. n .. " grounded"
            end
            task.wait()
        end
    end)
end

local function stopFling()
    enabled = false
    isStopped = true
    toggleBtn.Text = "START"
    toggleBtn.TextColor3 = Color3.fromRGB(235, 235, 240)
    status.Text = "idle"
    
    -- إلغاء الخيط الرئيسي
    if getgenv()._yasoThread then
        pcall(task.cancel, getgenv()._yasoThread)
        getgenv()._yasoThread = nil
    end
    
    -- إيقاف اللاعب وإعادته للموقع المحفوظ
    forceStopFling()
end

toggleBtn.MouseButton1Click:Connect(function()
    if enabled then stopFling() else startFling() end
end)

local dragging, dragStart, startPos

frame.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
       or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = frame.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then dragging = false end
        end)
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
       or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        frame.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + delta.X,
            startPos.Y.Scale, startPos.Y.Offset + delta.Y
        )
    end
end)

end)()