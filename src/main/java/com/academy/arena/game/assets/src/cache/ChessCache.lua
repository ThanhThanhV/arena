
local  ChessCache = {}

ChessCache.info = {}

ChessCache.play_count = 0
function ChessCache.initData(reader)
	ChessCache.info = {}
	ChessCache.play_count = reader.play_count
    ChessCache.buy_count           = reader.buy_count
        
    ChessCache.info.playerid            = reader.info.playerid 
    ChessCache.info.floor               = reader.info.floor         -- 层数
    ChessCache.info.block               = reader.info.block        -- 块数
    ChessCache.info.flag                = {}        -- 完成事件的 block 
    ChessCache.info.exclusive_count     = reader.info.exclusive_count         -- 能选择的专属次数
    ChessCache.info.exclusives          = {}  -- 专属信息
    ChessCache.info.challenge_count     =   reader.info.challenge_count
    for i,v in ipairs(reader.info.exclusives) do
    	local data = {}
    	data.id = v.id
    	data.configid = v.configid
    	data.heroid = v.heroid
    	data.level = v.level
    	data.grade = v.grade
    	table.insert(ChessCache.info.exclusives,data)
    end
    for i,v in ipairs(reader.info.flag) do
    	table.insert(ChessCache.info.flag,v)
    end
end    

function ChessCache.reddotcheck( ... )

    local week = tonumber(os.date("%w",g_server_time))
    if week == 0 then
        week = 7
    end
    local second = tonumber(os.date("%S",g_server_time))
    local hour = tonumber(os.date("%H",g_server_time))
    local minute = tonumber(os.date("%M",g_server_time))
    local s = second + hour*60*60 + minute*60 + (week-1)*24*60*60
    
    local openTime = g_tab("TAB_GlobleValue",10313,"Value")
    local closeTime = g_tab("TAB_GlobleValue",10314,"Value")
    local od = math.floor(openTime/100)
    local oh = openTime%100
    local osend = (od-1)*24*60*60 + oh *60*60
    local cd = math.floor(closeTime/100)
    local ch = closeTime%100
    local csend = (cd-1)*24*60*60 + ch *60*60
    if s>= osend and s<=csend then
    else
        return
    end
    if ChessCache.play_count >= 5 and g_player.lv >= g_tab("TAB_Adventure",7,"OpenLv")  then
        return true
    end

    if ChessCache.shopReddot() then
        return true
    end    
end

function ChessCache.onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_CHESSBOARD_INFO_RESP then
    	if reader.returncode == 0 then
			ChessCache.initData(reader)
    	end
    elseif msgId == msg_pb.MSGID_CHESSBOARD_MOVE_RESP then
    	if reader.returncode == 0 then
			ChessCache.info.block = reader.block
			-- if ChessCache.play_count == 0 then
			-- 	ChessCache.play_count = ChessCache.play_count - 1
			-- end
		end
	elseif msgId == msg_pb.MSGID_CHESSBOARD_OPEN_BOX_RESP then
		if reader.returncode == 0 then
			ChessCache.info.flag = {}
			for i,v in ipairs(reader.flag) do
				table.insert(ChessCache.info.flag,v)
			end
		end
    elseif msgId == msg_pb.MSGID_CHESSBOARD_ACTIVATE_RESP then
        if reader.returncode == 0 then
            local data = {}
            data.id = reader.exclusive.id
            data.configid = reader.exclusive.configid
            data.heroid = reader.exclusive.heroid
            data.level = reader.exclusive.level
            data.grade = reader.exclusive.grade
            table.insert(ChessCache.info.exclusives,data)
            NetWorkManager.sendMsg(msg_pb.MSGID_CHESSBOARD_INFO_REQ) -- 专属
        end
    elseif msgId == msg_pb.MSGID_CHESSBOARD_GOBACK_RESP then
        if reader.returncode == 0 then
            ChessCache.info.block = 1
            ChessCache.info.flag = {}
            ChessCache.info.challenge_count = ChessCache.info.challenge_count + 1
        end
    elseif msgId == msg_pb.MSGID_CHESSBOARD_CHALLENGE_RESP then
        if reader.returncode == 0 then
            if reader.data.returncode == 1 then
                table.insert(ChessCache.info.flag,17)
            end
        end
    elseif msgId == msg_pb.MSGID_CHESSBOARD_NEXT_FLOOR_RESP then
        if reader.returncode == 0 then
            ChessCache.info.floor = ChessCache.info.floor + 1
            ChessCache.info.block = 1
            ChessCache.info.flag = {}
            ChessCache.info.challenge_count = 0
        end
    elseif msgId == msg_pb.MSGID_CHESSBOARD_BUY_RESP then
        if reader.returncode == 0 then
            ChessCache.play_count = reader.play_count
            ChessCache.buy_count  = reader.buy_count
        end
    elseif msgId == msg_pb.MSGID_CHESSBOARD_WEEK_RESET_RESP then
        NetWorkManager.sendMsg(msg_pb.MSGID_CHESSBOARD_INFO_REQ) -- 专属
    elseif msgId == msg_pb.MSGID_CHESSBOARD_REFRESH_RESP then
        NetWorkManager.sendMsg(msg_pb.MSGID_CHESSBOARD_INFO_REQ) -- 专属

    end
end    

function ChessCache.shopReddot()
    -- 每周五上线红点
    local isShow = true
    local reddotalive = GameUserDefault.getString('UIChess'..'_'..'Button_shop'..''..'_'..g_player.id)  -- 每次上线，点进界面一次后消失
    -- local enters = reddotalive == '' or  g_player.entertimes == 1
    -- local week = os.date("%w",g_server_time)
    -- if  enters and tonumber(week) == 1  then
    --     return true
    -- end 
    local enters = reddotalive == ''  
    if not enters and g_checkOneDay then
        enters = g_checkOneDay(tonumber(string.split(reddotalive, '~')[3])) 
        if enters then
            return false
        end 
    end 
    local week = os.date("%w",g_server_time)
    if enters then
        isShow = true
    end
    if  tonumber(week) ~= 1  then
        isShow = false
    end

    return isShow
end

return ChessCache