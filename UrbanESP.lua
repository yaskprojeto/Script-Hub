--[[
    URBAN ESP — GUI + ESP para Urban Reload
    Executor: colar e executar (LocalScript).
    Toggle: INSERT (trocável clicando na tecla dentro da GUI)
--]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

print("[Urban ESP] iniciando script...")

-- ============================================================
-- CONFIG
-- ============================================================

local Themes = {
    { Name = "Menta",   Box = Color3.fromRGB(0, 255, 156),   Accent2 = Color3.fromRGB(0, 208, 255),   Enemy = Color3.fromRGB(255, 74, 74) },
    { Name = "Ciano",   Box = Color3.fromRGB(0, 229, 255),   Accent2 = Color3.fromRGB(0, 140, 255),   Enemy = Color3.fromRGB(255, 84, 150) },
    { Name = "Violeta", Box = Color3.fromRGB(176, 108, 255), Accent2 = Color3.fromRGB(111, 139, 255), Enemy = Color3.fromRGB(255, 112, 112) },
    { Name = "Ambar",   Box = Color3.fromRGB(255, 190, 60),  Accent2 = Color3.fromRGB(255, 120, 40),  Enemy = Color3.fromRGB(255, 92, 92) },
    { Name = "Rosa",    Box = Color3.fromRGB(255, 92, 170),  Accent2 = Color3.fromRGB(255, 70, 120),  Enemy = Color3.fromRGB(255, 210, 80) },
}

local Config = {
    Enabled = true,
    ToggleKey = Enum.KeyCode.Insert,
    TeamCheck = false,
    MaxDistance = 600,
    ShowName = true,
    ShowHealth = true,
    ShowDistance = true,
    ShowTracer = true,
    ShowBox = true,
    TextSize = 13,
    ThemeIndex = 1,
    HealthColor = Color3.fromRGB(90, 255, 140),
    -- Aimbot
    AimEnabled = false,
    AimBind = { kind = "mouse", button = Enum.UserInputType.MouseButton2 },
    AimDistance = 250,
    AimFOV = 160,
    AimSmooth = 45,
    AimHead = true,
    ShowFOV = true,
}

local C = {
    accent = Color3.fromRGB(0, 255, 156),
    accent2 = Color3.fromRGB(0, 208, 255),
    text = Color3.fromRGB(242, 245, 248),
    muted = Color3.fromRGB(138, 147, 160),
    dim = Color3.fromRGB(102, 112, 128),
    panel = Color3.fromRGB(11, 14, 19),
    hero_a = Color3.fromRGB(13, 46, 37),
    hero_b = Color3.fromRGB(11, 20, 23),
    chip_on_a = Color3.fromRGB(13, 49, 38),
    chip_on_b = Color3.fromRGB(12, 22, 24),
    off_track = Color3.fromRGB(36, 41, 50),
    knob_off = Color3.fromRGB(174, 183, 195),
}

-- ============================================================
-- HELPERS
-- ============================================================

local function new_instance(class_name, props, children)
    local inst = Instance.new(class_name)
    local parent = props.Parent
    for k, v in pairs(props) do
        if k ~= "Parent" then
            inst[k] = v
        end
    end
    if children then
        for _, child in ipairs(children) do
            child.Parent = inst
        end
    end
    if parent then
        inst.Parent = parent
    end
    return inst
end

local function corner(parent, radius)
    return new_instance("UICorner", {
        Parent = parent,
        CornerRadius = (type(radius) == "number") and UDim.new(0, radius) or radius,
    })
end

local function stroke(parent, color, transparency, thickness)
    return new_instance("UIStroke", {
        Parent = parent,
        Color = color or Color3.new(1, 1, 1),
        Transparency = transparency or 0.9,
        Thickness = thickness or 1,
    })
end

local function text_label(parent, props)
    props.BackgroundTransparency = 1
    props.BorderSizePixel = 0
    props.RichText = props.RichText or false
    props.TextXAlignment = props.TextXAlignment or Enum.TextXAlignment.Left
    props.TextYAlignment = props.TextYAlignment or Enum.TextYAlignment.Center
    props.Font = props.Font or Enum.Font.GothamMedium
    props.TextColor3 = props.TextColor3 or C.text
    props.Text = props.Text or ""
    props.Parent = parent
    return new_instance("TextLabel", props)
end

-- ============================================================
-- ESP CORE
-- ============================================================

local function theme_colors(player)
    local theme = Themes[Config.ThemeIndex]
    local lp_team = LocalPlayer.Team
    if lp_team ~= nil and player.Team ~= nil and player.Team ~= lp_team then
        return theme.Enemy
    end
    return theme.Box
end

local function set_entry_visible(e, visible)
    e.box.Visible = visible and Config.ShowBox
    e.hp_bg.Visible = visible and Config.ShowHealth
    e.hp_bar.Visible = visible and Config.ShowHealth
    e.name.Visible = visible and Config.ShowName
    e.dist.Visible = visible and Config.ShowDistance
    e.tracer.Visible = visible and Config.ShowTracer
end

local function setup_drawing_esp()
    local entries = {}

    local fov_circle = nil
    pcall(function()
        fov_circle = Drawing.new("Circle")
        fov_circle.Thickness = 1.5
        fov_circle.Filled = false
        fov_circle.NumSides = 64
        fov_circle.Transparency = 1
        fov_circle.Visible = false
    end)

    local function create_entry(player)
        if entries[player] then return entries[player] end
        local e = {
            box = Drawing.new("Square"),
            hp_bg = Drawing.new("Square"),
            hp_bar = Drawing.new("Square"),
            name = Drawing.new("Text"),
            dist = Drawing.new("Text"),
            tracer = Drawing.new("Line"),
        }
        e.box.Thickness = 1.5
        e.box.Filled = false
        e.box.Transparency = 1

        e.hp_bg.Filled = true
        e.hp_bg.Color = Color3.fromRGB(20, 20, 20)
        e.hp_bg.Transparency = 0.35

        e.hp_bar.Filled = true
        e.hp_bar.Color = Config.HealthColor
        e.hp_bar.Transparency = 1

        e.name.Center = true
        e.name.Font = 2
        e.name.Color = C.text
        e.name.Outline = true
        e.name.OutlineColor = Color3.fromRGB(0, 0, 0)
        e.name.Transparency = 1

        e.dist.Center = true
        e.dist.Font = 2
        e.dist.Color = C.text
        e.dist.Outline = true
        e.dist.OutlineColor = Color3.fromRGB(0, 0, 0)
        e.dist.Transparency = 1

        e.tracer.Thickness = 1
        e.tracer.Transparency = 1

        set_entry_visible(e, false)
        entries[player] = e
        return e
    end

    local function destroy_entry(player)
        local e = entries[player]
        if not e then return end
        for _, obj in pairs(e) do
            pcall(function() obj:Destroy() end)
        end
        entries[player] = nil
    end

    local function update_player(player, e, camera, viewport, camera_pos)
        if player == LocalPlayer or not player.Parent then
            set_entry_visible(e, false)
            return
        end

        local char = player.Character
        local humanoid = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local head = char and char:FindFirstChild("Head")

        if not Config.Enabled or not char or not humanoid or not hrp or not head or humanoid.Health <= 0 then
            set_entry_visible(e, false)
            return
        end

        if Config.TeamCheck and LocalPlayer.Team ~= nil and player.Team == LocalPlayer.Team then
            set_entry_visible(e, false)
            return
        end

        local root_pos = hrp.Position
        local distance = (camera_pos - root_pos).Magnitude
        if distance > Config.MaxDistance then
            set_entry_visible(e, false)
            return
        end

        local top_world = head.Position + Vector3.new(0, head.Size.Y * 0.5, 0)
        local bottom_world = root_pos - Vector3.new(0, 3, 0)
        local top, top_on = camera:WorldToViewportPoint(top_world)
        local bottom, bottom_on = camera:WorldToViewportPoint(bottom_world)

        if not top_on or not bottom_on or top.Z <= 0 or bottom.Z <= 0 then
            set_entry_visible(e, false)
            return
        end

        local height = math.abs(bottom.Y - top.Y)
        if height < 5 then
            set_entry_visible(e, false)
            return
        end

        local width = height * 0.55
        local x = top.X - width * 0.5
        local y = top.Y
        local center_x = x + width * 0.5
        local color = theme_colors(player)

        e.box.Color = color
        e.box.Position = Vector2.new(x, y)
        e.box.Size = Vector2.new(width, height)

        if Config.ShowHealth then
            local hp = math.clamp(humanoid.Health / math.max(humanoid.MaxHealth, 1), 0, 1)
            local bar_w = 3
            local bar_x = x - bar_w - 4
            e.hp_bg.Position = Vector2.new(bar_x, y)
            e.hp_bg.Size = Vector2.new(bar_w, height)
            e.hp_bar.Color = Config.HealthColor
            e.hp_bar.Position = Vector2.new(bar_x, y + height * (1 - hp))
            e.hp_bar.Size = Vector2.new(bar_w, height * hp)
        end

        if Config.ShowName then
            e.name.Text = player.DisplayName
            e.name.Size = Config.TextSize
            e.name.Color = color
            e.name.Position = Vector2.new(center_x, y - Config.TextSize - 3)
        end

        if Config.ShowDistance then
            e.dist.Text = string.format("%dm", math.floor(distance))
            e.dist.Size = math.max(Config.TextSize - 1, 8)
            e.dist.Color = color
            e.dist.Position = Vector2.new(center_x, y + height + 2)
        end

        if Config.ShowTracer then
            e.tracer.From = Vector2.new(viewport.X * 0.5, viewport.Y)
            e.tracer.To = Vector2.new(center_x, y + height)
            e.tracer.Color = color
        end

        set_entry_visible(e, true)
    end

    local function render()
        local camera = workspace.CurrentCamera
        if not camera then return end
        local viewport = camera.ViewportSize
        local camera_pos = camera.CFrame.Position

        if fov_circle then
            fov_circle.Color = Themes[Config.ThemeIndex].Box
            fov_circle.Radius = Config.AimFOV
            fov_circle.Position = Vector2.new(viewport.X * 0.5, viewport.Y * 0.5)
            fov_circle.Visible = Config.AimEnabled and Config.ShowFOV
        end

        for player, e in pairs(entries) do
            update_player(player, e, camera, viewport, camera_pos)
        end
    end

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then create_entry(player) end
    end

    Players.PlayerAdded:Connect(function(player)
        if player ~= LocalPlayer then create_entry(player) end
    end)

    Players.PlayerRemoving:Connect(function(player)
        destroy_entry(player)
    end)

    RunService.RenderStepped:Connect(render)
end
-- ============================================================
-- AIMBOT CORE
-- ============================================================

local aim_held = false
local aim_touch_held = false
local aim_target_player = nil
local aim_last_pos = nil

local function bind_matches(bind, input)
    if not bind then return false end
    if bind.kind == "key" then
        return input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == bind.key
    end
    return input.UserInputType == bind.button
end

local function bind_name(bind)
    if not bind then return "?" end
    if bind.kind == "key" then
        return bind.key.Name:upper()
    end
    if bind.button == Enum.UserInputType.MouseButton2 then return "MOUSE2" end
    if bind.button == Enum.UserInputType.MouseButton3 then return "MOUSE3" end
    return "MOUSE"
end

local function target_part_for(player)
    local char = player.Character
    if not char then return nil end
    local humanoid = char:FindFirstChildOfClass("Humanoid")
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local head = char:FindFirstChild("Head")
    if not humanoid or not hrp or not head or humanoid.Health <= 0 then return nil end

    local part = hrp
    if Config.AimHead then
        part = head
    else
        local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
        if torso then
            part = torso
        end
    end
    return part, hrp
end

local function player_allowed(player, cam_pos)
    if player == LocalPlayer or not player.Parent then return false end
    if Config.TeamCheck and LocalPlayer.Team ~= nil and player.Team == LocalPlayer.Team then return false end
    local part, hrp = target_part_for(player)
    if not part then return false end
    if (cam_pos - hrp.Position).Magnitude > Config.AimDistance then return false end
    return true, part, hrp
end

local function find_aim_target(camera)
    local cam_pos = camera.CFrame.Position
    local viewport = camera.ViewportSize
    local center = Vector2.new(viewport.X * 0.5, viewport.Y * 0.5)

    -- 1) mantém o alvo atual enquanto estiver vivo e dentro da distância
    if aim_target_player then
        local ok, part, hrp = player_allowed(aim_target_player, cam_pos)
        if ok then
            aim_last_pos = hrp.Position
            return part.Position
        end
        aim_target_player = nil
    end

    local best_player = nil
    local best_pos = nil
    local best_root = nil
    local best_score = math.huge

    -- 2) aquisição inicial: dentro do círculo de FOV e da distância
    for _, player in ipairs(Players:GetPlayers()) do
        local ok, part, hrp = player_allowed(player, cam_pos)
        if ok then
            local screen_pos, on_screen = camera:WorldToViewportPoint(part.Position)
            if on_screen and screen_pos.Z > 0 then
                local offset = (Vector2.new(screen_pos.X, screen_pos.Y) - center).Magnitude
                if offset <= Config.AimFOV then
                    local dist = (cam_pos - hrp.Position).Magnitude
                    local score = offset + dist * 0.02
                    if score < best_score then
                        best_score = score
                        best_player = player
                        best_pos = part.Position
                        best_root = hrp.Position
                    end
                end
            end
        end
    end

    -- 3) troca automática após abate: próximo mais perto de onde o alvo caiu
    if not best_player and aim_last_pos then
        for _, player in ipairs(Players:GetPlayers()) do
            local ok, part, hrp = player_allowed(player, cam_pos)
            if ok then
                local chain = (hrp.Position - aim_last_pos).Magnitude
                local dist = (cam_pos - hrp.Position).Magnitude
                local score = chain + dist * 0.05
                if score < best_score then
                    best_score = score
                    best_player = player
                    best_pos = part.Position
                    best_root = hrp.Position
                end
            end
        end
    end

    if best_player then
        aim_target_player = best_player
        aim_last_pos = best_root
        return best_pos
    end

    return nil
end

local AIM_RENDER_NAME = "UrbanESP_Aim"

local function aim_step(dt)
    if not Config.AimEnabled or not (aim_held or aim_touch_held) then
        aim_target_player = nil
        aim_last_pos = nil
        return
    end

    local camera = workspace.CurrentCamera
    local lp_char = LocalPlayer.Character
    local lp_humanoid = lp_char and lp_char:FindFirstChildOfClass("Humanoid")
    if not camera or not lp_char or not lp_humanoid or lp_humanoid.Health <= 0 then return end

    local target_pos = find_aim_target(camera)
    if not target_pos then return end

    local cam_pos = camera.CFrame.Position
    local desired = CFrame.lookAt(cam_pos, target_pos)
    local smooth = math.clamp(Config.AimSmooth / 100, 0, 0.95)
    local alpha = 1 - smooth ^ math.max(dt * 60, 0.0001)
    camera.CFrame = camera.CFrame:Lerp(desired, math.clamp(alpha, 0, 1))
end

local function start_aim()
    local ok = pcall(function()
        RunService:UnbindFromRenderStep(AIM_RENDER_NAME)
        RunService:BindToRenderStep(AIM_RENDER_NAME, Enum.RenderPriority.Camera.Value + 1, aim_step)
    end)
    if not ok then
        RunService.RenderStepped:Connect(aim_step)
    end
end
local function setup_highlight_esp()
    local highlights = {}

    local function get_highlight(player)
        if highlights[player] then return highlights[player] end
        local h = Instance.new("Highlight")
        h.Name = "UrbanESP_Highlight"
        h.FillTransparency = 0.65
        h.OutlineTransparency = 0
        h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        h.Parent = workspace
        highlights[player] = h
        return h
    end

    task.spawn(function()
        while true do
            local lp = LocalPlayer
            for _, player in ipairs(Players:GetPlayers()) do
                if player ~= lp and player.Parent then
                    local h = get_highlight(player)
                    local char = player.Character
                    local humanoid = char and char:FindFirstChildOfClass("Humanoid")
                    local alive = humanoid ~= nil and humanoid.Health > 0
                    local same_team = Config.TeamCheck and lp.Team ~= nil and player.Team == lp.Team
                    local color = theme_colors(player)
                    h.Enabled = Config.Enabled and alive and not same_team
                    h.Adornee = char
                    h.FillColor = color
                    h.OutlineColor = color
                end
            end
            for player, h in pairs(highlights) do
                if not player.Parent then
                    h:Destroy()
                    highlights[player] = nil
                end
            end
            task.wait(0.15)
        end
    end)
end

local function start_esp()
    local ok = false
    if Drawing then
        ok = pcall(setup_drawing_esp)
    end
    if not ok then
        pcall(setup_highlight_esp)
    end
end

-- ============================================================
-- GUI
-- ============================================================

local gui = new_instance("ScreenGui", {
    Name = "UrbanESP",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 500,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})

-- parent da GUI: PlayerGui primeiro (mais compatível e sempre visível),
-- com protect_gui se existir; fallback pra CoreGui / gethui só se PlayerGui falhar
do
    local parented = false
    if typeof(syn) == "table" and type(syn.protect_gui) == "function" then
        parented = pcall(function()
            syn.protect_gui(gui)
            gui.Parent = PlayerGui
        end)
    end
    if not parented then
        parented = pcall(function()
            gui.Parent = PlayerGui
        end)
    end
    if not parented then
        pcall(function()
            gui.Parent = game:GetService("CoreGui")
        end)
        if not gui.Parent then
            pcall(function()
                if typeof(gethui) == "function" then
                    gui.Parent = gethui()
                end
            end)
        end
    end
end

local function make_draggable(frame, area)
    local state = { dragging = false, moved = false, start_pos = nil, start_input = nil }

    area.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            state.dragging = true
            state.moved = false
            state.start_pos = frame.Position
            state.start_input = input.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    state.dragging = false
                end
            end)
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if not state.dragging then return end
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            local delta = input.Position - state.start_input
            if math.abs(delta.X) + math.abs(delta.Y) > 3 then
                state.moved = true
            end
            local p = state.start_pos
            frame.Position = UDim2.new(p.X.Scale, p.X.Offset + delta.X, p.Y.Scale, p.Y.Offset + delta.Y)
        end
    end)

    return state
end

local function make_switch(parent, anchor_point, position, initial, on_changed)
    local state = initial and true or false

    local track = new_instance("Frame", {
        Parent = parent,
        AnchorPoint = anchor_point,
        Position = position,
        Size = UDim2.fromOffset(46, 26),
        BackgroundColor3 = state and Color3.new(1, 1, 1) or C.off_track,
        BorderSizePixel = 0,
    })
    corner(track, 999)

    local grad = new_instance("UIGradient", {
        Parent = track,
        Color = ColorSequence.new(C.accent, C.accent2),
        Enabled = state,
    })

    local knob = new_instance("Frame", {
        Parent = track,
        AnchorPoint = Vector2.new(0, 0.5),
        Position = state and UDim2.new(1, -23, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
        Size = UDim2.fromOffset(20, 20),
        BackgroundColor3 = state and Color3.new(1, 1, 1) or C.knob_off,
        BorderSizePixel = 0,
        ZIndex = 2,
    })
    corner(knob, 999)

    local switch = {}

    function switch.set(value, silent)
        state = value and true or false
        if state then
            track.BackgroundColor3 = Color3.new(1, 1, 1)
            grad.Enabled = true
        else
            grad.Enabled = false
            track.BackgroundColor3 = C.off_track
        end
        local info = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
        TweenService:Create(knob, info, {
            Position = state and UDim2.new(1, -23, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
            BackgroundColor3 = state and Color3.new(1, 1, 1) or C.knob_off,
        }):Play()
        if not silent and on_changed then
            on_changed(state)
        end
    end

    local hit = new_instance("TextButton", {
        Parent = track,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 3,
    })
    hit.Activated:Connect(function()
        switch.set(not state)
    end)

    return switch
end

-- ============================================================
-- PANEL
-- ============================================================

local PANEL_W = 388
local PAD_X = 18
local CONTENT_W = PANEL_W - PAD_X * 2

local panel = new_instance("Frame", {
    Name = "Panel",
    Parent = gui,
    Position = UDim2.fromOffset(34, 34),
    Size = UDim2.fromOffset(PANEL_W, 601),
    BackgroundColor3 = Color3.new(1, 1, 1),
    BorderSizePixel = 0,
})
corner(panel, 20)
stroke(panel, Color3.new(1, 1, 1), 0.91, 1)
new_instance("UIGradient", {
    Parent = panel,
    Color = ColorSequence.new(Color3.fromRGB(16, 20, 27), Color3.fromRGB(8, 11, 16)),
    Rotation = 90,
})

local top_line = new_instance("Frame", {
    Parent = panel,
    Position = UDim2.new(0, 26, 0, 0),
    Size = UDim2.new(1, -52, 0, 2),
    BackgroundColor3 = Color3.new(1, 1, 1),
    BorderSizePixel = 0,
    ZIndex = 2,
})
corner(top_line, 1)
new_instance("UIGradient", {
    Parent = top_line,
    Color = ColorSequence.new(C.accent, C.accent2),
    Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.5, 0),
        NumberSequenceKeypoint.new(1, 1),
    }),
})

local HEADER_Y = 18

local header = new_instance("Frame", {
    Name = "Header",
    Parent = panel,
    Position = UDim2.fromOffset(PAD_X, HEADER_Y),
    Size = UDim2.fromOffset(CONTENT_W, 40),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Active = true,
})
local panel_drag = make_draggable(panel, header)

-- Logo
local logo = new_instance("Frame", {
    Parent = header,
    Position = UDim2.fromOffset(0, 0),
    Size = UDim2.fromOffset(40, 40),
    BackgroundColor3 = Color3.new(1, 1, 1),
    BorderSizePixel = 0,
})
corner(logo, 13)
new_instance("UIGradient", {
    Parent = logo,
    Color = ColorSequence.new(C.accent, C.accent2),
    Rotation = 45,
})

local logo_dark = Color3.fromRGB(6, 19, 13)

local ring = new_instance("Frame", {
    Parent = logo,
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(16, 16),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
})
corner(ring, UDim.new(1, 0))
stroke(ring, logo_dark, 0, 2.2)

local function logo_tick(size, position, anchor)
    return new_instance("Frame", {
        Parent = logo,
        Size = size,
        Position = position,
        AnchorPoint = anchor,
        BackgroundColor3 = logo_dark,
        BorderSizePixel = 0,
    })
end
logo_tick(UDim2.fromOffset(2, 9), UDim2.fromOffset(20, 2), Vector2.new(0.5, 0))
logo_tick(UDim2.fromOffset(2, 9), UDim2.fromOffset(20, 38), Vector2.new(0.5, 1))
logo_tick(UDim2.fromOffset(9, 2), UDim2.fromOffset(2, 20), Vector2.new(0, 0.5))
logo_tick(UDim2.fromOffset(9, 2), UDim2.fromOffset(38, 20), Vector2.new(1, 0.5))

local logo_dot = new_instance("Frame", {
    Parent = logo,
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(4, 4),
    BackgroundColor3 = logo_dark,
    BorderSizePixel = 0,
})
corner(logo_dot, 999)

text_label(header, {
    Name = "Title",
    Position = UDim2.fromOffset(50, 0),
    Size = UDim2.fromOffset(190, 19),
    Text = 'URBAN <font color="#00FF9C">ESP</font>',
    RichText = true,
    Font = Enum.Font.GothamBlack,
    TextSize = 16,
    TextColor3 = Color3.new(1, 1, 1),
})

text_label(header, {
    Name = "Subtitle",
    Position = UDim2.fromOffset(50, 21),
    Size = UDim2.fromOffset(220, 14),
    Text = "URBAN RELOAD · V1.0",
    Font = Enum.Font.GothamBold,
    TextSize = 10,
    TextColor3 = C.dim,
})

-- Pílula ONLINE
local online_pill = new_instance("Frame", {
    Parent = header,
    AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -36, 0.5, 0),
    Size = UDim2.fromOffset(70, 22),
    BackgroundColor3 = C.accent,
    BackgroundTransparency = 0.92,
    BorderSizePixel = 0,
})
corner(online_pill, 999)
local online_stroke = stroke(online_pill, C.accent, 0.78, 1)

local online_dot = new_instance("Frame", {
    Parent = online_pill,
    AnchorPoint = Vector2.new(0, 0.5),
    Position = UDim2.fromOffset(9, 11),
    Size = UDim2.fromOffset(5, 5),
    BackgroundColor3 = C.accent,
    BorderSizePixel = 0,
})
corner(online_dot, 999)

local online_label = text_label(online_pill, {
    Position = UDim2.fromOffset(18, 0),
    Size = UDim2.fromOffset(48, 22),
    Text = "ONLINE",
    Font = Enum.Font.GothamBold,
    TextSize = 10,
    TextColor3 = C.accent,
})

-- Botão minimizar
local close_btn = new_instance("TextButton", {
    Parent = header,
    Name = "Minimize",
    AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, 0, 0.5, 0),
    Size = UDim2.fromOffset(28, 28),
    BackgroundColor3 = Color3.new(1, 1, 1),
    BackgroundTransparency = 0.955,
    Text = "",
    AutoButtonColor = false,
    BorderSizePixel = 0,
})
corner(close_btn, 9)
local close_stroke = stroke(close_btn, Color3.new(1, 1, 1), 0.93, 1)

for _, rot in ipairs({ 45, -45 }) do
    new_instance("Frame", {
        Parent = close_btn,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(11, 2),
        BackgroundColor3 = Color3.fromRGB(154, 163, 176),
        BorderSizePixel = 0,
        Rotation = rot,
    })
end

close_btn.MouseEnter:Connect(function()
    TweenService:Create(close_stroke, TweenInfo.new(0.12), { Color = C.accent, Transparency = 0.6 }):Play()
end)
close_btn.MouseLeave:Connect(function()
    TweenService:Create(close_stroke, TweenInfo.new(0.12), { Color = Color3.new(1, 1, 1), Transparency = 0.93 }):Play()
end)

-- ============================================================
-- TABS + PÁGINAS
-- ============================================================

local function add_gradient(parent, color_a, color_b, rotation)
    return new_instance("UIGradient", {
        Parent = parent,
        Color = ColorSequence.new(color_a, color_b),
        Rotation = rotation or 0,
    })
end

local function add_section(parent, title, right_text, y_pos)
    text_label(parent, {
        Position = UDim2.fromOffset(2, y_pos),
        Size = UDim2.fromOffset(CONTENT_W - 4, 14),
        Text = title,
        Font = Enum.Font.GothamBold,
        TextSize = 10,
        TextColor3 = Color3.fromRGB(114, 124, 138),
    })
    if right_text then
        text_label(parent, {
            Position = UDim2.fromOffset(2, y_pos),
            Size = UDim2.fromOffset(CONTENT_W - 4, 14),
            Text = right_text,
            Font = Enum.Font.GothamMedium,
            TextSize = 10,
            TextColor3 = Color3.fromRGB(79, 88, 102),
            TextXAlignment = Enum.TextXAlignment.Right,
        })
    end
end

local PAGE_TOP = 124

local tab_bar = new_instance("Frame", {
    Parent = panel,
    Position = UDim2.fromOffset(PAD_X, 72),
    Size = UDim2.fromOffset(CONTENT_W, 38),
    BackgroundColor3 = Color3.new(1, 1, 1),
    BackgroundTransparency = 0.97,
    BorderSizePixel = 0,
})
corner(tab_bar, 12)
stroke(tab_bar, Color3.new(1, 1, 1), 0.95, 1)

local TAB_W = (CONTENT_W - 8 - 4) / 2
local tab_widgets = {}

local function make_tab(label, index)
    local x = 4 + (index - 1) * (TAB_W + 4)
    local btn = new_instance("TextButton", {
        Parent = tab_bar,
        Position = UDim2.fromOffset(x, 4),
        Size = UDim2.fromOffset(TAB_W, 30),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        BorderSizePixel = 0,
    })
    corner(btn, 9)

    local active_bg = new_instance("Frame", {
        Parent = btn,
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        Visible = false,
    })
    corner(active_bg, 9)
    add_gradient(active_bg, Color3.fromRGB(13, 54, 42), Color3.fromRGB(12, 30, 28), 0)
    stroke(active_bg, C.accent, 0.60, 1)

    local lbl = text_label(btn, {
        Size = UDim2.fromScale(1, 1),
        Text = label,
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        TextColor3 = C.muted,
        TextXAlignment = Enum.TextXAlignment.Center,
        ZIndex = 2,
    })

    return { btn = btn, active_bg = active_bg, lbl = lbl }
end

tab_widgets.esp = make_tab("ESP", 1)
tab_widgets.aim = make_tab("AIM", 2)

local ESP_PAGE_H = 390
local AIM_PAGE_H = 436

local esp_page = new_instance("Frame", {
    Parent = panel,
    Position = UDim2.fromOffset(PAD_X, PAGE_TOP),
    Size = UDim2.fromOffset(CONTENT_W, ESP_PAGE_H),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
})

local aim_page = new_instance("Frame", {
    Parent = panel,
    Position = UDim2.fromOffset(PAD_X, PAGE_TOP),
    Size = UDim2.fromOffset(CONTENT_W, AIM_PAGE_H),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Visible = false,
})

-- ============================================================
-- PÁGINA ESP
-- ============================================================

local set_master
local y = 0

local hero = new_instance("Frame", {
    Parent = esp_page,
    Position = UDim2.fromOffset(0, 0),
    Size = UDim2.fromOffset(CONTENT_W, 62),
    BackgroundColor3 = Color3.new(1, 1, 1),
    BorderSizePixel = 0,
})
corner(hero, 14)
add_gradient(hero, C.hero_a, C.hero_b, 0)
stroke(hero, C.accent, 0.76, 1)

local hero_icon = new_instance("Frame", {
    Parent = hero,
    Position = UDim2.fromOffset(13, 14),
    Size = UDim2.fromOffset(34, 34),
    BackgroundColor3 = C.accent,
    BackgroundTransparency = 0.87,
    BorderSizePixel = 0,
})
corner(hero_icon, 10)
stroke(hero_icon, C.accent, 0.78, 1)

local hero_icon_ring = new_instance("Frame", {
    Parent = hero_icon,
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(13, 13),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
})
corner(hero_icon_ring, 999)
stroke(hero_icon_ring, C.accent, 0.15, 2)

local hero_icon_dot = new_instance("Frame", {
    Parent = hero_icon,
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(5, 5),
    BackgroundColor3 = C.accent,
    BorderSizePixel = 0,
})
corner(hero_icon_dot, 999)

local hero_title = text_label(hero, {
    Name = "HeroTitle",
    Position = UDim2.fromOffset(58, 13),
    Size = UDim2.fromOffset(190, 18),
    Text = "ESP ativo",
    Font = Enum.Font.GothamBold,
    TextSize = 14,
    TextColor3 = Color3.new(1, 1, 1),
})

local hero_sub = text_label(hero, {
    Name = "HeroSub",
    Position = UDim2.fromOffset(58, 31),
    Size = UDim2.fromOffset(215, 16),
    Text = "Jogadores visíveis na tela",
    Font = Enum.Font.Gotham,
    TextSize = 11,
    TextColor3 = C.muted,
})

local master_switch = make_switch(hero, Vector2.new(1, 0.5), UDim2.new(1, -13, 0.5, 0), Config.Enabled, function(state)
    set_master(state)
end)

y = 62 + 12
add_section(esp_page, "VISUAL", "6 módulos", y)
y = y + 14 + 8

local CHIP_W = (CONTENT_W - 8) / 2
local CHIP_H = 36

local function make_chip(parent, x_pos, y_pos, label_text, key)
    local btn = new_instance("TextButton", {
        Parent = parent,
        Position = UDim2.fromOffset(x_pos, y_pos),
        Size = UDim2.fromOffset(CHIP_W, CHIP_H),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 0.968,
        Text = "",
        AutoButtonColor = false,
        BorderSizePixel = 0,
    })
    corner(btn, 11)
    local btn_stroke = stroke(btn, Color3.new(1, 1, 1), 0.94, 1)

    local active_bg = new_instance("Frame", {
        Parent = btn,
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 1,
    })
    corner(active_bg, 11)
    add_gradient(active_bg, C.chip_on_a, C.chip_on_b, 0)

    local dot = new_instance("Frame", {
        Parent = btn,
        Position = UDim2.fromOffset(12, 14),
        Size = UDim2.fromOffset(7, 7),
        BackgroundColor3 = C.dim,
        BorderSizePixel = 0,
        ZIndex = 2,
    })
    corner(dot, 999)

    local lbl = text_label(btn, {
        Position = UDim2.fromOffset(26, 0),
        Size = UDim2.fromOffset(CHIP_W - 56, CHIP_H),
        Text = label_text,
        Font = Enum.Font.GothamMedium,
        TextSize = 12,
        TextColor3 = C.muted,
        ZIndex = 2,
    })

    local chk = new_instance("Frame", {
        Parent = btn,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -11, 0.5, 0),
        Size = UDim2.fromOffset(15, 15),
        BackgroundColor3 = C.accent,
        BackgroundTransparency = 0.93,
        BorderSizePixel = 0,
        ZIndex = 2,
    })
    corner(chk, 999)

    local chk_mark = text_label(chk, {
        Size = UDim2.fromScale(1, 1),
        Text = "✓",
        Font = Enum.Font.GothamBold,
        TextSize = 10,
        TextColor3 = Color3.fromRGB(4, 18, 12),
        TextXAlignment = Enum.TextXAlignment.Center,
        ZIndex = 3,
        Visible = false,
    })

    local is_on = false

    local function refresh()
        is_on = Config[key] and true or false
        active_bg.Visible = is_on
        btn_stroke.Color = is_on and C.accent or Color3.new(1, 1, 1)
        btn_stroke.Transparency = is_on and 0.66 or 0.94
        lbl.TextColor3 = is_on and Color3.fromRGB(239, 255, 248) or C.muted
        dot.BackgroundColor3 = is_on and C.accent or C.dim
        chk.BackgroundColor3 = is_on and C.accent or Color3.new(1, 1, 1)
        chk.BackgroundTransparency = is_on and 0 or 0.95
        chk_mark.Visible = is_on
    end

    refresh()

    btn.Activated:Connect(function()
        Config[key] = not Config[key]
        refresh()
    end)

    btn.MouseEnter:Connect(function()
        if not is_on then
            TweenService:Create(btn_stroke, TweenInfo.new(0.12), { Transparency = 0.84 }):Play()
        end
    end)
    btn.MouseLeave:Connect(function()
        if not is_on then
            TweenService:Create(btn_stroke, TweenInfo.new(0.12), { Transparency = 0.94 }):Play()
        end
    end)

    return refresh
end

local chip_defs = {
    { label = "Nome", key = "ShowName" },
    { label = "Vida", key = "ShowHealth" },
    { label = "Distância", key = "ShowDistance" },
    { label = "Linha", key = "ShowTracer" },
    { label = "Caixa", key = "ShowBox" },
    { label = "Equipe", key = "TeamCheck" },
}

for index, def in ipairs(chip_defs) do
    local col = (index - 1) % 2
    local row = math.floor((index - 1) / 2)
    make_chip(esp_page, col * (CHIP_W + 8), y + row * (CHIP_H + 8), def.label, def.key)
end

y = y + CHIP_H * 3 + 8 * 2

y = y + 12
add_section(esp_page, "ALCANCE", "em studs", y)
y = y + 14 + 8

local function make_slider(parent, y_pos, title, min_val, max_val, initial, suffix, step, on_change)
    local card = new_instance("Frame", {
        Parent = parent,
        Position = UDim2.fromOffset(0, y_pos),
        Size = UDim2.fromOffset(CONTENT_W, 56),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 0.968,
        BorderSizePixel = 0,
    })
    corner(card, 12)
    stroke(card, Color3.new(1, 1, 1), 0.945, 1)

    text_label(card, {
        Position = UDim2.fromOffset(13, 10),
        Size = UDim2.fromOffset(200, 16),
        Text = title,
        Font = Enum.Font.GothamMedium,
        TextSize = 12,
        TextColor3 = Color3.fromRGB(182, 191, 203),
    })

    local pill = new_instance("Frame", {
        Parent = card,
        AnchorPoint = Vector2.new(1, 0),
        Position = UDim2.new(1, -13, 0, 8),
        Size = UDim2.fromOffset(58, 20),
        BackgroundColor3 = C.accent,
        BackgroundTransparency = 0.90,
        BorderSizePixel = 0,
    })
    corner(pill, 7)
    stroke(pill, C.accent, 0.80, 1)

    local pill_label = text_label(pill, {
        Size = UDim2.fromScale(1, 1),
        Text = "",
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        TextColor3 = C.accent,
        TextXAlignment = Enum.TextXAlignment.Center,
    })

    local track_w = CONTENT_W - 30

    local track = new_instance("Frame", {
        Parent = card,
        Position = UDim2.fromOffset(15, 40),
        Size = UDim2.fromOffset(track_w, 6),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 0.915,
        BorderSizePixel = 0,
    })
    corner(track, 999)

    local fill = new_instance("Frame", {
        Parent = track,
        Position = UDim2.fromOffset(0, 0),
        Size = UDim2.new(0, 0, 1, 0),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
    })
    corner(fill, 999)
    add_gradient(fill, C.accent, C.accent2, 0)

    local knob = new_instance("Frame", {
        Parent = track,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.fromOffset(16, 16),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        ZIndex = 3,
    })
    corner(knob, 999)
    stroke(knob, C.accent, 0.35, 1.5)

    local hit = new_instance("TextButton", {
        Parent = card,
        Position = UDim2.fromOffset(0, 30),
        Size = UDim2.fromOffset(CONTENT_W, 26),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        ZIndex = 4,
    })

    local function apply(value, silent)
        local v = math.clamp(value, min_val, max_val)
        local rel = (v - min_val) / (max_val - min_val)
        fill.Size = UDim2.new(rel, 0, 1, 0)
        knob.Position = UDim2.new(rel, 0, 0.5, 0)
        pill_label.Text = tostring(v) .. suffix
        if not silent then
            on_change(v)
        end
    end

    local dragging = false

    local function set_from_x(x_abs)
        local rel = math.clamp((x_abs - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
        local raw = min_val + (max_val - min_val) * rel
        local value = math.floor(raw / step + 0.5) * step
        apply(value)
    end

    hit.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            set_from_x(input.Position.X)
        end
    end)

    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            set_from_x(input.Position.X)
        end
    end)

    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)

    apply(initial, true)
end

make_slider(esp_page, y, "Distância máxima", 100, 1000, Config.MaxDistance, " m", 50, function(v)
    Config.MaxDistance = v
end)
y = y + 56 + 8

make_slider(esp_page, y, "Tamanho do texto", 8, 24, Config.TextSize, " px", 1, function(v)
    Config.TextSize = v
end)
y = y + 56

y = y + 12
add_section(esp_page, "TEMA", "cor do ESP", y)
y = y + 14 + 8

local theme_card = new_instance("Frame", {
    Parent = esp_page,
    Position = UDim2.fromOffset(0, y),
    Size = UDim2.fromOffset(CONTENT_W, 56),
    BackgroundColor3 = Color3.new(1, 1, 1),
    BackgroundTransparency = 0.968,
    BorderSizePixel = 0,
})
corner(theme_card, 12)
stroke(theme_card, Color3.new(1, 1, 1), 0.945, 1)

text_label(theme_card, {
    Position = UDim2.fromOffset(13, 10),
    Size = UDim2.fromOffset(150, 16),
    Text = "Cor do ESP",
    Font = Enum.Font.GothamMedium,
    TextSize = 12,
    TextColor3 = Color3.fromRGB(182, 191, 203),
})

local theme_name = text_label(theme_card, {
    Position = UDim2.fromOffset(13, 28),
    Size = UDim2.fromOffset(150, 16),
    Text = Themes[Config.ThemeIndex].Name,
    Font = Enum.Font.GothamBold,
    TextSize = 11,
    TextColor3 = C.accent,
})

local SWATCH_SIZE = 22
local SWATCH_GAP = 10
local swatch_total = #Themes * SWATCH_SIZE + (#Themes - 1) * SWATCH_GAP
local swatch_start_x = CONTENT_W - 13 - swatch_total
local swatch_y = (56 - SWATCH_SIZE) / 2
local swatch_rings = {}

for index, theme in ipairs(Themes) do
    local sx = swatch_start_x + (index - 1) * (SWATCH_SIZE + SWATCH_GAP)

    local swatch_ring = new_instance("Frame", {
        Parent = theme_card,
        Position = UDim2.fromOffset(sx - 4, swatch_y - 4),
        Size = UDim2.fromOffset(30, 30),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Visible = index == Config.ThemeIndex,
        ZIndex = 2,
    })
    corner(swatch_ring, 999)
    stroke(swatch_ring, Color3.new(1, 1, 1), 0.05, 1.5)
    swatch_rings[index] = swatch_ring

    local swatch = new_instance("TextButton", {
        Parent = theme_card,
        Position = UDim2.fromOffset(sx, swatch_y),
        Size = UDim2.fromOffset(SWATCH_SIZE, SWATCH_SIZE),
        BackgroundColor3 = Color3.new(1, 1, 1),
        Text = "",
        AutoButtonColor = false,
        BorderSizePixel = 0,
        ZIndex = 3,
    })
    corner(swatch, 999)
    add_gradient(swatch, theme.Box, theme.Enemy, 45)
    stroke(swatch, Color3.new(1, 1, 1), 0.82, 1.5)

    swatch.Activated:Connect(function()
        Config.ThemeIndex = index
        theme_name.Text = theme.Name
        for i, r in ipairs(swatch_rings) do
            r.Visible = (i == index)
        end
    end)
end
-- ============================================================
-- PÁGINA AIM
-- ============================================================

local update_aim_ui

local aim_hero = new_instance("Frame", {
    Parent = aim_page,
    Position = UDim2.fromOffset(0, 0),
    Size = UDim2.fromOffset(CONTENT_W, 62),
    BackgroundColor3 = Color3.new(1, 1, 1),
    BorderSizePixel = 0,
})
corner(aim_hero, 14)
add_gradient(aim_hero, C.hero_a, C.hero_b, 0)
stroke(aim_hero, C.accent, 0.76, 1)

local aim_icon = new_instance("Frame", {
    Parent = aim_hero,
    Position = UDim2.fromOffset(13, 14),
    Size = UDim2.fromOffset(34, 34),
    BackgroundColor3 = C.accent,
    BackgroundTransparency = 0.87,
    BorderSizePixel = 0,
})
corner(aim_icon, 10)
stroke(aim_icon, C.accent, 0.78, 1)

local aim_icon_ring = new_instance("Frame", {
    Parent = aim_icon,
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(15, 15),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
})
corner(aim_icon_ring, 999)
stroke(aim_icon_ring, C.accent, 0.15, 2)

local aim_icon_dot = new_instance("Frame", {
    Parent = aim_icon,
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(5, 5),
    BackgroundColor3 = C.accent,
    BorderSizePixel = 0,
})
corner(aim_icon_dot, 999)

text_label(aim_hero, {
    Position = UDim2.fromOffset(58, 13),
    Size = UDim2.fromOffset(190, 18),
    Text = "Aimbot",
    Font = Enum.Font.GothamBold,
    TextSize = 14,
    TextColor3 = Color3.new(1, 1, 1),
})

local aim_sub = text_label(aim_hero, {
    Position = UDim2.fromOffset(58, 31),
    Size = UDim2.fromOffset(215, 16),
    Text = "",
    Font = Enum.Font.Gotham,
    TextSize = 11,
    TextColor3 = C.muted,
    TextTruncate = Enum.TextTruncate.AtEnd,
})

local aim_switch = make_switch(aim_hero, Vector2.new(1, 0.5), UDim2.new(1, -13, 0.5, 0), Config.AimEnabled, function(state)
    Config.AimEnabled = state
    if not state then
        aim_held = false
        aim_touch_held = false
    end
    if update_aim_ui then
        update_aim_ui()
    end
end)

add_section(aim_page, "MIRA", "limites", 74)

make_chip(aim_page, 0, 96, "Cabeça", "AimHead")
make_chip(aim_page, CHIP_W + 8, 96, "Círculo FOV", "ShowFOV")

add_section(aim_page, "ALCANCE", "studs / px / %", 144)

make_slider(aim_page, 166, "Distância do alvo", 50, 600, Config.AimDistance, " m", 25, function(v)
    Config.AimDistance = v
end)

make_slider(aim_page, 230, "Raio do FOV", 40, 500, Config.AimFOV, " px", 10, function(v)
    Config.AimFOV = v
end)

make_slider(aim_page, 294, "Suavização", 0, 90, Config.AimSmooth, " %", 5, function(v)
    Config.AimSmooth = v
end)

add_section(aim_page, "TECLA", "segure para mirar", 362)

local bind_card = new_instance("Frame", {
    Parent = aim_page,
    Position = UDim2.fromOffset(0, 384),
    Size = UDim2.fromOffset(CONTENT_W, 52),
    BackgroundColor3 = Color3.new(1, 1, 1),
    BackgroundTransparency = 0.968,
    BorderSizePixel = 0,
})
corner(bind_card, 12)
stroke(bind_card, Color3.new(1, 1, 1), 0.945, 1)

text_label(bind_card, {
    Position = UDim2.fromOffset(13, 9),
    Size = UDim2.fromOffset(200, 16),
    Text = "Tecla de mira",
    Font = Enum.Font.GothamMedium,
    TextSize = 12,
    TextColor3 = Color3.fromRGB(182, 191, 203),
})

local aim_bind_hint = text_label(bind_card, {
    Position = UDim2.fromOffset(13, 27),
    Size = UDim2.fromOffset(200, 15),
    Text = "segure para travar no alvo",
    Font = Enum.Font.GothamMedium,
    TextSize = 10,
    TextColor3 = C.accent,
})

local aim_bind_btn = new_instance("TextButton", {
    Parent = bind_card,
    AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -13, 0.5, 0),
    Size = UDim2.fromOffset(84, 26),
    BackgroundColor3 = Color3.new(1, 1, 1),
    BackgroundTransparency = 0.90,
    Text = "",
    AutoButtonColor = false,
    BorderSizePixel = 0,
})
corner(aim_bind_btn, 8)
local aim_bind_stroke = stroke(aim_bind_btn, Color3.new(1, 1, 1), 0.87, 1)

local aim_bind_label = text_label(aim_bind_btn, {
    Size = UDim2.fromScale(1, 1),
    Text = bind_name(Config.AimBind),
    Font = Enum.Font.GothamBold,
    TextSize = 10,
    TextColor3 = Color3.fromRGB(231, 237, 244),
    TextXAlignment = Enum.TextXAlignment.Center,
})
-- ============================================================
-- FOOTER (keybind do ESP)
-- ============================================================

local FOOTER_GAP = 14
local FOOTER_H = 38

local footer = new_instance("Frame", {
    Parent = panel,
    Position = UDim2.fromOffset(PAD_X, PAGE_TOP + ESP_PAGE_H + FOOTER_GAP),
    Size = UDim2.fromOffset(CONTENT_W, FOOTER_H),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
})

new_instance("Frame", {
    Parent = footer,
    Position = UDim2.fromOffset(0, 0),
    Size = UDim2.fromOffset(CONTENT_W, 1),
    BackgroundColor3 = Color3.new(1, 1, 1),
    BackgroundTransparency = 0.94,
    BorderSizePixel = 0,
})

text_label(footer, {
    Position = UDim2.fromOffset(2, 14),
    Size = UDim2.fromOffset(50, 24),
    Text = "Alternar",
    Font = Enum.Font.GothamMedium,
    TextSize = 11,
    TextColor3 = Color3.fromRGB(127, 136, 149),
})

local keybind_btn = new_instance("TextButton", {
    Parent = footer,
    Position = UDim2.fromOffset(58, 14),
    Size = UDim2.fromOffset(66, 24),
    BackgroundColor3 = Color3.new(1, 1, 1),
    BackgroundTransparency = 0.90,
    Text = "",
    AutoButtonColor = false,
    BorderSizePixel = 0,
})
corner(keybind_btn, 8)
local keybind_stroke = stroke(keybind_btn, Color3.new(1, 1, 1), 0.87, 1)

local keybind_label = text_label(keybind_btn, {
    Size = UDim2.fromScale(1, 1),
    Text = Config.ToggleKey.Name:upper(),
    Font = Enum.Font.GothamBold,
    TextSize = 10,
    TextColor3 = Color3.fromRGB(231, 237, 244),
    TextXAlignment = Enum.TextXAlignment.Center,
})

local footer_hint = text_label(footer, {
    Position = UDim2.fromOffset(2, 14),
    Size = UDim2.fromOffset(CONTENT_W - 4, 24),
    Text = "arraste pelo topo · ESP",
    Font = Enum.Font.GothamMedium,
    TextSize = 10,
    TextColor3 = Color3.fromRGB(79, 88, 102),
    TextXAlignment = Enum.TextXAlignment.Right,
})

-- ============================================================
-- BOTÃO FLUTUANTE (minimizado)
-- ============================================================

local float_btn = new_instance("TextButton", {
    Name = "FloatButton",
    Parent = gui,
    AnchorPoint = Vector2.new(0, 1),
    Position = UDim2.new(0, 34, 1, -34),
    Size = UDim2.fromOffset(248, 56),
    BackgroundTransparency = 1,
    Text = "",
    AutoButtonColor = false,
    Visible = false,
    BorderSizePixel = 0,
})
local float_drag = make_draggable(float_btn, float_btn)

local float_bg = new_instance("Frame", {
    Parent = float_btn,
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = Color3.fromRGB(11, 15, 21),
    BackgroundTransparency = 0.06,
    BorderSizePixel = 0,
})
corner(float_bg, 999)
stroke(float_bg, C.accent, 0.68, 1)

local float_logo = new_instance("Frame", {
    Parent = float_btn,
    Position = UDim2.fromOffset(10, 10),
    Size = UDim2.fromOffset(36, 36),
    BackgroundColor3 = Color3.new(1, 1, 1),
    BorderSizePixel = 0,
})
corner(float_logo, 999)
add_gradient(float_logo, C.accent, C.accent2, 45)

local float_ring = new_instance("Frame", {
    Parent = float_logo,
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(14, 14),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
})
corner(float_ring, 999)
stroke(float_ring, logo_dark, 0, 2)

local float_dot = new_instance("Frame", {
    Parent = float_logo,
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(4, 4),
    BackgroundColor3 = logo_dark,
    BorderSizePixel = 0,
    ZIndex = 2,
})
corner(float_dot, 999)

text_label(float_btn, {
    Position = UDim2.fromOffset(56, 11),
    Size = UDim2.fromOffset(100, 15),
    Text = "URBAN ESP",
    Font = Enum.Font.GothamBlack,
    TextSize = 12,
    TextColor3 = Color3.new(1, 1, 1),
})

local float_sub = text_label(float_btn, {
    Position = UDim2.fromOffset(56, 27),
    Size = UDim2.fromOffset(100, 14),
    Text = "",
    Font = Enum.Font.GothamMedium,
    TextSize = 10,
    TextColor3 = C.muted,
    TextTruncate = Enum.TextTruncate.AtEnd,
})

local float_key = new_instance("Frame", {
    Parent = float_btn,
    AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -14, 0.5, 0),
    Size = UDim2.fromOffset(66, 24),
    BackgroundColor3 = Color3.new(1, 1, 1),
    BackgroundTransparency = 0.90,
    BorderSizePixel = 0,
    ZIndex = 3,
})
corner(float_key, 8)
stroke(float_key, Color3.new(1, 1, 1), 0.87, 1)

local float_key_label = text_label(float_key, {
    Size = UDim2.fromScale(1, 1),
    Text = Config.ToggleKey.Name:upper(),
    Font = Enum.Font.GothamBold,
    TextSize = 10,
    TextColor3 = Color3.fromRGB(231, 237, 244),
    TextXAlignment = Enum.TextXAlignment.Center,
})

-- ============================================================
-- BOTÃO AIM (segurar na tela — funciona no toque)
-- ============================================================

local aim_btn = new_instance("TextButton", {
    Name = "AimButton",
    Parent = gui,
    AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -22, 0.62, 0),
    Size = UDim2.fromOffset(64, 64),
    BackgroundTransparency = 1,
    Text = "",
    AutoButtonColor = false,
    Visible = false,
    BorderSizePixel = 0,
})
make_draggable(aim_btn, aim_btn)

local aim_btn_bg = new_instance("Frame", {
    Parent = aim_btn,
    Size = UDim2.fromScale(1, 1),
    BackgroundColor3 = Color3.fromRGB(11, 15, 21),
    BackgroundTransparency = 0.10,
    BorderSizePixel = 0,
})
corner(aim_btn_bg, 999)
local aim_btn_stroke = stroke(aim_btn_bg, C.accent, 0.45, 1.5)

local aim_btn_ring = new_instance("Frame", {
    Parent = aim_btn,
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.40),
    Size = UDim2.fromOffset(26, 26),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
})
corner(aim_btn_ring, 999)
local aim_btn_ring_stroke = stroke(aim_btn_ring, C.accent, 0.1, 2)

local aim_btn_dot = new_instance("Frame", {
    Parent = aim_btn,
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.40),
    Size = UDim2.fromOffset(6, 6),
    BackgroundColor3 = C.accent,
    BorderSizePixel = 0,
})
corner(aim_btn_dot, 999)

local aim_btn_label = text_label(aim_btn, {
    Position = UDim2.fromOffset(0, 42),
    Size = UDim2.fromOffset(64, 14),
    Text = "AIM",
    Font = Enum.Font.GothamBold,
    TextSize = 10,
    TextColor3 = C.accent,
    TextXAlignment = Enum.TextXAlignment.Center,
})

local function set_aim_btn_pressed(pressed)
    if pressed then
        aim_btn_bg.BackgroundColor3 = C.accent
        aim_btn_bg.BackgroundTransparency = 0
        aim_btn_stroke.Color = C.accent
        aim_btn_stroke.Transparency = 0
        aim_btn_ring_stroke.Color = logo_dark
        aim_btn_ring_stroke.Transparency = 0
        aim_btn_dot.BackgroundColor3 = logo_dark
        aim_btn_label.TextColor3 = logo_dark
    else
        aim_btn_bg.BackgroundColor3 = Color3.fromRGB(11, 15, 21)
        aim_btn_bg.BackgroundTransparency = 0.10
        aim_btn_stroke.Color = C.accent
        aim_btn_stroke.Transparency = 0.45
        aim_btn_ring_stroke.Color = C.accent
        aim_btn_ring_stroke.Transparency = 0.1
        aim_btn_dot.BackgroundColor3 = C.accent
        aim_btn_label.TextColor3 = C.accent
    end
end

aim_btn.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        aim_touch_held = true
        set_aim_btn_pressed(true)
    end
end)

aim_btn.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        aim_touch_held = false
        set_aim_btn_pressed(false)
    end
end)
-- ============================================================
-- WATERMARK (canto superior direito)
-- ============================================================

local wm = new_instance("Frame", {
    Name = "Watermark",
    Parent = gui,
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -24, 0, 22),
    Size = UDim2.fromOffset(0, 30),
    AutomaticSize = Enum.AutomaticSize.X,
    BackgroundColor3 = Color3.fromRGB(9, 12, 17),
    BackgroundTransparency = 0.28,
    BorderSizePixel = 0,
})
corner(wm, 999)
stroke(wm, Color3.new(1, 1, 1), 0.91, 1)

new_instance("UIListLayout", {
    Parent = wm,
    FillDirection = Enum.FillDirection.Horizontal,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    SortOrder = Enum.SortOrder.LayoutOrder,
    Padding = UDim.new(0, 8),
})
new_instance("UIPadding", {
    Parent = wm,
    PaddingLeft = UDim.new(0, 11),
    PaddingRight = UDim.new(0, 13),
})

local wm_dot = new_instance("Frame", {
    Parent = wm,
    LayoutOrder = 1,
    Size = UDim2.fromOffset(6, 6),
    BackgroundColor3 = C.accent,
    BorderSizePixel = 0,
})
corner(wm_dot, 999)

text_label(wm, {
    LayoutOrder = 2,
    AutomaticSize = Enum.AutomaticSize.X,
    Size = UDim2.fromOffset(0, 30),
    Text = "URBAN ESP",
    Font = Enum.Font.GothamBold,
    TextSize = 11,
    TextColor3 = Color3.fromRGB(233, 238, 244),
})

local wm_count = text_label(wm, {
    LayoutOrder = 3,
    AutomaticSize = Enum.AutomaticSize.X,
    Size = UDim2.fromOffset(0, 30),
    Text = "· 0 jogadores",
    Font = Enum.Font.GothamMedium,
    TextSize = 10,
    TextColor3 = C.muted,
})

local function update_player_count()
    local count = 0
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then
            count = count + 1
        end
    end
    wm_count.Text = string.format("· %d jogador%s", count, count == 1 and "" or "es")
end

update_player_count()
Players.PlayerAdded:Connect(update_player_count)
Players.PlayerRemoving:Connect(update_player_count)

-- ============================================================
-- ABAS
-- ============================================================

local function switch_tab(name)
    local is_esp = (name == "esp")
    esp_page.Visible = is_esp
    aim_page.Visible = not is_esp

    local page_h = is_esp and ESP_PAGE_H or AIM_PAGE_H
    local footer_y = PAGE_TOP + page_h + FOOTER_GAP
    footer.Position = UDim2.fromOffset(PAD_X, footer_y)
    panel.Size = UDim2.fromOffset(PANEL_W, footer_y + FOOTER_H + 14)

    footer_hint.Text = is_esp and "arraste pelo topo · ESP" or "arraste pelo topo · AIM"

    for tab_name, widget in pairs(tab_widgets) do
        local active = (tab_name == name)
        widget.active_bg.Visible = active
        widget.lbl.TextColor3 = active and Color3.fromRGB(239, 255, 248) or C.muted
    end
end

for tab_name, widget in pairs(tab_widgets) do
    widget.btn.Activated:Connect(function()
        switch_tab(tab_name)
    end)
end

-- ============================================================
-- AÇÕES (textos, master, minimizar, keybinds)
-- ============================================================

local function update_float_sub()
    local txt = Config.Enabled and "ativo" or "pausado"
    if Config.AimEnabled then
        txt = txt .. " + aim"
    end
    float_sub.Text = txt .. " · " .. Config.ToggleKey.Name:upper()
end

local function update_key_ui()
    local name = Config.ToggleKey.Name:upper()
    local w = math.clamp(30 + #name * 7, 54, 110)
    keybind_label.Text = name
    keybind_btn.Size = UDim2.fromOffset(w, 24)
    float_key_label.Text = name
    float_key.Size = UDim2.fromOffset(w, 24)
end

update_aim_ui = function()
    local name = bind_name(Config.AimBind)
    aim_sub.Text = Config.AimEnabled and ("armado · " .. name .. " ou botão AIM") or "desligado"
    aim_bind_label.Text = name
    local w = math.clamp(24 + #name * 7, 60, 110)
    aim_bind_btn.Size = UDim2.fromOffset(w, 26)
    aim_bind_hint.Text = Config.AimEnabled and "segure o botão AIM ou a tecla" or "ligue o aimbot acima"
    aim_bind_hint.TextColor3 = Config.AimEnabled and C.accent or C.dim
    aim_btn.Visible = Config.AimEnabled
    if not Config.AimEnabled then
        aim_touch_held = false
        set_aim_btn_pressed(false)
    end
    update_float_sub()
end

local function apply_master_ui()
    local on = Config.Enabled
    hero_title.Text = on and "ESP ativo" or "ESP pausado"
    hero_sub.Text = on and "Jogadores visíveis na tela" or ("desligado · " .. Config.ToggleKey.Name:upper())
    online_label.Text = on and "ONLINE" or "PAUSADO"
    online_label.TextColor3 = on and C.accent or C.dim
    online_dot.BackgroundColor3 = on and C.accent or C.dim
    online_pill.BackgroundColor3 = on and C.accent or C.dim
    online_stroke.Color = on and C.accent or C.dim
    wm_dot.BackgroundColor3 = on and C.accent or C.dim
    update_float_sub()
end

set_master = function(value, silent)
    Config.Enabled = value and true or false
    if master_switch and not silent then
        master_switch.set(Config.Enabled, true)
    end
    apply_master_ui()
end

local function set_minimized(minimized)
    panel.Visible = not minimized
    float_btn.Visible = minimized
end

close_btn.Activated:Connect(function()
    set_minimized(true)
end)

float_btn.Activated:Connect(function()
    if float_drag.moved then return end
    set_minimized(false)
end)

local listening_esp = false
local listening_aim = false

keybind_btn.Activated:Connect(function()
    listening_esp = true
    keybind_label.Text = "..."
    keybind_stroke.Color = C.accent
    keybind_stroke.Transparency = 0.2
end)

local function stop_esp_listen()
    listening_esp = false
    keybind_stroke.Color = Color3.new(1, 1, 1)
    keybind_stroke.Transparency = 0.87
    keybind_label.Text = Config.ToggleKey.Name:upper()
end

aim_bind_btn.Activated:Connect(function()
    listening_aim = true
    aim_bind_label.Text = "..."
    aim_bind_stroke.Color = C.accent
    aim_bind_stroke.Transparency = 0.2
end)

local function stop_aim_listen()
    listening_aim = false
    aim_bind_stroke.Color = Color3.new(1, 1, 1)
    aim_bind_stroke.Transparency = 0.87
    update_aim_ui()
end

UserInputService.InputBegan:Connect(function(input, game_processed)
    if listening_esp then
        if input.UserInputType == Enum.UserInputType.Keyboard then
            listening_esp = false
            Config.ToggleKey = input.KeyCode
            keybind_stroke.Color = Color3.new(1, 1, 1)
            keybind_stroke.Transparency = 0.87
            update_key_ui()
            apply_master_ui()
        elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
            stop_esp_listen()
        end
        return
    end

    if listening_aim then
        if input.UserInputType == Enum.UserInputType.Keyboard then
            listening_aim = false
            Config.AimBind = { kind = "key", key = input.KeyCode }
            aim_bind_stroke.Color = Color3.new(1, 1, 1)
            aim_bind_stroke.Transparency = 0.87
            update_aim_ui()
        elseif input.UserInputType == Enum.UserInputType.MouseButton2 or input.UserInputType == Enum.UserInputType.MouseButton3 then
            listening_aim = false
            Config.AimBind = { kind = "mouse", button = input.UserInputType }
            aim_bind_stroke.Color = Color3.new(1, 1, 1)
            aim_bind_stroke.Transparency = 0.87
            update_aim_ui()
        elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
            stop_aim_listen()
        end
        return
    end

    if game_processed then return end

    if bind_matches(Config.AimBind, input) then
        aim_held = true
    end

    if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == Config.ToggleKey then
        set_master(not Config.Enabled)
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if bind_matches(Config.AimBind, input) then
        aim_held = false
    end
end)

-- ============================================================
-- START
-- ============================================================

start_esp()
start_aim()
update_key_ui()
update_aim_ui()
set_master(Config.Enabled, true)
switch_tab("esp")

print("[Urban ESP] carregado — GUI aberta. ESP: " .. Config.ToggleKey.Name:upper() .. " | AIM: segure " .. bind_name(Config.AimBind) .. " ou o botão AIM")
