--!strict
local Players=game:GetService("Players")
local storage=game:GetService("ReplicatedStorage")
local rules=require(storage.TableRules)
local remote=storage.QuarterTables
local tables=workspace:WaitForChild("Morrow Quarter").Tables
local matches={}
local playing={}
local replay={}
local nextInput={}
local display=require(script.Parent.BoardModels)
local function nearby(player,anchor)
    local char=player.Character
    local root=char and char:FindFirstChild("HumanoidRootPart")
    local human=char and char:FindFirstChildOfClass("Humanoid")
    return root and human and human.Health>0 and (root.Position-anchor.Position).Magnitude<=12
        and not player:GetAttribute("Cuffed") and (not anchor:GetAttribute("Basement") or player:GetAttribute("BasementMember"))
end
local function send(match,message)
    local state=match.state
    display(match.anchor,state)
    for index,player in match.players do
        local side=index==1 and 1 or -1
        local other=match.players[3-index]
        local status=message
        if not status then
            if state.kind=="Pairs" then
                local hint=match.lock and "Different cards. Try again" or match.first and "Find the same number" or "Pick any two cards"
                status=hint.."   •   "..match.found.."/6 pairs"
            elseif not other then status="Waiting for a second player"
            else
                status=(state.turn==side and "Your turn" or other.Name.." to move")..(state.check and "  •  Check" or "")
            end
        end
        remote:FireClient(player,"show",{kind=state.kind,cells=state.cells,turn=state.turn,ep=state.ep,moved=state.moved,
            lastFrom=state.lastFrom,lastTo=state.lastTo,winning=state.winning,
            side=side,status=status,waiting=not message and not other and not match.deck,
            first=match.first,locked=match.lock,ended=message~=nil,active=not message and not match.lock and (other~=nil or state.kind=="Pairs") and side==state.turn})
    end
end
local function finish(match,status,leaving)
    if matches[match.anchor]~=match then return end
    matches[match.anchor]=nil
    for _,link in match.links do link:Disconnect() end
    for index,p in match.players do
        playing[p]=nil
        if p==leaving then
            if p.Parent==Players then remote:FireClient(p,"close") end
        else
            replay[p]=match.anchor
        end
    end
    if leaving then
        local index=table.find(match.players,leaving)
        match.players[index]=nil
        if next(match.players) then
            send(match,"You win — opponent left the table")
        end
        display(match.anchor,rules.new(match.anchor.Name))
    else
        send(match,status)
    end
    match.anchor.ProximityPrompt.Enabled=true
    match.anchor.ProximityPrompt.ActionText="Play"
    if leaving then return end
    task.delay(4,function()
        if not matches[match.anchor] then display(match.anchor,rules.new(match.anchor.Name)) end
    end)
end
local function join(anchor,player)
    if playing[player] or not nearby(player,anchor) then return end
    nextInput[player]=nil
    local match=matches[anchor]
    if not match then
        match={anchor=anchor,players={},links={},state=rules.new(anchor.Name),tries=0,found=0}
        matches[anchor]=match
        if anchor.Name=="Pairs" then
            local deck={}
            for i=1,12 do deck[i]=math.ceil(i/2) end
            local random=Random.new()
            for i=12,2,-1 do
                local j=random:NextInteger(1,i)
                deck[i],deck[j]=deck[j],deck[i]
            end
            match.deck=deck
        end
    end
    local capacity=match.deck and 1 or 2
    if #match.players>=capacity then return end
    table.insert(match.players,player)
    replay[player]=nil
    playing[player]=match
    local human=player.Character:FindFirstChildOfClass("Humanoid")
    local function exit()
        if playing[player]==match then finish(match,"Left table",player) end
    end
    table.insert(match.links,human.Seated:Connect(function(sitting)
        if not sitting then exit() end
    end))
    table.insert(match.links,human.StateChanged:Connect(function(_,state)
        if state==Enum.HumanoidStateType.Jumping or state==Enum.HumanoidStateType.Dead then exit() end
    end))
    table.insert(match.links,player.CharacterRemoving:Connect(exit))
    match.last=time()
    anchor.ProximityPrompt.Enabled=#match.players<capacity
    anchor.ProximityPrompt.ActionText="Join game"
    send(match)
end
for _,anchor in tables:GetChildren() do
    display(anchor,rules.new(anchor.Name))
    anchor.ProximityPrompt.Triggered:Connect(function(player) join(anchor,player) end)
end
local function flip(match,i)
    local board=match.state.cells
    if type(i)~="number" or i%1~=0 or i<1 or i>12 or board[i]~=0 then return end
    board[i]=match.deck[i]
    match.last=time()
    local first=match.first
    match.first=i
    if first then
        match.first=nil
        match.tries+=1
        if board[first]~=board[i] then
            match.lock=true
            task.delay(1.6,function()
                if matches[match.anchor]~=match then return end
                board[first],board[i]=0,0
                match.lock=false
                send(match)
            end)
        else
            match.found+=1
            if match.found==6 then
                finish(match,"All 6 pairs found in "..match.tries.." attempts")
                return
            end
        end
    end
    send(match)
end
remote.OnServerEvent:Connect(function(player,action,a,b,promotion)
    local match=playing[player]
    if not match then
        local anchor=replay[player]
        if action=="again" and anchor then
            replay[player]=nil
            join(anchor,player)
            if not playing[player] then remote:FireClient(player,"close") end
        elseif action=="leave" then
            replay[player]=nil
        end
        return
    end
    if action=="leave" then finish(match,player.Name.." left the table",player) return end
    if action~="move" or match.lock then return end
    if not nearby(player,match.anchor) then
        remote:FireClient(player,"close")
        finish(match,"Opponent left the table",player)
        return
    end
    if (nextInput[player] or 0)>time() then return end
    nextInput[player]=time()+.08
    if match.deck then flip(match,a) return end
    if #match.players~=2 or match.players[match.state.turn==1 and 1 or 2]~=player then return end
    local ok,result=rules.play(match.state,a,b,promotion)
    if not ok then send(match) return end
    match.last=time()
    if result then
        finish(match,result=="Draw" and "Draw" or player.Name.." wins"..(result=="Checkmate" and " by checkmate" or ""))
    else send(match) end
end)
Players.PlayerRemoving:Connect(function(player)
    replay[player]=nil
    nextInput[player]=nil
    if playing[player] then finish(playing[player],"Opponent disconnected",player) end
end)
while task.wait(.35) do
    for anchor,match in matches do
        if time()-match.last>180 then finish(match,"Table timed out") continue end
        for _,player in match.players do
            if not nearby(player,anchor) then
                remote:FireClient(player,"close")
                finish(match,"Opponent left the table",player)
                break
            end
        end
    end
end
