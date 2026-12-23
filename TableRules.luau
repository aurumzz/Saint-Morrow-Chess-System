--!strict
local Rules = {}
local function square(row, column)
    if row >= 1 and row <= 8 and column >= 1 and column <= 8 then
        return (row-1)*8 + column
    end
end

local function coordinates(index)
    return math.ceil(index/8), (index-1)%8+1
end

function Rules.new(kind)
    local state = {kind=kind, turn=1, cells=table.create(64,0), moved={}, quiet=0, history={}}
    if kind=="Chess" then
        for col, piece in {4,2,3,5,6,3,2,4} do
            state.cells[col]=-piece
            state.cells[col+8]=-1
            state.cells[col+48]=1
            state.cells[col+56]=piece
        end
        state.history[Rules.key(state)]=1
    end
    return state
end

local function reaches(board, a, b)
    local r,c = coordinates(a)
    local u,v = coordinates(b)
    local dr,dc = u-r,v-c
    local x,y = math.abs(dr),math.abs(dc)
    local piece = math.abs(board[a])
    if a==b or piece==0 then return false end
    if piece==1 then return dr==-math.sign(board[a]) and y==1 end
    if piece==2 then return x*y==2 end
    if piece==6 then return math.max(x,y)==1 end
    if x==y then
        if piece==4 then return false end
    elseif x*y==0 then
        if piece==3 then return false end
    else
        return false
    end
    for i=1,math.max(x,y)-1 do
        if board[square(r+i*math.sign(dr),c+i*math.sign(dc))]~=0 then return false end
    end
    return true
end

local function attacked(board, target, side)
    for i,piece in board do
        if piece*side<0 and reaches(board,i,target) then return true end
    end
    return false
end

local function legal(state,a,b,promotion)
    local board,side = state.cells,state.turn
    local piece = board[a]
    if piece*side<=0 or board[b]*side>0 or math.abs(board[b])==6 then return end
    local nextBoard
    local delta=b-a
    if math.abs(piece)==1 then
        if reaches(board,a,b) then
            if board[b]==0 then
                if b~=state.ep or board[b+8*side]~=-side then return end
                nextBoard=table.clone(board)
                nextBoard[b+8*side]=0
            end
        elseif board[b]~=0 or (delta~=-8*side and not (delta==-16*side and math.ceil(a/8)==(side==1 and 7 or 2) and board[a-8*side]==0)) then
            return
        end
        if b<=8 or b>=57 then piece=side*(promotion or 5) end
    elseif math.abs(piece)==6 and math.abs(delta)==2 then
        local dir=math.sign(delta)
        local rook=a+(dir==1 and 3 or -4)
        if a~=(side==1 and 61 or 5) or state.moved[a] or state.moved[rook] or board[rook]~=4*side then return end
        if board[a+dir]~=0 or board[b]~=0 or (dir==-1 and board[a-3]~=0) then return end
        if attacked(board,a,side) or attacked(board,a+dir,side) then return end
        nextBoard=table.clone(board)
        nextBoard[a+dir]=4*side
        nextBoard[rook]=0
    elseif not reaches(board,a,b) then return end
    nextBoard=nextBoard or table.clone(board)
    nextBoard[a]=0
    nextBoard[b]=piece
    if not attacked(nextBoard,table.find(nextBoard,6*side),side) then return nextBoard end
end

function Rules.targets(state,a)
    local result={}
    for b=1,64 do if legal(state,a,b) then table.insert(result,b) end end
    return result
end

function Rules.key(state)
    local key=table.concat(state.cells,",").."/"..state.turn
    for _,rook in {1,8,57,64} do
        local king=rook<=8 and 5 or 61
        if not state.moved[king] and not state.moved[rook] then key..="/"..rook end
    end
    if state.ep then
        for _,a in {state.ep+state.turn*8-1,state.ep+state.turn*8+1} do
            if state.cells[a]==state.turn and legal(state,a,state.ep) then key..="e"..state.ep end
        end
    end
    return key
end

local function chess(state,a,b,promotion)
    local board=legal(state,a,b,promotion)
    if not board then return false end
    local pawn=math.abs(state.cells[a])==1
    state.quiet=(pawn or state.cells[b]~=0) and 0 or state.quiet+1
    state.ep=pawn and math.abs(a-b)==16 and (a+b)/2 or nil
    state.moved[a],state.moved[b]=true,true
    state.lastFrom=a
    state.lastTo=b
    state.cells=board
    state.turn=-state.turn
    state.check=attacked(board,table.find(board,6*state.turn),state.turn)
    local canMove=false
    local material=0
    local bishops={}
    for i,piece in board do
        local value=math.abs(piece)
        if value==3 then
            local r,c=coordinates(i)
            bishops[(r+c)%2]=true
        elseif value==2 then material+=1
        elseif value~=6 and value~=0 then material+=2 end
        if piece*state.turn>0 and not canMove then
            for j=1,64 do if legal(state,i,j) then canMove=true break end end
        end
    end
    local key=Rules.key(state)
    state.history[key]=(state.history[key] or 0)+1
    if not canMove then return true,state.check and "Checkmate" or "Draw" end
    if state.history[key]>=3 or state.quiet>=100 or (material==0 and not (bishops[0] and bishops[1])) or (material==1 and not next(bishops)) then return true,"Draw" end
    return true
end

function Rules.play(state,a,b,promotion)
    local function valid(n,max)
        return type(n)=="number" and n%1==0 and n>=1 and n<=max
    end
    if state.kind=="Chess" then
        if not valid(a,64) or not valid(b,64) then return false end
        if promotion~=nil and (not valid(promotion,5) or promotion<2) then return false end
        return chess(state,a,b,promotion)
    end
    local four=state.kind=="Connect Four"
    local width,height,needed=four and 7 or 3,four and 6 or 3,four and 4 or 3
    if not valid(a,width*height) then return false end
    local cells=state.cells
    local col=(a-1)%width+1
    if four then
        a=col
        while a+width<=width*height and cells[a+width]==0 do a+=width end
    end
    if cells[a]~=0 then return false end
    state.lastTo=a
    cells[a]=state.turn
    state.turn=-state.turn
    for _,dir in {{0,1},{1,0},{1,1},{1,-1}} do
        local line={a}
        for _,sign in {-1,1} do
            for i=1,needed-1 do
                local r=math.ceil(a/width)+dir[1]*sign*i
                local c=col+dir[2]*sign*i
                if r<1 or r>height or c<1 or c>width or cells[(r-1)*width+c]~=cells[a] then break end
                table.insert(line,(r-1)*width+c)
            end
        end
        if #line>=needed then state.winning=line return true,"Win" end
    end
    for i=1,width*height do if cells[i]==0 then return true end end
    return true,"Draw"
end
return Rules
