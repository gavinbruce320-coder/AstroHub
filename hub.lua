-- file: hub.lua
-- target: Roblox, executor with Drawing.new + getgenv + HttpGet
-- host this file at a raw URL, then loadstring it (see last line)

local Players       = game:GetService("Players")
local RunService    = game:GetService("RunService")
local UserInput     = game:GetService("UserInputService")
local TweenService  = game:GetService("TweenService")
local CoreGui       = game:FindService("CoreGui") or game:GetService("CoreGui")

local LP   = Players.LocalPlayer
local Cam  = workspace.CurrentCamera
local Mouse = LP:GetMouse()

if getgenv().__HUB_LOADED then getgenv().__HUB_UNLOAD() end
getgenv().__HUB_LOADED = true

----------------------------------------------------------------
-- CONFIG
----------------------------------------------------------------
local CFG = {
    ESP = {
        Enabled    = true,
        TeamCheck  = false,
        Box        = true,
        Name       = true,
        Health     = true,
        Tracer     = true,
        MaxDist    = 2000,
        BoxColor   = Color3.fromRGB(255, 64, 64),
        AllyColor  = Color3.fromRGB(64, 255, 64),
        NameColor  = Color3.fromRGB(255,255,255),
        TracerFrom = "bottom", -- bottom | center | mouse
    },
    AIM = {
        Enabled    = true,
        Key        = Enum.UserInputType.MouseButton2, -- hold to aim
        TeamCheck  = false,
        WallCheck  = true,
        Part       = "Head", -- Head | HumanoidRootPart
        FOV        = 120,
        Smooth     = 0.25, -- 0 = instant, 1 = none
        MaxDist    = 1500,
        ShowFOV    = true,
        FOVColor   = Color3.fromRGB(255,255,255),
    },
}

----------------------------------------------------------------
-- DRAWINGS
----------------------------------------------------------------
local function D(t, p) local d = Drawing.new(t); for k,v in pairs(p) do d[k]=v end return d end
local FOVCircle = D("Circle", { Thickness=1, NumSides=64, Transparency=1, Color=CFG.AIM.FOVColor, Filled=false, Visible=false })
local Sets = {}

local function makeSet()
    return {
        box    = D("Square",{Thickness=1,Filled=false,Transparency=1,Visible=false}),
        boxOut = D("Square",{Thickness=3,Filled=false,Transparency=1,Color=Color3.new(0,0,0),Visible=false}),
        name   = D("Text",{Size=13,Center=true,Outline=true,Visible=false}),
        hpbg   = D("Square",{Thickness=1,Filled=true,Transparency=1,Color=Color3.new(0,0,0),Visible=false}),
        hp     = D("Square",{Thickness=1,Filled=true,Transparency=1,Visible=false}),
        tracer = D("Line",{Thickness=1,Transparency=1,Visible=false}),
    }
end
local function hide(s) for _,d in pairs(s) do d.Visible=false end end
local function clear(p)
    local s=Sets[p]; if not s then return end
    for _,d in pairs(s) do pcall(function() d:Remove() end) end
    Sets[p]=nil
end

local function alive(p)
    local c=p.Character; if not c then return end
    local hrp=c:FindFirstChild("HumanoidRootPart")
    local hum=c:FindFirstChildOfClass("Humanoid")
    local head=c:FindFirstChild("Head")
    if not(hrp and hum and head) or hum.Health<=0 then return end
    return c,hrp,hum,head
end

local function tracerOrigin()
    local vp=Cam.ViewportSize
    local o=CFG.ESP.TracerFrom
    if o=="mouse"  then return Vector2.new(Mouse.X, Mouse.Y) end
    if o=="center" then return Vector2.new(vp.X/2, vp.Y/2) end
    return Vector2.new(vp.X/2, vp.Y)
end

----------------------------------------------------------------
-- ESP TICK
----------------------------------------------------------------
local function updateESP()
    if not CFG.ESP.Enabled then
        for _,s in pairs(Sets) do hide(s) end
        return
    end
    for _,plr in ipairs(Players:GetPlayers()) do
        if plr~=LP then
            local s=Sets[plr] or (function() Sets[plr]=makeSet(); return Sets[plr] end)()
            local char,hrp,hum,head = alive(plr)
            if not char then hide(s)
            elseif CFG.ESP.TeamCheck and plr.Team==LP.Team then hide(s)
            else
                local dist=(Cam.CFrame.Position-hrp.Position).Magnitude
                if dist>CFG.ESP.MaxDist then hide(s)
                else
                    local top,tv    = Cam:WorldToViewportPoint(head.Position+Vector3.new(0,0.5,0))
                    local bot,bv    = Cam:WorldToViewportPoint(hrp.Position -Vector3.new(0,3,0))
                    if tv and bv then
                        local h=bot.Y-top.Y
                        local w=h/2
                        local x=top.X-w/2
                        local y=top.Y
                        local color = (CFG.ESP.TeamCheck and plr.Team==LP.Team) and CFG.ESP.AllyColor or CFG.ESP.BoxColor

                        if CFG.ESP.Box then
                            s.boxOut.Size=Vector2.new(w,h); s.boxOut.Position=Vector2.new(x,y); s.boxOut.Visible=true
                            s.box.Size   =Vector2.new(w,h); s.box.Position   =Vector2.new(x,y); s.box.Color=color; s.box.Visible=true
                        else s.box.Visible=false; s.boxOut.Visible=false end

                        if CFG.ESP.Name then
                            s.name.Text=string.format("%s  [%dm]",plr.Name,math.floor(dist))
                            s.name.Position=Vector2.new(top.X,y-15)
                            s.name.Color=CFG.ESP.NameColor
                            s.name.Visible=true
                        else s.name.Visible=false end

                        if CFG.ESP.Health then
                            local r=math.clamp(hum.Health/hum.MaxHealth,0,1)
                            s.hpbg.Size=Vector2.new(3,h); s.hpbg.Position=Vector2.new(x-6,y); s.hpbg.Visible=true
                            s.hp.Size=Vector2.new(3,h*r); s.hp.Position=Vector2.new(x-6,y+h*(1-r))
                            s.hp.Color=Color3.fromRGB(math.floor(255*(1-r)),math.floor(255*r),0)
                            s.hp.Visible=true
                        else s.hpbg.Visible=false; s.hp.Visible=false end

                        if CFG.ESP.Tracer then
                            local o=tracerOrigin()
                            s.tracer.From=o
                            s.tracer.To=Vector2.new(top.X,y+h)
                            s.tracer.Color=color
                            s.tracer.Visible=true
                        else s.tracer.Visible=false end
                    else hide(s) end
                end
            end
        end
    end
end

----------------------------------------------------------------
-- AIMBOT
----------------------------------------------------------------
local aimHeld=false
local smoothedPos

local function visible(from, to, ignore)
    local p=RaycastParams.new()
    p.FilterDescendantsInstances={ignore, LP.Character}
    p.FilterType=Enum.RaycastFilterType.Exclude
    local r=workspace:Raycast(from,(to-from),p)
    return not r
end

local function pickTarget()
    local best, bestD
    local vp=Cam.ViewportSize
    local center=Vector2.new(vp.X/2,vp.Y/2)
    for _,plr in ipairs(Players:GetPlayers()) do
        if plr~=LP and not(CFG.AIM.TeamCheck and plr.Team==LP.Team) then
            local char,hrp,_,head=alive(plr)
            local part = char and char:FindFirstChild(CFG.AIM.Part)
            if part then
                local d=(Cam.CFrame.Position-part.Position).Magnitude
                if d<=CFG.AIM.MaxDist then
                    local sp,on=Cam:WorldToViewportPoint(part.Position)
                    if on then
                        local off=(Vector2.new(sp.X,sp.Y)-center).Magnitude
                        if off<=CFG.AIM.FOV/2 then
                            if not CFG.AIM.WallCheck or visible(Cam.CFrame.Position,part.Position,char) then
                                if not bestD or off<bestD then bestD=off; best=part end
                            end
                        end
                    end
                end
            end
        end
    end
    return best
end

local function updateAim()
    FOVCircle.Visible = CFG.AIM.Enabled and CFG.AIM.ShowFOV
    if FOVCircle.Visible then
        local vp=Cam.ViewportSize
        FOVCircle.Position=Vector2.new(vp.X/2,vp.Y/2)
        FOVCircle.Radius=CFG.AIM.FOV/2
        FOVCircle.Color=CFG.AIM.FOVColor
    end
    if not(CFG.AIM.Enabled and aimHeld) then smoothedPos=nil; return end
    local t=pickTarget(); if not t then return end
    local sp=Cam:WorldToViewportPoint(t.Position)
    local target=Vector2.new(sp.X,sp.Y)
    smoothedPos = smoothedPos or Vector2.new(Mouse.X,Mouse.Y)
    smoothedPos = smoothedPos:Lerp(target, 1 - CFG.AIM.Smooth)
    mousemoverel((smoothedPos.X-Mouse.X), (smoothedPos.Y-Mouse.Y))
end

----------------------------------------------------------------
-- UI
----------------------------------------------------------------
local gui=Instance.new("ScreenGui")
gui.Name="Hub_"..tostring(math.random(1e6,9e6))
gui.ResetOnSpawn=false
gui.IgnoreGuiInset=true
gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
pcall(function() gui.Parent = (syn and syn.protect_gui and (syn.protect_gui(gui) or gui)) or (gethui and gethui()) or CoreGui end)
if not gui.Parent then gui.Parent = CoreGui end

local function mk(cls,props,parent)
    local i=Instance.new(cls)
    for k,v in pairs(props) do i[k]=v end
    i.Parent=parent
    return i
end

local main = mk("Frame",{
    Size=UDim2.new(0,340,0,320),
    Position=UDim2.new(0,80,0,120),
    BackgroundColor3=Color3.fromRGB(20,20,24),
    BorderSizePixel=0,
    Active=true, Draggable=true,
},gui)
mk("UICorner",{CornerRadius=UDim.new(0,8)},main)
mk("UIStroke",{Color=Color3.fromRGB(60,60,70),Thickness=1},main)

local titleBar=mk("Frame",{Size=UDim2.new(1,0,0,32),BackgroundColor3=Color3.fromRGB(28,28,34),BorderSizePixel=0},main)
mk("UICorner",{CornerRadius=UDim.new(0,8)},titleBar)
mk("Frame",{Size=UDim2.new(1,0,0,1),Position=UDim2.new(0,0,1,-1),BackgroundColor3=Color3.fromRGB(60,60,70),BorderSizePixel=0},titleBar)
mk("TextLabel",{
    Size=UDim2.new(1,-40,1,0),Position=UDim2.new(0,12,0,0),
    BackgroundTransparency=1,Text="hub — esp & aim",
    Font=Enum.Font.GothamBold,TextSize=13,TextColor3=Color3.fromRGB(230,230,240),
    TextXAlignment=Enum.TextXAlignment.Left,
},titleBar)
local closeBtn=mk("TextButton",{
    Size=UDim2.new(0,28,0,20),Position=UDim2.new(1,-34,0,6),
    BackgroundColor3=Color3.fromRGB(180,60,60),BorderSizePixel=0,
    Text="×",Font=Enum.Font.GothamBold,TextSize=16,TextColor3=Color3.new(1,1,1),
},titleBar)
mk("UICorner",{CornerRadius=UDim.new(0,4)},closeBtn)

-- tabs
local tabBar=mk("Frame",{Size=UDim2.new(1,-16,0,26),Position=UDim2.new(0,8,0,40),BackgroundTransparency=1},main)
local pageHolder=mk("Frame",{Size=UDim2.new(1,-16,1,-78),Position=UDim2.new(0,8,0,72),BackgroundTransparency=1},main)

local pages={}
local function newPage(name)
    local p=mk("ScrollingFrame",{
        Size=UDim2.new(1,0,1,0),BackgroundTransparency=1,BorderSizePixel=0,
        ScrollBarThickness=3,Visible=false,CanvasSize=UDim2.new(0,0,0,0),
        ScrollBarImageColor3=Color3.fromRGB(80,80,90),
    },pageHolder)
    local l=mk("UIListLayout",{Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder},p)
    l:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        p.CanvasSize=UDim2.new(0,0,0,l.AbsoluteContentSize.Y+8)
    end)
    pages[name]=p
    return p
end

local function showPage(name)
    for n,p in pairs(pages) do p.Visible=(n==name) end
end

local tabBtns={}
local function newTab(name,order)
    local b=mk("TextButton",{
        Size=UDim2.new(0,70,1,0),Position=UDim2.new(0,(order-1)*74,0,0),
        BackgroundColor3=Color3.fromRGB(32,32,38),BorderSizePixel=0,
        Text=name,Font=Enum.Font.Gotham,TextSize=12,TextColor3=Color3.fromRGB(200,200,210),
    },tabBar)
    mk("UICorner",{CornerRadius=UDim.new(0,4)},b)
    b.MouseButton1Click:Connect(function()
        for _,x in pairs(tabBtns) do x.BackgroundColor3=Color3.fromRGB(32,32,38); x.TextColor3=Color3.fromRGB(200,200,210) end
        b.BackgroundColor3=Color3.fromRGB(80,140,220)
        b.TextColor3=Color3.new(1,1,1)
        showPage(name)
    end)
    tabBtns[name]=b
    return b
end

newTab("ESP",1); newTab("Aim",2); newTab("Info",3)
newPage("ESP"); newPage("Aim"); newPage("Info")

-- controls
local function row(parent,height)
    return mk("Frame",{Size=UDim2.new(1,-4,0,height or 26),BackgroundColor3=Color3.fromRGB(28,28,34),BorderSizePixel=0},parent)
end

local function toggle(parent,label,getv,setv)
    local f=row(parent,28); mk("UICorner",{CornerRadius=UDim.new(0,4)},f)
    mk("TextLabel",{Size=UDim2.new(1,-54,1,0),Position=UDim2.new(0,10,0,0),BackgroundTransparency=1,
        Text=label,Font=Enum.Font.Gotham,TextSize=12,TextColor3=Color3.fromRGB(220,220,230),
        TextXAlignment=Enum.TextXAlignment.Left},f)
    local b=mk("TextButton",{Size=UDim2.new(0,36,0,16),Position=UDim2.new(1,-44,0,6),
        BackgroundColor3=Color3.fromRGB(60,60,70),BorderSizePixel=0,Text="",AutoButtonColor=false},f)
    mk("UICorner",{CornerRadius=UDim.new(1,0)},b)
    local knob=mk("Frame",{Size=UDim2.new(0,12,0,12),Position=UDim2.new(0,2,0,2),BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=0},b)
    mk("UICorner",{CornerRadius=UDim.new(1,0)},knob)
    local function render()
        local on=getv()
        TweenService:Create(b,TweenInfo.new(0.15),{BackgroundColor3=on and Color3.fromRGB(80,160,90) or Color3.fromRGB(60,60,70)}):Play()
        TweenService:Create(knob,TweenInfo.new(0.15),{Position=on and UDim2.new(1,-14,0,2) or UDim2.new(0,2,0,2)}):Play()
    end
    b.MouseButton1Click:Connect(function() setv(not getv()); render() end)
    render()
end

local function slider(parent,label,min,max,getv,setv)
    local f=row(parent,42); mk("UICorner",{CornerRadius=UDim.new(0,4)},f)
    local lab=mk("TextLabel",{Size=UDim2.new(1,-20,0,18),Position=UDim2.new(0,10,0,2),BackgroundTransparency=1,
        Text=label,Font=Enum.Font.Gotham,TextSize=12,TextColor3=Color3.fromRGB(220,220,230),
        TextXAlignment=Enum.TextXAlignment.Left},f)
    local bar=mk("Frame",{Size=UDim2.new(1,-20,0,6),Position=UDim2.new(0,10,0,26),BackgroundColor3=Color3.fromRGB(45,45,55),BorderSizePixel=0},f)
    mk("UICorner",{CornerRadius=UDim.new(1,0)},bar)
    local fill=mk("Frame",{Size=UDim2.new(0,0,1,0),BackgroundColor3=Color3.fromRGB(80,140,220),BorderSizePixel=0},bar)
    mk("UICorner",{CornerRadius=UDim.new(1,0)},fill)
    local function render()
        local v=getv()
        local r=(v-min)/(max-min)
        fill.Size=UDim2.new(r,0,1,0)
        lab.Text=string.format("%s: %s",label,tostring(math.floor(v*10)/10))
    end
    local dragging=false
    bar.InputBegan:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 then dragging=true end end)
    UserInput.InputEnded:Connect(function(i) if i.UserInputType==Enum.UserInputType.MouseButton1 then dragging=false end end)
    UserInput.InputChanged:Connect(function(i)
        if dragging and i.UserInputType==Enum.UserInputType.MouseMovement then
            local rel=math.clamp((i.Position.X-bar.AbsolutePosition.X)/bar.AbsoluteSize.X,0,1)
            setv(min+(max-min)*rel); render()
        end
    end)
    render()
end

-- ESP page
toggle(pages.ESP,"Enabled",         function() return CFG.ESP.Enabled end,  function(v) CFG.ESP.Enabled=v end)
toggle(pages.ESP,"Box",             function() return CFG.ESP.Box end,      function(v) CFG.ESP.Box=v end)
toggle(pages.ESP,"Name + Distance", function() return CFG.ESP.Name end,     function(v) CFG.ESP.Name=v end)
toggle(pages.ESP,"Health Bar",      function() return CFG.ESP.Health end,   function(v) CFG.ESP.Health=v end)
toggle(pages.ESP,"Tracers",         function() return CFG.ESP.Tracer end,   function(v) CFG.ESP.Tracer=v end)
toggle(pages.ESP,"Team Check",      function() return CFG.ESP.TeamCheck end,function(v) CFG.ESP.TeamCheck=v end)
slider(pages.ESP,"Max Distance",100,5000, function() return CFG.ESP.MaxDist end, function(v) CFG.ESP.MaxDist=v end)

-- Aim page
toggle(pages.Aim,"Enabled",    function() return CFG.AIM.Enabled end,   function(v) CFG.AIM.Enabled=v end)
toggle(pages.Aim,"Team Check", function() return CFG.AIM.TeamCheck end, function(v) CFG.AIM.TeamCheck=v end)
toggle(pages.Aim,"Wall Check", function() return CFG.AIM.WallCheck end, function(v) CFG.AIM.WallCheck=v end)
toggle(pages.Aim,"Show FOV",   function() return CFG.AIM.ShowFOV end,   function(v) CFG.AIM.ShowFOV=v end)
slider(pages.Aim,"FOV",10,500,     function() return CFG.AIM.FOV end,    function(v) CFG.AIM.FOV=v end)
slider(pages.Aim,"Smoothing",0,0.95,function() return CFG.AIM.Smooth end, function(v) CFG.AIM.Smooth=v end)
slider(pages.Aim,"Max Distance",100,5000,function() return CFG.AIM.MaxDist end, function(v) CFG.AIM.MaxDist=v end)

-- Info page
local info = mk("TextLabel",{
    Size=UDim2.new(1,-8,0,200),BackgroundTransparency=1,
    Font=Enum.Font.Gotham,TextSize=12,TextColor3=Color3.fromRGB(200,200,210),
    TextXAlignment=Enum.TextXAlignment.Left,TextYAlignment=Enum.TextYAlignment.Top,
    TextWrapped=true,
    Text=[[
Hold RIGHT MOUSE to aim.
Press RIGHT SHIFT to toggle the UI.
Press INSERT to unload.

Aim snaps to the closest target inside FOV.
Smoothing 0 = instant, higher = slower.
Requires an executor with Drawing + mousemoverel.
]],
},pages.Info)

showPage("ESP")
tabBtns.ESP.BackgroundColor3=Color3.fromRGB(80,140,220)
tabBtns.ESP.TextColor3=Color3.new(1,1,1)

----------------------------------------------------------------
-- INPUT
----------------------------------------------------------------
local uiVisible=true
UserInput.InputBegan:Connect(function(i,gpe)
    if gpe then return end
    if i.UserInputType==CFG.AIM.Key then aimHeld=true end
    if i.KeyCode==Enum.KeyCode.RightShift then uiVisible=not uiVisible; main.Visible=uiVisible end
    if i.KeyCode==Enum.KeyCode.Insert then getgenv().__HUB_UNLOAD() end
end)
UserInput.InputEnded:Connect(function(i)
    if i.UserInputType==CFG.AIM.Key then aimHeld=false end
end)
closeBtn.MouseButton1Click:Connect(function() main.Visible=false; uiVisible=false end)

----------------------------------------------------------------
-- LOOP + UNLOAD
----------------------------------------------------------------
Players.PlayerRemoving:Connect(clear)
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function() Cam=workspace.CurrentCamera end)

local conn = RunService.RenderStepped:Connect(function()
    updateESP()
    updateAim()
end)

getgenv().__HUB_UNLOAD = function()
    if conn then conn:Disconnect() end
    for p,_ in pairs(Sets) do clear(p) end
    pcall(function() FOVCircle:Remove() end)
    pcall(function() gui:Destroy() end)
    getgenv().__HUB_LOADED=nil
end
