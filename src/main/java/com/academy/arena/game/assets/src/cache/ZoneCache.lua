local ZoneCache = {}

ZoneCache.ZoneMaininfo = {}

ZoneCache.myLogData = {}
ZoneCache.otherLogData = {}
ZoneCache.runkData = {}
ZoneCache.ZoneMainPraise = {}
ZoneCache.ZoneRankPraise = {}
ZoneCache.ZoneRankList = {}
ZoneCache.myRank = 0
ZoneCache.lastRank = 0
ZoneCache.ZoneChallengePlayer = {}
ZoneCache.isAtk = 0
ZoneCache.count = 0
ZoneCache.buyCount = 0
ZoneCache.zoneLook = {}
function ZoneCache.initMainData(reader)
    ZoneCache.myRank = reader.rank
    ZoneCache.count = reader.count
    ZoneCache.buyCount = reader.buycount
    ZoneCache.actorid = reader.actorid
    ZoneCache.ZoneMainPraise = {}
    ZoneCache.ZoneMaininfo = {}
    ZoneCache.beattacked = ZoneCache.beattacked or reader.beattacked
    for i,v in ipairs(reader.praise) do
        table.insert( ZoneCache.ZoneMainPraise, v )
    end
    for i,v in ipairs(reader.actor) do
        local data = {}
        data.playerid = v.playerid
        data.name = v.name
        if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
            data.name = g_name_decode(v.name)
        end 
        data.factionid = v.factionid
        data.factionname = v.factionname
        data.lv = v.lv
        data.headid = v.headid
        data.frameid = v.frameid
        data.modelid = v.modelid
        data.praise = v.praise
        data.servernick = v.servernick
        data.title = v.title
        data.power = v.power
        data.rank = v.rank
        data.serberid = v.serverid
        data.isCanPraise = table.indexof( ZoneCache.ZoneMainPraise, i ) or 0

        table.insert( ZoneCache.ZoneMaininfo, data )
    end
end

function ZoneCache.initMyLog(reader)
    ZoneCache.myLogData = {}
    for i,v in ipairs(reader.log) do
        local data = {}
    --     optional uint32		atk_id			= 1; //对手ID
	-- optional string		atk_name		= 2; //对手名字
	-- optional uint32		atk_lv			= 3; //对手等级
	-- optional uint32		atk_configid	= 4; //对手配置ID
	-- optional uint32		atk_headframe	= 5; //对手头像ID
	-- optional uint64		battleid		= 6; //战斗id
	-- optional uint32		def_id			= 7; //对手ID
	-- optional string		def_name		= 8; //对手名字
	-- optional uint32		def_lv			= 9; //对手等级
	-- optional uint32		def_configid	= 10; //对手配置ID
	-- optional uint32		def_headframe	= 11; //对手头像ID
	-- optional bool		atkwin			= 12;
	-- optional int32		off_rank		= 13; //排名变化
	-- optional uint32		create_time		= 14;
        data.atk_id = v.atk_id
        data.atk_rank = v.atk_rank
        data.atk_name = v.atk_name
        if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
            data.atk_name = g_name_decode(v.atk_name)
        end 
        data.atk_lv = v.atk_lv
        data.atk_configid = v.atk_configid
        data.atk_headframe = v.atk_headframe
        data.atk_power = v.atk_power
        data.atk_serverid = v.atk_serverid
        data.battleid = v.battleid
        data.def_id = v.def_id
        data.def_rank = v.def_rank
        data.def_name = v.def_name
        if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
            data.def_name = g_name_decode(v.def_name)
        end 
        data.def_power = v.def_power
        data.def_lv = v.def_lv
        data.def_serverid = v.def_serverid
        data.def_configid = v.def_configid
        data.def_headframe = v.def_headframe
        data.atkwin = v.atkwin
        data.off_rank = v.off_rank
        data.create_time = v.create_time
        data.instance = v.instance
        printLog(v.instance)
        table.insert( ZoneCache.myLogData, data )
    end
end

function ZoneCache.initOtherLog(reader)
    ZoneCache.otherLogData = {}
    for i,v in ipairs(reader.log) do
        local data = {}
        data.atk_id = v.atk_id
        data.atk_name = v.atk_name
        if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
            data.atk_name = g_name_decode(v.atk_name)
        end 
        data.atk_lv = v.atk_lv
        data.atk_configid = v.atk_configid
        data.atk_headframe = v.atk_headframe
        data.atk_power = v.atk_power
        data.atk_rank = v.atk_rank
        data.atk_serverid = v.atk_serverid
        data.battleid = v.battleid
        data.def_id = v.def_id
        data.def_name = v.def_name
        if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
            data.def_name = g_name_decode(v.def_name)
        end 
        data.def_lv = v.def_lv
        data.def_configid = v.def_configid
        data.def_rank = v.def_rank
        data.def_headframe = v.def_headframe
        data.def_serverid = v.def_serverid
        data.atkwin = v.atkwin
        data.off_rank = v.off_rank
        data.create_time = v.create_time
        data.atk_power = v.atk_power
        data.def_power = v.def_power
        data.instance = v.instance
        table.insert( ZoneCache.otherLogData, data )
    end
end

function ZoneCache.initRank(reader)
    ZoneCache.ZoneRankList = {}
    ZoneCache.ZoneRankPraise = {}
    for i,v in ipairs(reader.praise) do
        table.insert( ZoneCache.ZoneRankPraise, v )
    end
    for i,v in ipairs(reader.actor) do
        local data = {}
        data.playerid = v.playerid
        data.actorid = v.actorid
        data.name = v.name
        if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
            data.name = g_name_decode(v.name)
        end 
        data.factionid = v.factionid
        data.factionname = v.factionname
        data.lv = v.lv
        data.headid = v.headid
        data.frameid = v.frameid
        data.modelid = v.modelid
        data.praise = v.praise
        data.title = v.title
        data.power = v.power
        data.rank = v.rank
        data.gender = v.gender
        data.serverid = v.serverid
        data.servernick = v.servernick
        data.instance = v.instance
        data.isCanPraise = table.indexof( ZoneCache.ZoneRankPraise, i ) or 0
        table.insert( ZoneCache.ZoneRankList, data )
    end
end

function ZoneCache.initChallengePlayer(reader)
    ZoneCache.ZoneChallengePlayer = {}
    for i,v in ipairs(reader.actor) do
        local data = {}
        data.actorid = v.actorid
        data.playerid = v.playerid
        data.name = v.name
        if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
            data.name = g_name_decode(v.name)
        end 
        data.factionid = v.factionid
        data.factionname = v.factionname
        data.lv = v.lv
        data.headid = v.headid
        data.frameid = v.frameid
        data.modelid = v.modelid
        data.praise = v.praise
        data.title = v.title
        data.power = v.power
        data.rank = v.rank
        data.gender = v.gender
        data.serverid = v.serverid
        data.servernick = v.servernick
        table.insert( ZoneCache.ZoneChallengePlayer, data )
    end
end

function ZoneCache.praiseRot()
    for i,v in ipairs(ZoneCache.ZoneMaininfo) do
        if v.isCanPraise ~= 0  then
            return true
        end
        -- if v.isCanPraise ~= 0 and v.playerid ~= ZoneCache.actorid then
        --     return true
        -- end
    end
end

function ZoneCache.violentRot()
    if ZoneCache.ZoneRot() then
        return true
    end

    if TeamCache.allPush() then
        return true
    end

    if ContestCache.allPush() then
        return true
    end
    if TopCompetitionCache.redPoint() then
        return true
    end
    -- if DuelkingCache.reddotFirstClick() then
    --     return true
    -- end
    if ActivityCache.reddotSupremeFightFund() then
        return true
    end
end

function ZoneCache.ZoneRot()
    if g_player.lv < g_tab("TAB_OpenShow",19,"u_OpenParms")[1] then
        return false
    end
    if ZoneCache.isAtk == 1 or ZoneCache.beattacked == 1 then
        return true
    end
    if ZoneCache.praiseRot() then
        return true
    end

    local week = os.date("%w",g_server_time)
    if (week == 6 or week == 0) and  ZoneCache.count ~= 0 and ArenaCache.myRank <= 100 then
        return true
    end

    if ZoneCache.shopReddot() then
        return true
    end    
end

function ZoneCache.reddotFightRecord( ... )
    if ZoneCache.isAtk == 1 or ZoneCache.beattacked == 1 then
        return true
    end
end

function ZoneCache.onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_ZONE_ARENA_INIT_RESP then
        printLog(reader)
        if reader.returncode == 0 then
            ZoneCache.initMainData(reader)
            -- NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_ARENA_TARGET_REQ)
        end
    elseif msgId == msg_pb.MSGID_ZONE_ARENA_LOG_RESP then
        -- printLog(reader)
        if  reader.returncode == 0 then
            ZoneCache.initMyLog(reader)
        end 
    elseif msgId == msg_pb.MSGID_ZONE_ARENA_STRONG_LOG_RESP then
        -- printLog(reader)
        if  reader.returncode == 0 then
            ZoneCache.initOtherLog(reader)
        end 
    elseif msgId == msg_pb.MSGID_ZONE_ARENA_RANK_RESP then
        -- printLog(reader)
        if  reader.returncode == 0 then
            ZoneCache.initRank(reader)
        end  
    elseif msgId == msg_pb.MSGID_ZONE_ARENA_TARGET_RESP then
        if  reader.returncode == 0 then
            ZoneCache.initChallengePlayer(reader)
        end   
    elseif msgId == msg_pb.MSGID_ZONE_ARENA_BUY_RESP then
        if  reader.returncode == 0 then
            printLog(reader)
                ZoneCache.count = reader.count
                ZoneCache.buyCount = reader.buycount
        end   
    elseif msgId == msg_pb.MSGID_ZONE_ACTOR_BEATTACKED_RESP then
        if  reader.returncode == 0 then
            ZoneCache.isAtk = 1
            PushManager.push()
        end               
    elseif msgId == msg_pb.MSGID_ZONE_ARENA_LOOK_RESP and reader.returncode == 0 then
        ZoneCache.zoneLook.hero = {}
        for i,v in ipairs(reader.hero) do
            table.insert(ZoneCache.zoneLook.hero, HeroCache.copyReaderData(v))
        end
        local artifact = {}
        artifact.configid = reader.artifact.configid
        dump(reader.artifact.configid)
        artifact.skinid = reader.artifact.skinid
        ZoneCache.zoneLook.artifact = artifact
        local hearten = {}
        hearten.configid = reader.hearten.configid
        ZoneCache.zoneLook.hearten = hearten
        local lineup = {}
        lineup.formationid = reader.lineup.formationid
        lineup.weaponid = reader.lineup.weaponid
        dump(reader.lineup.weaponid)
        lineup.heartenid = reader.lineup.heartenid
        lineup.relieferid = reader.lineup.relieferid
        lineup.heroid = {}
        for i,v in ipairs(reader.lineup.heroid) do
            table.insert(lineup.heroid, v)
        end
        if reader.totem then
            ZoneCache.zoneLook.totem = {}
            for i,v in ipairs(reader.totem) do
                local data = {}
                data.configid = v.configid
                data.lv = v.lv
                data.grade = v.grade
                data.heroid = v.heroid
                dump(data)
                table.insert( ZoneCache.zoneLook.totem, data )
            end
        end
        ZoneCache.zoneLook.lineup = lineup
    end
end

function ZoneCache.shopReddot()
    -- 每周五上线红点
    local isShow = true
    local reddotalive = GameUserDefault.getString('UIMartialArts'..'_'..'Button_shop'..''..'_'..g_player.id)  -- 每次上线，点进界面一次后消失
    -- local enters = reddotalive == '' or tonumber(string.split(reddotalive, '~')[2]) ~= g_player.entertimes
    -- local week = os.date("%w",g_server_time)
    -- local enters = reddotalive == '' or  g_player.entertimes == 1
    -- local week = os.date("%w",g_server_time)
    -- if  enters and tonumber(week) == 6  then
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

return ZoneCache