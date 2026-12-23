--!strict
local player=game.Players.LocalPlayer
local replicated=game:GetService("ReplicatedStorage")
local rules=require(replicated:WaitForChild("TableRules"))
local remote=replicated:WaitForChild("QuarterTables")
local gui=Instance.new("ScreenGui")
gui.Name="MorrowBoard"
gui.ResetOnSpawn=false
gui.DisplayOrder=120
gui.Enabled=false
gui.Parent=player:WaitForChild("PlayerGui")
local function box(class,parent,color,x,y,w,h,text)
    local item=Instance.new(class)
    item.Size=UDim2.fromScale(w,h)
    item.Position=UDim2.fromScale(x,y)
    item.BackgroundColor3=Color3.fromHex(color)
    item.BorderSizePixel=0
    if text then
        item.Text=text
        item.TextColor3=Color3.fromHex("ffe8bf")
        item.Font=Enum.Font.GothamMedium
        item.TextScaled=true
        local limit=Instance.new("UITextSizeConstraint")
        limit.MaxTextSize=32
        limit.Parent=item
    end
    item.Parent=parent
    return item
end
local shade=box("TextButton",gui,"090c13",0,0,1,1,"")
shade.BackgroundTransparency=.15
shade.AutoButtonColor=false
shade.Modal=false
local frame=box("Frame",shade,"142826",.5,.5,.96,.96)
frame.AnchorPoint=Vector2.new(.5,.5)
local aspect=Instance.new("UIAspectRatioConstraint")
aspect.AspectRatio=.81
aspect.Parent=frame
local border=Instance.new("UIStroke")
border.Color=Color3.fromHex("c39a62")
border.Thickness=2
border.Parent=frame
local title=box("TextLabel",frame,"142826",.04,.015,.69,.056,"")
title.Font=Enum.Font.Garamond
local close=box("TextButton",frame,"853243",.76,.014,.21,.063,"Leave")
local status=box("TextLabel",frame,"142826",.04,.086,.92,.05,"")
local grid=box("Frame",frame,"261923",.03,.15,.94,.7614)
local help=box("TextLabel",frame,"142826",.025,.925,.95,.052,"")
local again=box("TextButton",frame,"27604E",.25,.92,.5,.066,"Play again")
again.Visible=false
again.Activated:Connect(function()
    if again.Visible then remote:FireServer("again") end
end)
local promote=box("Frame",frame,"221722",.04,.37,.92,.22)
promote.ZIndex=4
promote.Visible=false
local current
local selected
local pending
local buttons={}
local names={"Pawn","Knight","Bishop","Rook","Queen","King"}

local profiles={
    {"   ###   ","  #####  ","   ###   ","   ###   ","  #####  "," ####### "},
    {"  ## #   "," ######  ","###  ### ","##  #### ","   ####  "," ####### "},
    {"    #    ","   ## #  ","  ## ##  ","   ###   ","  #####  "," ####### "},
    {" ## # ## "," ####### ","  #####  ","  #####  ","  #####  "," ####### "},
    {"#   #   #","# # # # #"," ####### ","  #####  ","  #####  "," ####### "},
    {"    #    ","   ###   ","    #    "," ####### ","  #####  "," ####### "}
}
local function icon(btn,value)
    local color=value>0 and "fff1cb" or "ff8684"
    btn.Text=""
    for row,line in profiles[math.abs(value)] do
        local start=1
        while true do
            local a,b=line:find("#+",start)
            if not a then break end
            box("Frame",btn,color,.095+(a-1)*.09,.115+(row-1)*.116,.09*(b-a+1),.121)
            start=b+1
        end
    end
    box("Frame",btn,color,.12,.845,.76,.06)
end
local function highlight(index)
    for i,btn in buttons do
        btn.BackgroundColor3=btn:GetAttribute("Tile")
        local marker=btn:FindFirstChild("Target")
        if marker then marker:Destroy() end
    end
    selected=index
    help.Text="Choose a gold-outlined piece"
    if not index then return end
    buttons[index].BackgroundColor3=Color3.fromHex("da9e49")
    local moves=rules.targets(current,index)
    help.Text=names[math.abs(current.cells[index])].."  •  "..#moves.." legal moves"
    for _,i in moves do
        local target=buttons[i]
        target.BackgroundColor3=Color3.fromHex("187e75")
        if current.cells[i]==0 then
            local marker=box("Frame",target,"a3ffce",.32,.32,.36,.36)
            marker.Name="Target"
            Instance.new("UICorner",marker).CornerRadius=UDim.new(1,0)
        else
            local marker=Instance.new("UIStroke")
            marker.Name="Target"
            marker.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
            marker.Color=Color3.fromHex("63ffba")
            marker.Thickness=3
            marker.Parent=target
        end
    end
end
local function move(a,b,piece)
    current.active=false
    remote:FireServer("move",a,b,piece)
end
local lastClick=0
local function choose(i)
    if not current or promote.Visible or not (current.active or (current.waiting and current.kind=="Chess")) then return end
    if current.kind=="Pairs" and (current.cells[i]~=0 or time()-lastClick<.13) then return end
    if current.kind=="Pairs" then lastClick=time() end
    if current.kind=="Connect Four" and current.cells[(i-1)%7+1]~=0 then
        help.Text="That column is full. Choose another one."
        return
    end
    if current.kind=="Tic Tac Toe" and current.cells[i]~=0 then return end
    if current.kind~="Chess" then
        if current.kind=="Pairs" then
            remote:FireServer("move",i)
        else
            move(i)
        end
        return
    end
    if current.cells[i]*current.side>0 then
        if selected==i then highlight(nil) else highlight(i) end
    elseif current.active and selected and table.find(rules.targets(current,selected),i) then
        if math.abs(current.cells[selected])==1 and (i<=8 or i>=57) then
            pending=i
            promote.Visible=true
        else move(selected,i) end
    end
end
box("TextLabel",promote,"221722",0,.08,1,.28,"Promote pawn").ZIndex=5
for i=2,5 do
    local b=box("TextButton",promote,"673441",.015+(i-2)*.245,.44,.23,.45,names[i])
    b.ZIndex=5
    b.Activated:Connect(function()
        promote.Visible=false
        move(selected,pending,i)
    end)
end
local starterGui=game:GetService("StarterGui")
local backpack=Enum.CoreGuiType.Backpack
local previousBackpack
local connections={}
local input=game:GetService("UserInputService")
local function showPointer()
    shade.Modal=true
    input.MouseBehavior=Enum.MouseBehavior.Default
    input.MouseIconEnabled=true
end

local function restorePointer()
    shade.Modal=false
    input.MouseBehavior=Enum.MouseBehavior.Default
    input.MouseIconEnabled=true
end
local function leave(fromServer)
    if not gui.Enabled then return end
    gui.Enabled=false
    restorePointer()
    for _,connection in connections do connection:Disconnect() end
    table.clear(connections)
    if fromServer~=true and current then remote:FireServer("leave") end
    current=nil
    if previousBackpack~=nil then
        starterGui:SetCoreGuiEnabled(backpack,previousBackpack)
        previousBackpack=nil
    end
end
close.Activated:Connect(leave)
local function open()
    if gui.Enabled then return end
    previousBackpack=starterGui:GetCoreGuiEnabled(backpack)
    starterGui:SetCoreGuiEnabled(backpack,false)
    gui.Enabled=true
    showPointer()
    local humanoid=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
    if humanoid then
        humanoid:UnequipTools()
        table.insert(connections,humanoid.Seated:Connect(function(sitting)
            if not sitting then leave() end
        end))
        table.insert(connections,humanoid:GetPropertyChangedSignal("SeatPart"):Connect(function()
            if not humanoid.SeatPart then leave() end
        end))
        table.insert(connections,game:GetService("UserInputService").InputBegan:Connect(function(key)
            if (key.KeyCode==Enum.KeyCode.Space or key.KeyCode==Enum.KeyCode.ButtonA) and not game:GetService("UserInputService"):GetFocusedTextBox() then leave() end
        end))
        table.insert(connections,humanoid.Died:Connect(leave))
        table.insert(connections,humanoid.Jumping:Connect(function(active)
            if active then leave() end
        end))
    end
    table.insert(connections,game:GetService("UserInputService").JumpRequest:Connect(leave))
end
player.CharacterRemoving:Connect(leave)
local tips={Chess="Gold = playable piece   •   Mint = legal move",["Connect Four"]="Tap a column. Faint discs show where yours will land.",["Tic Tac Toe"]="Choose an empty square",Pairs="Match two identical numbers. Matched cards stay up."}
remote.OnClientEvent:Connect(function(action,state)
    if action=="close" then leave(true) return end
    if action~="show" or (state.ended and not gui.Enabled) then return end
    current=state
    selected=nil
    promote.Visible=false
    open()
    grid:ClearAllChildren()
    table.clear(buttons)
    local chess=state.kind=="Chess"
    local four=state.kind=="Connect Four"
    local pairsGame=state.kind=="Pairs"
    local columns=chess and 8 or four and 7 or pairsGame and 4 or 3
    local rows=four and 6 or pairsGame and 3 or columns
    local side=state.side==1 and "Ivory" or "Ruby"
    title.Text=state.kind..(pairsGame and "" or "   /   "..side)
    if state.kind=="Tic Tac Toe" then title.Text="Tic Tac Toe   /   "..(state.side==1 and "X" or "O") end
    status.Text=state.status
    help.Text=tips[state.kind]
    if state.waiting and not chess then help.Text="Ask a friend to join at the same table" end
    if state.waiting and chess then help.Text="Preview moves now. A second player starts the game." end
    help.Visible=not state.ended
    again.Visible=state.ended
    close.Text=state.ended and "Close" or "Leave"
    for n=1,columns*rows do
        local i=chess and state.side==-1 and 65-n or n
        local r=math.floor((n-1)/columns)
        local col=(n-1)%columns
        local value=state.cells[i]
        local color=(col+r)%2==0 and "85634a" or "344a47"
        local label=""
        if chess then label=""
        elseif pairsGame then label=value>0 and tostring(value) or "?"
            color=value==0 and "365851" or ({"ad463c","5060ac","8b6424","783f92","20836b","804455"})[value]
            if value>0 and not state.locked and state.first~=i then label="✓ "..label end
        elseif four then label="●" color="253936"
        elseif value~=0 then label=value==1 and "X" or "O" end
        if i==state.lastFrom or i==state.lastTo then color="81622f" end
        if state.winning and table.find(state.winning,i) then color="178161" end
        local btn=box("TextButton",grid,color,col/columns+.002,r/rows+.002,1/columns-.004,1/rows-.004,label)
        btn:SetAttribute("Tile",btn.BackgroundColor3)
        btn.Font=Enum.Font.GothamBold
        btn.TextColor3=Color3.fromHex((four and value==0) and "132021" or value<0 and "ff8088" or "fff0cd")
        btn.TextStrokeTransparency=.27
        btn:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize=64
        btn.AutoButtonColor=false
        if chess and value~=0 then
            icon(btn,value)
            if (state.active or state.waiting) and value*state.side>0 and #rules.targets(state,i)>0 then
                local border=Instance.new("UIStroke")
                border.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
                border.Color=Color3.fromHex("ffd66b")
                border.Thickness=2
                border.Parent=btn
            end
        end
        if four and state.active then
            local landing=i
            while landing>7 do landing-=7 end
            if state.cells[landing]==0 then
                while landing+7<=42 and state.cells[landing+7]==0 do landing+=7 end
                if landing==i then btn.TextColor3=Color3.fromHex(state.side==1 and "847d65" or "844b50") end
            end
        end
        if chess and i==state.lastTo then
            box("Frame",btn,"ffe29a",.12,.915,.76,.045)
        end
        buttons[i]=btn
        btn.Activated:Connect(function() choose(i) end)
    end
end)
