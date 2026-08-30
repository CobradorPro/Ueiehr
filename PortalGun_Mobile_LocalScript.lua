--[[
    PORTAL GUN CINEMATOGRÁFICA — MOBILE + PC

    Uso correto no Roblox Studio:
    1. Explorer > StarterPlayer > StarterPlayerScripts
    2. Crie um LocalScript
    3. Cole este código inteiro
    4. Aperte Play

    O Tool "Portal Gun" será criado automaticamente na mochila.
    No mobile, equipe o Tool e toque no botão ABRIR FENDA.

    Observação: esta é uma versão local/protótipo. Os efeitos e portais
    aparecem apenas para o jogador local. Para todos os jogadores verem,
    use uma versão com Script de servidor + RemoteEvent.
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local CONFIG = {
    Range = 700,
    FireCooldown = 1.25,
    PortalHeight = 6.4,
    PortalWidth = 3.7,
    TeleportExitDistance = 4.2,
    Blue = Color3.fromRGB(30, 145, 255),
    Orange = Color3.fromRGB(255, 112, 24),
}

local nextPortal = "Blue"
local portals = { Blue = nil, Orange = nil }
local fireLocked = false
local teleportLockedUntil = 0
local equipped = false
local tool
local handle
local gui
local fireButton
local statusLabel
local crosshair

-- Limpa cópias antigas quando o teste é reiniciado.
local folderName = "LocalCinematicPortals_" .. player.UserId
local oldFolder = workspace:FindFirstChild(folderName)
if oldFolder then
    oldFolder:Destroy()
end

local portalFolder = Instance.new("Folder")
portalFolder.Name = folderName
portalFolder.Parent = workspace

local oldGui = player:WaitForChild("PlayerGui"):FindFirstChild("PortalGunMobileUI")
if oldGui then
    oldGui:Destroy()
end

local function tween(instance, duration, properties, style, direction)
    local info = TweenInfo.new(
        duration,
        style or Enum.EasingStyle.Quad,
        direction or Enum.EasingDirection.Out
    )
    local animation = TweenService:Create(instance, info, properties)
    animation:Play()
    return animation
end

local function newPart(parent, name, color, material)
    local part = Instance.new("Part")
    part.Name = name
    part.Color = color
    part.Material = material or Enum.Material.Neon
    part.Anchored = true
    part.CanCollide = false
    part.CanQuery = false
    part.CanTouch = false
    part.CastShadow = false
    part.TopSurface = Enum.SurfaceType.Smooth
    part.BottomSurface = Enum.SurfaceType.Smooth
    part.Parent = parent
    return part
end

local function portalColor(kind)
    return kind == "Blue" and CONFIG.Blue or CONFIG.Orange
end

local function portalName(kind)
    return kind == "Blue" and "AZUL" or "LARANJA"
end

local function makePortalCFrame(position, normal)
    local preferredUp = Vector3.yAxis
    if math.abs(normal:Dot(preferredUp)) > 0.92 then
        preferredUp = Vector3.xAxis
    end

    local up = (preferredUp - normal * preferredUp:Dot(normal)).Unit
    local zAxis = normal:Cross(up).Unit
    return CFrame.fromMatrix(position, normal, up, zAxis)
end

local function createUI()
    gui = Instance.new("ScreenGui")
    gui.Name = "PortalGunMobileUI"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.Parent = player:WaitForChild("PlayerGui")

    statusLabel = Instance.new("TextLabel")
    statusLabel.Name = "Status"
    statusLabel.AnchorPoint = Vector2.new(0.5, 0)
    statusLabel.Position = UDim2.fromScale(0.5, 0.055)
    statusLabel.Size = UDim2.fromOffset(340, 44)
    statusLabel.BackgroundColor3 = Color3.fromRGB(5, 8, 15)
    statusLabel.BackgroundTransparency = 0.18
    statusLabel.TextColor3 = CONFIG.Blue
    statusLabel.Text = "PORTAL GUN • PRÓXIMO: AZUL"
    statusLabel.Font = Enum.Font.GothamBold
    statusLabel.TextScaled = true
    statusLabel.TextTransparency = 1
    statusLabel.BackgroundTransparency = 1
    statusLabel.Visible = false
    statusLabel.Parent = gui

    local statusCorner = Instance.new("UICorner")
    statusCorner.CornerRadius = UDim.new(0, 12)
    statusCorner.Parent = statusLabel

    local statusStroke = Instance.new("UIStroke")
    statusStroke.Color = CONFIG.Blue
    statusStroke.Thickness = 1.5
    statusStroke.Transparency = 0.3
    statusStroke.Parent = statusLabel

    crosshair = Instance.new("Frame")
    crosshair.Name = "Crosshair"
    crosshair.AnchorPoint = Vector2.new(0.5, 0.5)
    crosshair.Position = UDim2.fromScale(0.5, 0.5)
    crosshair.Size = UDim2.fromOffset(9, 9)
    crosshair.BackgroundColor3 = CONFIG.Blue
    crosshair.BackgroundTransparency = 0.08
    crosshair.Visible = false
    crosshair.Parent = gui

    local crossCorner = Instance.new("UICorner")
    crossCorner.CornerRadius = UDim.new(1, 0)
    crossCorner.Parent = crosshair

    local crossStroke = Instance.new("UIStroke")
    crossStroke.Color = Color3.new(1, 1, 1)
    crossStroke.Thickness = 2
    crossStroke.Transparency = 0.15
    crossStroke.Parent = crosshair

    fireButton = Instance.new("TextButton")
    fireButton.Name = "OpenRiftButton"
    fireButton.AnchorPoint = Vector2.new(1, 1)
    fireButton.Position = UDim2.new(1, -28, 1, -155)
    fireButton.Size = UDim2.fromOffset(116, 116)
    fireButton.BackgroundColor3 = Color3.fromRGB(8, 15, 28)
    fireButton.BackgroundTransparency = 0.08
    fireButton.TextColor3 = CONFIG.Blue
    fireButton.Text = "ABRIR\nFENDA"
    fireButton.Font = Enum.Font.GothamBlack
    fireButton.TextScaled = true
    fireButton.AutoButtonColor = false
    fireButton.Visible = false
    fireButton.Parent = gui

    local padding = Instance.new("UIPadding")
    padding.PaddingLeft = UDim.new(0, 16)
    padding.PaddingRight = UDim.new(0, 16)
    padding.PaddingTop = UDim.new(0, 16)
    padding.PaddingBottom = UDim.new(0, 16)
    padding.Parent = fireButton

    local buttonCorner = Instance.new("UICorner")
    buttonCorner.CornerRadius = UDim.new(1, 0)
    buttonCorner.Parent = fireButton

    local buttonStroke = Instance.new("UIStroke")
    buttonStroke.Name = "PortalStroke"
    buttonStroke.Color = CONFIG.Blue
    buttonStroke.Thickness = 4
    buttonStroke.Transparency = 0.05
    buttonStroke.Parent = fireButton

    local gradient = Instance.new("UIGradient")
    gradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
        ColorSequenceKeypoint.new(0.45, CONFIG.Blue),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(8, 20, 45)),
    })
    gradient.Rotation = 45
    gradient.Parent = fireButton
end

local function setUIVisible(isVisible)
    equipped = isVisible
    if not gui then
        return
    end

    fireButton.Visible = isVisible
    statusLabel.Visible = isVisible
    crosshair.Visible = isVisible

    if isVisible then
        statusLabel.TextTransparency = 1
        statusLabel.BackgroundTransparency = 1
        tween(statusLabel, 0.25, {
            TextTransparency = 0,
            BackgroundTransparency = 0.18,
        })
    end
end

local function updateUI(message)
    if not gui then
        return
    end

    local color = portalColor(nextPortal)
    statusLabel.TextColor3 = color
    crosshair.BackgroundColor3 = color
    fireButton.TextColor3 = color

    local statusStroke = statusLabel:FindFirstChildOfClass("UIStroke")
    local buttonStroke = fireButton:FindFirstChild("PortalStroke")
    if statusStroke then statusStroke.Color = color end
    if buttonStroke then buttonStroke.Color = color end

    statusLabel.Text = message or ("PORTAL GUN • PRÓXIMO: " .. portalName(nextPortal))
end

local function cameraCinematic(color)
    camera = workspace.CurrentCamera
    if not camera then
        return
    end

    local blur = Instance.new("BlurEffect")
    blur.Name = "PortalGunBlur"
    blur.Size = 0
    blur.Parent = Lighting

    local correction = Instance.new("ColorCorrectionEffect")
    correction.Name = "PortalGunColor"
    correction.TintColor = Color3.new(1, 1, 1)
    correction.Contrast = 0
    correction.Saturation = 0
    correction.Parent = Lighting

    local originalFov = camera.FieldOfView
    tween(blur, 0.16, { Size = 14 }, Enum.EasingStyle.Quart)
    tween(correction, 0.18, {
        TintColor = color:Lerp(Color3.new(1, 1, 1), 0.48),
        Contrast = 0.18,
        Saturation = 0.2,
    })
    tween(camera, 0.18, { FieldOfView = math.max(45, originalFov - 9) }, Enum.EasingStyle.Quart)

    local shakeId = "PortalGunShake_" .. player.UserId
    local startTime = os.clock()
    RunService:BindToRenderStep(shakeId, Enum.RenderPriority.Camera.Value + 1, function()
        local elapsed = os.clock() - startTime
        local duration = 0.62
        if elapsed >= duration or not workspace.CurrentCamera then
            RunService:UnbindFromRenderStep(shakeId)
            return
        end

        local strength = (1 - elapsed / duration) * 0.12
        workspace.CurrentCamera.CFrame = workspace.CurrentCamera.CFrame
            * CFrame.new(
                (math.random() - 0.5) * strength,
                (math.random() - 0.5) * strength,
                0
            )
            * CFrame.Angles(
                math.rad((math.random() - 0.5) * strength * 8),
                math.rad((math.random() - 0.5) * strength * 8),
                0
            )
    end)

    task.delay(0.2, function()
        if camera then
            tween(camera, 0.45, { FieldOfView = originalFov + 2 }, Enum.EasingStyle.Back)
            task.delay(0.3, function()
                if camera then
                    tween(camera, 0.25, { FieldOfView = originalFov })
                end
            end)
        end
        tween(blur, 0.42, { Size = 0 })
        tween(correction, 0.42, {
            TintColor = Color3.new(1, 1, 1),
            Contrast = 0,
            Saturation = 0,
        })
        Debris:AddItem(blur, 0.48)
        Debris:AddItem(correction, 0.48)
    end)
end

local function muzzleCharge(color)
    if not handle or not handle.Parent then
        return
    end

    local orb = newPart(portalFolder, "ChargeOrb", color, Enum.Material.Neon)
    orb.Shape = Enum.PartType.Ball
    orb.Size = Vector3.new(0.08, 0.08, 0.08)
    orb.Transparency = 0.05
    orb.CFrame = handle.CFrame * CFrame.new(0, 0, -1.35)

    local light = Instance.new("PointLight")
    light.Color = color
    light.Brightness = 0
    light.Range = 14
    light.Parent = orb

    local attachment = Instance.new("Attachment")
    attachment.Parent = orb

    local particles = Instance.new("ParticleEmitter")
    particles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
    particles.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
    particles.LightEmission = 1
    particles.Lifetime = NumberRange.new(0.18, 0.4)
    particles.Speed = NumberRange.new(1, 4)
    particles.Drag = 5
    particles.Rate = 0
    particles.SpreadAngle = Vector2.new(180, 180)
    particles.Size = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.22),
        NumberSequenceKeypoint.new(1, 0),
    })
    particles.Parent = attachment
    particles:Emit(26)

    tween(orb, 0.22, { Size = Vector3.new(0.72, 0.72, 0.72) }, Enum.EasingStyle.Back)
    tween(light, 0.18, { Brightness = 5 })

    task.delay(0.2, function()
        tween(orb, 0.18, {
            Size = Vector3.new(0.05, 0.05, 0.05),
            Transparency = 1,
        }, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
        tween(light, 0.15, { Brightness = 0 })
    end)
    Debris:AddItem(orb, 0.45)
end

local function closePortal(data)
    if not data or not data.model or not data.model.Parent then
        return
    end

    data.ready = false
    for _, object in ipairs(data.model:GetDescendants()) do
        if object:IsA("BasePart") and object.Name ~= "TouchTrigger" then
            tween(object, 0.28, {
                Transparency = 1,
                Size = Vector3.new(object.Size.X, 0.08, 0.08),
            }, Enum.EasingStyle.Quart, Enum.EasingDirection.In)
        elseif object:IsA("PointLight") then
            tween(object, 0.2, { Brightness = 0 })
        elseif object:IsA("ParticleEmitter") then
            object.Enabled = false
        end
    end

    task.delay(0.32, function()
        if data.model then
            data.model:Destroy()
        end
    end)
end

local function makeEnergyCracks(model, portalCF, color)
    for index = 1, 11 do
        local angle = (index / 11) * math.pi * 2 + math.random() * 0.3
        local radiusY = CONFIG.PortalHeight * 0.47
        local radiusZ = CONFIG.PortalWidth * 0.47
        local edgePoint = portalCF.Position
            + portalCF.UpVector * math.cos(angle) * radiusY
            + portalCF.ZVector * math.sin(angle) * radiusZ
        local center = portalCF.Position + portalCF.RightVector * 0.16
        local endPoint = center:Lerp(edgePoint, math.random(45, 92) / 100)
        local distance = (endPoint - center).Magnitude

        local crack = newPart(model, "SpaceCrack", color, Enum.Material.Neon)
        crack.Size = Vector3.new(0.025, 0.025, 0.05)
        crack.Transparency = 0.05
        crack.CFrame = CFrame.lookAt(center, endPoint) * CFrame.new(0, 0, -0.025)

        local finalCFrame = CFrame.lookAt(center, endPoint) * CFrame.new(0, 0, -distance / 2)
        tween(crack, 0.2 + index * 0.012, {
            Size = Vector3.new(0.04, 0.04, distance),
            CFrame = finalCFrame,
        }, Enum.EasingStyle.Exponential)

        task.delay(0.25 + index * 0.016, function()
            if crack.Parent then
                tween(crack, 0.28, {
                    Transparency = 1,
                    Size = Vector3.new(0.01, 0.01, distance * 1.08),
                })
            end
        end)
        Debris:AddItem(crack, 0.7)
    end
end

local function animateOrbitingShards(model, portalCF, color)
    local shards = {}
    for index = 1, 18 do
        local shard = newPart(model, "OrbitShard", color, Enum.Material.Neon)
        shard.Shape = Enum.PartType.Ball
        shard.Size = Vector3.new(0.08, 0.08, 0.08)
        shard.Transparency = 0.08
        table.insert(shards, shard)
    end

    task.spawn(function()
        local startTime = os.clock()
        local duration = 1.25
        while os.clock() - startTime < duration and model.Parent do
            local elapsed = os.clock() - startTime
            local progress = elapsed / duration
            local radiusScale = 1.45 - progress * 0.43

            for index, shard in ipairs(shards) do
                if shard.Parent then
                    local angle = (index / #shards) * math.pi * 2 + elapsed * (3.8 + index % 3)
                    local wobble = math.sin(elapsed * 10 + index) * 0.12
                    local position = portalCF.Position
                        + portalCF.RightVector * (0.18 + wobble)
                        + portalCF.UpVector * math.cos(angle) * (CONFIG.PortalHeight * 0.51 * radiusScale)
                        + portalCF.ZVector * math.sin(angle) * (CONFIG.PortalWidth * 0.51 * radiusScale)
                    shard.CFrame = CFrame.new(position)
                    shard.Transparency = math.clamp(progress * 0.8, 0.05, 0.82)
                end
            end
            RunService.RenderStepped:Wait()
        end

        for _, shard in ipairs(shards) do
            if shard.Parent then
                tween(shard, 0.18, { Transparency = 1, Size = Vector3.zero })
                Debris:AddItem(shard, 0.2)
            end
        end
    end)
end

local function teleportTo(otherKind)
    if os.clock() < teleportLockedUntil then
        return
    end

    local destination = portals[otherKind]
    if not destination or not destination.ready or not destination.model.Parent then
        return
    end

    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not root or not humanoid or humanoid.Health <= 0 then
        return
    end

    teleportLockedUntil = os.clock() + 1.1

    local exitPosition = destination.position
        + destination.normal * CONFIG.TeleportExitDistance
        + Vector3.yAxis * 0.45

    local flatNormal = Vector3.new(destination.normal.X, 0, destination.normal.Z)
    local facing
    if flatNormal.Magnitude > 0.15 then
        facing = flatNormal.Unit
    else
        local currentLook = root.CFrame.LookVector
        facing = Vector3.new(currentLook.X, 0, currentLook.Z)
        facing = facing.Magnitude > 0.05 and facing.Unit or Vector3.zAxis
    end

    root.CFrame = CFrame.lookAt(exitPosition, exitPosition + facing)
    root.AssemblyLinearVelocity = destination.normal * 46 + Vector3.yAxis * 9

    cameraCinematic(portalColor(otherKind))
end

local function createPortal(kind, position, normal)
    local color = portalColor(kind)
    local portalCF = makePortalCFrame(position + normal * 0.11, normal)

    if portals[kind] then
        closePortal(portals[kind])
    end

    local model = Instance.new("Model")
    model.Name = kind .. "Portal"
    model.Parent = portalFolder

    local outer = newPart(model, "OuterEnergy", color, Enum.Material.Neon)
    outer.Shape = Enum.PartType.Cylinder
    outer.Size = Vector3.new(0.16, 0.08, 0.08)
    outer.CFrame = portalCF
    outer.Transparency = 1

    local dark = newPart(model, "EventHorizon", Color3.fromRGB(2, 3, 10), Enum.Material.SmoothPlastic)
    dark.Shape = Enum.PartType.Cylinder
    dark.Size = Vector3.new(0.19, 0.08, 0.08)
    dark.CFrame = portalCF * CFrame.new(0.035, 0, 0)
    dark.Transparency = 1

    local glow = newPart(model, "InnerGlow", color:Lerp(Color3.new(1, 1, 1), 0.28), Enum.Material.Neon)
    glow.Shape = Enum.PartType.Cylinder
    glow.Size = Vector3.new(0.205, 0.08, 0.08)
    glow.CFrame = portalCF * CFrame.new(0.052, 0, 0)
    glow.Transparency = 1

    local void = newPart(model, "Void", Color3.fromRGB(0, 0, 4), Enum.Material.SmoothPlastic)
    void.Shape = Enum.PartType.Cylinder
    void.Size = Vector3.new(0.215, 0.08, 0.08)
    void.CFrame = portalCF * CFrame.new(0.064, 0, 0)
    void.Transparency = 1

    local trigger = newPart(model, "TouchTrigger", Color3.new(1, 1, 1), Enum.Material.SmoothPlastic)
    trigger.Size = Vector3.new(1.7, CONFIG.PortalHeight * 0.78, CONFIG.PortalWidth * 0.72)
    trigger.CFrame = portalCF * CFrame.new(0.38, 0, 0)
    trigger.Transparency = 1
    trigger.CanTouch = true

    local centerAttachment = Instance.new("Attachment")
    centerAttachment.Parent = glow

    local particles = Instance.new("ParticleEmitter")
    particles.Texture = "rbxasset://textures/particles/sparkles_main.dds"
    particles.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
        ColorSequenceKeypoint.new(0.25, color),
        ColorSequenceKeypoint.new(1, color:Lerp(Color3.new(0, 0, 0), 0.55)),
    })
    particles.LightEmission = 1
    particles.Lifetime = NumberRange.new(0.35, 0.8)
    particles.Speed = NumberRange.new(0.2, 1.7)
    particles.RotSpeed = NumberRange.new(-190, 190)
    particles.Rotation = NumberRange.new(0, 360)
    particles.SpreadAngle = Vector2.new(180, 180)
    particles.Rate = 30
    particles.Size = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0),
        NumberSequenceKeypoint.new(0.25, 0.16),
        NumberSequenceKeypoint.new(1, 0),
    })
    particles.Parent = centerAttachment

    local light = Instance.new("PointLight")
    light.Color = color
    light.Brightness = 0
    light.Range = 22
    light.Shadows = true
    light.Parent = outer

    local data = {
        model = model,
        kind = kind,
        position = position,
        normal = normal,
        cframe = portalCF,
        ready = false,
    }
    portals[kind] = data

    trigger.Touched:Connect(function(hit)
        local character = player.Character
        if data.ready and character and hit:IsDescendantOf(character) then
            teleportTo(kind == "Blue" and "Orange" or "Blue")
        end
    end)

    makeEnergyCracks(model, portalCF, color)
    animateOrbitingShards(model, portalCF, color)

    tween(light, 0.38, { Brightness = 5.5 }, Enum.EasingStyle.Exponential)
    tween(outer, 0.34, {
        Size = Vector3.new(0.16, CONFIG.PortalHeight * 1.12, CONFIG.PortalWidth * 1.12),
        Transparency = 0.04,
    }, Enum.EasingStyle.Back)

    task.delay(0.1, function()
        if not model.Parent then return end
        tween(dark, 0.42, {
            Size = Vector3.new(0.19, CONFIG.PortalHeight * 0.91, CONFIG.PortalWidth * 0.84),
            Transparency = 0,
        }, Enum.EasingStyle.Back)
    end)

    task.delay(0.19, function()
        if not model.Parent then return end
        tween(glow, 0.46, {
            Size = Vector3.new(0.205, CONFIG.PortalHeight * 0.78, CONFIG.PortalWidth * 0.67),
            Transparency = 0.26,
        }, Enum.EasingStyle.Exponential)
        tween(void, 0.5, {
            Size = Vector3.new(0.215, CONFIG.PortalHeight * 0.69, CONFIG.PortalWidth * 0.57),
            Transparency = 0.04,
        }, Enum.EasingStyle.Back)
    end)

    task.delay(0.56, function()
        if not model.Parent then return end
        tween(outer, 0.28, {
            Size = Vector3.new(0.16, CONFIG.PortalHeight, CONFIG.PortalWidth),
        }, Enum.EasingStyle.Quad)
        tween(light, 0.45, { Brightness = 2.7 })
        data.ready = true
    end)

    cameraCinematic(color)
end

local function getAimRay(forceCenter)
    camera = workspace.CurrentCamera
    if not camera then
        return nil
    end

    local viewport = camera.ViewportSize
    local screenPosition

    if forceCenter or UserInputService.TouchEnabled then
        screenPosition = Vector2.new(viewport.X * 0.5, viewport.Y * 0.5)
    else
        screenPosition = UserInputService:GetMouseLocation()
    end

    return camera:ViewportPointToRay(screenPosition.X, screenPosition.Y)
end

local function firePortal(forceCenter)
    if fireLocked or not equipped then
        return
    end

    local character = player.Character
    if not character then
        return
    end

    local ray = getAimRay(forceCenter)
    if not ray then
        return
    end

    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    params.FilterDescendantsInstances = { character, portalFolder }
    params.IgnoreWater = true

    local result = workspace:Raycast(ray.Origin, ray.Direction * CONFIG.Range, params)
    if not result or not result.Instance then
        updateUI("MIRE EM UMA SUPERFÍCIE")
        tween(fireButton, 0.08, { BackgroundColor3 = Color3.fromRGB(85, 12, 18) })
        task.delay(0.55, function()
            if fireButton then
                tween(fireButton, 0.2, { BackgroundColor3 = Color3.fromRGB(8, 15, 28) })
                updateUI()
            end
        end)
        return
    end

    fireLocked = true
    local kind = nextPortal
    local color = portalColor(kind)

    muzzleCharge(color)
    updateUI("RACHANDO O ESPAÇO...")
    tween(fireButton, 0.12, {
        Size = UDim2.fromOffset(101, 101),
        BackgroundColor3 = color:Lerp(Color3.new(0, 0, 0), 0.56),
    }, Enum.EasingStyle.Quart)

    task.delay(0.22, function()
        createPortal(kind, result.Position, result.Normal)
        nextPortal = kind == "Blue" and "Orange" or "Blue"
        updateUI("PORTAL " .. portalName(kind) .. " ABERTO • PRÓXIMO: " .. portalName(nextPortal))

        tween(fireButton, 0.28, {
            Size = UDim2.fromOffset(116, 116),
            BackgroundColor3 = Color3.fromRGB(8, 15, 28),
        }, Enum.EasingStyle.Back)
    end)

    task.delay(CONFIG.FireCooldown, function()
        fireLocked = false
        updateUI()
    end)
end

local function makeGunPart(parent, name, size, color, localCFrame, shape)
    local part = Instance.new("Part")
    part.Name = name
    part.Size = size
    part.Color = color
    part.Material = Enum.Material.Metal
    part.CanCollide = false
    part.CanTouch = false
    part.CanQuery = false
    part.Massless = true
    part.CastShadow = false
    if shape then
        part.Shape = shape
    end
    part.CFrame = handle.CFrame * localCFrame
    part.Parent = parent

    local weld = Instance.new("WeldConstraint")
    weld.Part0 = handle
    weld.Part1 = part
    weld.Parent = part
    return part
end

local function createTool()
    local backpack = player:WaitForChild("Backpack")
    local existing = backpack:FindFirstChild("Portal Gun")
    if existing then existing:Destroy() end
    if player.Character then
        existing = player.Character:FindFirstChild("Portal Gun")
        if existing then existing:Destroy() end
    end

    tool = Instance.new("Tool")
    tool.Name = "Portal Gun"
    tool.ToolTip = "Equipe e abra uma fenda azul/laranja"
    tool.CanBeDropped = false
    tool.RequiresHandle = true
    tool.Grip = CFrame.new(0, -0.15, -0.45) * CFrame.Angles(0, math.rad(90), math.rad(-8))

    handle = Instance.new("Part")
    handle.Name = "Handle"
    handle.Size = Vector3.new(0.46, 0.68, 1.9)
    handle.Color = Color3.fromRGB(235, 240, 248)
    handle.Material = Enum.Material.SmoothPlastic
    handle.CanCollide = false
    handle.Massless = true
    handle.Parent = tool

    makeGunPart(tool, "Core", Vector3.new(0.58, 0.58, 0.92), Color3.fromRGB(12, 20, 34), CFrame.new(0, 0, -0.22))
    makeGunPart(tool, "BlueCell", Vector3.new(0.18, 0.18, 0.58), CONFIG.Blue, CFrame.new(0.25, 0.18, -0.25), Enum.PartType.Cylinder).Material = Enum.Material.Neon
    makeGunPart(tool, "OrangeCell", Vector3.new(0.18, 0.18, 0.58), CONFIG.Orange, CFrame.new(-0.25, 0.18, -0.25), Enum.PartType.Cylinder).Material = Enum.Material.Neon
    makeGunPart(tool, "Barrel", Vector3.new(0.38, 0.38, 1.05), Color3.fromRGB(35, 44, 58), CFrame.new(0, 0, -1.15), Enum.PartType.Cylinder)
    makeGunPart(tool, "MuzzleGlow", Vector3.new(0.44, 0.44, 0.1), CONFIG.Blue, CFrame.new(0, 0, -1.69), Enum.PartType.Cylinder).Material = Enum.Material.Neon

    tool.Equipped:Connect(function()
        setUIVisible(true)
        updateUI()
    end)

    tool.Unequipped:Connect(function()
        setUIVisible(false)
    end)

    tool.Activated:Connect(function()
        firePortal(UserInputService.TouchEnabled)
    end)

    tool.Parent = backpack
end

createUI()
fireButton.Activated:Connect(function()
    firePortal(true)
end)

createTool()

player.CharacterAdded:Connect(function()
    setUIVisible(false)
    task.wait(1)
    createTool()
end)

updateUI()
