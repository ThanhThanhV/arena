local ArenaCache = {}
ArenaCache.ArenaMaininfo = {}
ArenaCache.myRank = 0
ArenaCache.myScore = 0
ArenaCache.myPraise = 0
ArenaCache.box = 0
ArenaCache.ArenaRank = {}
ArenaCache.ArenaRankList = {}
ArenaCache.ArenaRankPraise = {}
ArenaCache.ArenaMainPraise = {} --
ArenaCache.ArenaLog = {}
ArenaCache.other = {}
ArenaCache.playerLastScore = 0
ArenaCache.starTime = 0
ArenaCache.praisednum = 0
ArenaCache.battlejump = 0
ArenaCache.isAtk = 0

function ArenaCache.initData(reader)
    ArenaCache.myRank = reader.rank
    ArenaCache.myScore = reader.score
    ArenaCache.myPraise = reader.bepraise
    ArenaCache.starTime = reader.start_time + g_init_zone_time
    ArenaCache.battlejump = reader.battlejump
    local star = ArenaCache.starTime + 2*24*60*60
    local gameover = ArenaCache.starTime + 7*24*60*60
    local time = ArenaHighCache.FormatUnixTime2Date(ArenaCache.starTime)
    local newHour = time.hour
    local newMin = time.minute
    local newSecond = time.second
    ArenaCache.starTime = ArenaCache.starTime - time.hour*3600-newMin*60-newSecond
    ArenaCache.praisednum = reader.praisednum
    ArenaCache.ArenaMaininfo = {}
    ArenaCache.ArenaMainPraise = {}
    
    ArenaCache.beattacked = ArenaCache.beattacked or reader.beattacked
    
    
    for i,v in ipairs(reader.praise) do
        table.insert( ArenaCache.ArenaMainPraise, v )
    end
    -- dump(ArenaCache.ArenaMainPraise)
    for i,v in ipairs(reader.rodeo) do
        local data = {}
        data.playerid = v.playerid
        data.name = v.name
        if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
            data.name = g_name_decode(v.name)
        end
        
        data.power = v.power
        data.title = v.title
        data.lv = v.lv
        data.headid = v.headid
        data.frameid = v.frameid
        data.modelid = v.modelid
        data.praise = v.praise
        data.isCanPraise = table.indexof( ArenaCache.ArenaMainPraise, i ) or 0

        table.insert( ArenaCache.ArenaMaininfo, data )
    end
    
    -- for i,v in ipairs(reader.lineup) do
		local data = {}
		data.index = reader.lineup.index
		data.lineuptype = reader.lineup.lineuptype
		data.formationid = reader.lineup.formationid
		data.weaponid = reader.lineup.weaponid
		data.heartenid = reader.lineup.heartenid
        data.relieferid = reader.lineup.relieferid
		data.heroid = {}
		for k,m in ipairs(reader.lineup.heroid) do
			table.insert(data.heroid,m)
		end
        data.cards = {}
        for k,m in ipairs(reader.lineup.cards) do
            table.insert(data.cards,m)
        end
        dump(data.headid)
        if not data.headid or not next(data.headid) then
            -- g_player.lineups[6][1] = g_player.lineups[1][1]
        else
            g_player.lineups[6][1] = data
        end
		
	-- end
end

function ArenaCache.upDateData(reader)
    for i,v in ipairs(reader.rodeo) do
        local data = {}
        data.playerid = v.playerid
        data.name = v.name
        if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
            data.name = g_name_decode(v.name)
        end
        data.power = v.power
        data.title = v.title
        data.lv = v.lv
        data.headid = v.headid
        data.frameid = v.frameid
        data.modelid = v.modelid
        data.praise = v.praise
        table.insert( ArenaCache.ArenaRank, data )
    end
end

function ArenaCache.initArenaRank(reader)
    ArenaCache.ArenaRank = {}
    for i,v in ipairs(reader.rodeo) do
        local data = {}
        data.playerid = v.playerid
        data.name = v.name
        if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
            data.name = g_name_decode(v.name)
        end
        data.power = v.power
        data.title = v.title
        data.lv = v.lv
        data.headid = v.headid
        data.frameid = v.frameid
        data.modelid = v.modelid
        data.praise = v.praise
        data.score = v.score
        table.insert( ArenaCache.ArenaRank, data )
    end
end

function ArenaCache.initArenaRankList(reader)
    ArenaCache.ArenaRankList = {}
    ArenaCache.ArenaRankPraise = {}
    for i,v in ipairs(reader.praise) do
        table.insert( ArenaCache.ArenaRankPraise, v )
    end
    for i,v in ipairs(reader.rodeo) do
        local data = {}
        data.playerid = v.playerid
        data.name = v.name
        if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
            data.name = g_name_decode(v.name)
        end
        data.power = v.power
        data.title = v.title
        data.lv = v.lv
        data.headid = v.headid
        data.frameid = v.frameid
        data.modelid = v.modelid    
        data.praise = v.praise
        data.rankid = i
        data.score = v.score
        data.isCanPraise = table.indexof( ArenaCache.ArenaRankPraise, i ) or 0
        table.insert( ArenaCache.ArenaRankList, data )
    end
end

function ArenaCache.initArenaLog(reader)
    ArenaCache.ArenaLog = {}
    for i,v in ipairs(reader.log) do
        local data = {}
        data.playerid = v.playerid
        data.rival_name = v.rival_name
        if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
            data.rival_name = g_name_decode(v.rival_name)
        end
        data.win = v.win
        data.off_score = v.off_score
        data.rival_lv = v.rival_lv
        data.rival_configid = v.rival_configid
        data.rival_headframe = v.rival_headframe
        data.create_time = v.create_time    
        data.battleid = v.battleid
        data.rival_id = v.rival_id
        data.challenger = v.challenger
        table.insert( ArenaCache.ArenaLog, data )
    end
end


function ArenaCache.onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_ARENA_INIT_RESP then
        if reader.returncode == 0 then
            
            ArenaCache.initData(reader)
        end
    elseif msgId == msg_pb.MSGID_ARENA_RANK_TARGET_RESP then   
        -- print("竞技场人") 
        -- printLog(reader)    
        if reader.returncode == 0 then
            ArenaCache.initArenaRank(reader)
        end
    elseif msgId == msg_pb.MSGID_ARENA_RANK_LIST_RESP then
        -- print("竞技场rank") 
        -- printLog(reader) 
        if reader.returncode == 0 then
            ArenaCache.initArenaRankList(reader)
        end  
    elseif msgId == msg_pb.MSGID_ARENA_RANK_CHALLENGE_RESP then
        if   reader.returncode == 0 then
            printLog(reader.curr_def_score)
            printLog(reader.old_def_score)
            printLog(reader.atk_score)
            
            ArenaCache.playerLastScore = ArenaCache.myScore
            ArenaCache.otherScore = reader.curr_def_score
            ArenaCache.otherOldScore = reader.old_def_score
            ArenaCache.myScore = reader.atk_score
            ArenaCache.myRank = reader.rank
            if reader.data.returncode == 1 then
                NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_RANK_TARGET_REQ)
            end
        end
    elseif msgId == msg_pb.MSGID_ARENA_RANK_LOG_RESP then
        if   reader.returncode == 0 then
            -- printLog(reader)
            ArenaCache.initArenaLog(reader)
        end   
    elseif msgId == msg_pb.MSGID_ARENA_RANK_BEATTACK_RESP then
        if reader.returncode == 0 then
            ArenaCache.myScore = reader.score
            ArenaCache.myRank = reader.rank
        end
        ArenaCache.isAtk = 1
        PushManager.push()
    end
end

--格斗场被挑战
function ArenaCache.reddotFightRecord(pushtype, reddotroots)
    if ArenaCache.isAtk == 1 or ArenaCache.beattacked == 1 then
        return true
    end
    local userstring =  GameUserDefault.getString(reddotroots)
    for i,v in ipairs(ArenaCache.ArenaLog) do
        if not v.challenger then
            if userstring == nil then
                return true
            else
                local strarr = string.split(userstring, '_')
                dump(strarr)
                if not strarr[3] then
                    return 
                end
                if tonumber(strarr[3]) < v.create_time then
                    return true
                end
            end
        end
    end
    

end

return ArenaCache