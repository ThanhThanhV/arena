local ArenaHighCache = {}

ArenaHighCache.mainData = {}
ArenaHighCache.myRank = 0
ArenaHighCache.myScore = 0
ArenaHighCache.myPraise = 0
ArenaHighCache.myMaxRank = 0
ArenaHighCache.ArenaMainPraise = {}
ArenaHighCache.starTime = 0
ArenaHighCache.ArenaMaininfo = {}
ArenaHighCache.matchLog = {}
ArenaHighCache.matchRank = {}
ArenaHighCache.ArenaRankPraise = {}
ArenaHighCache.ArenaRankList = {}

ArenaHighCache.bili = {}
ArenaHighCache.matchStateData = {}
ArenaHighCache.matchStateData32 = {}
ArenaHighCache.matchStateData4 = {}
ArenaHighCache.guessListData = {}

ArenaHighCache.guessed = {} -- 当前竞猜

ArenaHighCache.section_time = 0
ArenaHighCache.stage = 0
ArenaHighCache.round = 0
ArenaHighCache.section = 0
ArenaHighCache.fight_count = 0
ArenaHighCache.win_count = 0
ArenaHighCache.myMatch = {}
ArenaHighCache.times1 = 0
ArenaHighCache.times3 = 0
ArenaHighCache.times2 = 0
ArenaHighCache.matchState = 0  
ArenaHighCache.guessLeftOrRight = 0
ArenaHighCache.currMatch = {}
function ArenaHighCache.inintMainData(reader)
    ArenaHighCache.myRank = reader.rank
    ArenaHighCache.myScore = reader.score
    ArenaHighCache.myPraise = reader.bepraise
    ArenaHighCache.myMaxRank = reader.max_rank
    ArenaHighCache.starTime = reader.start_time + g_init_zone_time
    ArenaHighCache.stage = reader.stage
    ArenaHighCache.round = reader.round
    ArenaHighCache.section = reader.section
    ArenaHighCache.fight_count = reader.fight_count
    ArenaHighCache.win_count = reader.win_count
    ArenaHighCache.praisednum = reader.praisednum
    -- printLog(reader)
    ArenaHighCache.section_time = reader.section_time

    ArenaHighCache.ArenaMainPraise = {}
    for i,v in ipairs(reader.praise) do
        table.insert( ArenaHighCache.ArenaMainPraise, v )
    end
    ArenaHighCache.ArenaMaininfo = {}
    for i,v in ipairs(reader.rodeo) do
        local data = {}
        data.playerid = v.playerid
        data.name = v.name

        if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
            data.name = g_name_decode(v.name)
        else
            data.name = v.name
        end

        data.power = v.power
        data.title = v.title
        data.lv = v.lv
        data.headid = v.headid
        data.frameid = v.frameid
        data.modelid = v.modelid
        data.praise = v.praise
        data.isCanPraise = table.indexof( ArenaHighCache.ArenaMainPraise, i ) or 0

        table.insert( ArenaHighCache.ArenaMaininfo, data )
    end
    print('三强')
    dump(ArenaHighCache.ArenaMaininfo)
    
    
    local star = ArenaCache.starTime + 2*24*60*60
    local gameover = ArenaCache.starTime + 7*24*60*60
    local time = ArenaHighCache.FormatUnixTime2Date(ArenaCache.starTime)
    local newHour = time.hour
    local newMin = time.minute
    local newSecond = time.second
    ArenaCache.starTime = ArenaCache.starTime - time.hour*3600-newMin*60-newSecond
    if ArenaHighCache.starTime == 0  or ArenaHighCache.stage == 0 then
        local time = g_tab("TAB_GlobleValue",10050,"Value")
        local hour = tonumber(string.sub( tostring(time), 1,2 ))
        local min = tonumber(string.sub( tostring(time), 3,4 ))
        local longTime = g_tab("TAB_GlobleValue",10051,"Value")
        local endTime = hour*3600+min*60 + longTime
        if g_server_time -ArenaCache.starTime <24*3600*2+ hour*3600+min*60  then
            ArenaHighCache.matchState = 1 --第一轮未开始
        elseif  g_server_time -ArenaCache.starTime >24*3600*2+ hour*3600+min*60 and g_server_time -ArenaCache.starTime <24*3600*2 + endTime  then  
            ArenaHighCache.matchState = 3 --第一轮开始
        elseif  g_server_time -ArenaCache.starTime >24*3600*5 + hour*3600+min*60 and g_server_time -ArenaCache.starTime <24*3600*5 + endTime  then
            ArenaHighCache.matchState = 4 --第二轮开始
        elseif  g_server_time -ArenaCache.starTime >24*3600*3  and g_server_time - ArenaCache.starTime <24*3600*5 + endTime  then
            ArenaHighCache.matchState = 5 --第一轮结束  第二轮未开始
        elseif  g_server_time -ArenaCache.starTime >24*3600*2 + endTime and g_server_time - ArenaCache.starTime <24*3600*3   then
            ArenaHighCache.matchState = 6 --第一轮结束后的两小时
        elseif  g_server_time -ArenaCache.starTime >24*3600*5 + endTime and g_server_time - ArenaCache.starTime <24*3600*6   then
            ArenaHighCache.matchState = 7 --第二轮结束后的两小时     
        elseif g_server_time -ArenaCache.starTime >24*3600* 6 then
            ArenaHighCache.matchState = 0 --结束
        end
        if ArenaHighCache.matchState == 6 or ArenaHighCache.matchState == 7 or ArenaHighCache.matchState == 5 then
            if next(ArenaHighCache.matchStateData4) then
                return 
            end
            for i=1,3 do
                local reader2 = arena_pb.MSG_ARENA_CHAMP_STAGE_REQ()
                reader2.stage = i
                NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_CHAMP_STAGE_REQ,reader2)
            end

            NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_CHAMP_GUESS_INFO_REQ)
        end
    else
        ArenaHighCache.matchState = 2  --冠军赛中
        if next(ArenaHighCache.matchStateData4) then
            return 
        end
        for i=1,3 do
            if i<= reader.stage then
                local reader2 = arena_pb.MSG_ARENA_CHAMP_STAGE_REQ()
                reader2.stage = i
                NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_CHAMP_STAGE_REQ,reader2)
            end
            
        end
    end
    -- if reader.stage > 0 or ArenaHighCache.matchState == 5 then
    --     for i=1,3 do
    --         if i<= reader.stage then
    --             local reader2 = arena_pb.MSG_ARENA_CHAMP_STAGE_REQ()
    --             reader2.stage = i
    --             NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_CHAMP_STAGE_REQ,reader2)
    --         end
            
    --     end

    --     if ArenaHighCache.matchState == 5 then
            
    --     end
    -- end
    
end

function ArenaHighCache.FormatUnixTime2Date(unixTime)
    if unixTime and unixTime >= 0 then
        local tb = {}
        tb.year = tonumber(os.date("%Y",unixTime))
        tb.month =tonumber(os.date("%m",unixTime))
        tb.day = tonumber(os.date("%d",unixTime))
        tb.hour = tonumber(os.date("%H",unixTime))
        tb.minute = tonumber(os.date("%M",unixTime))
        tb.second = tonumber(os.date("%S",unixTime))
        return tb
    end
end

function ArenaHighCache.initMatchLog(reader)
    -- if not reader.ChampionLog then
    --     return 
    -- end
    ArenaHighCache.matchLog = {}
    for i,v in ipairs(reader.log) do
        local data = {}
        data.atk_id = v.atk_id
        data.atk_name = v.atk_name
        if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" then
            data.atk_name = g_name_decode(v.atk_name)
        else
            data.atk_name = v.atk_name
        end
        data.atk_lv = v.atk_lv
        data.atk_configid = v.atk_configid
        data.atk_headframe = v.atk_headframe
        data.def_id = v.def_id
        data.def_name = v.def_name
        data.def_lv = v.def_lv
        data.def_configid = v.def_configid
        data.def_headframe = v.def_headframe
        data.battleid = v.battleid
        data.atkwin = v.atkwin
        data.off_score = v.off_score
        data.stage = v.stage
        data.round = v.round



        table.insert( ArenaHighCache.matchLog , data )
    end
end

function ArenaHighCache.getMyMatch()
    -- if #ArenaHighCache.matchStateData == 0 then
    --     return nil
    -- end
    -- local p = {}
    table.sort( ArenaHighCache.matchStateData4,function(a,b)
        return g_sort_table_min(a,b,{"stage","round"})
    end )
    table.sort( ArenaHighCache.matchStateData32,function(a,b)
        return g_sort_table_min(a,b,{"stage","round"})
    end )
    table.sort( ArenaHighCache.matchStateData,function(a,b)
        return g_sort_table_min(a,b,{"stage","round"})
    end )
   
    for i,v in ipairs(ArenaHighCache.matchStateData) do
        for k,p in ipairs(v) do
            if p.def_id == g_player.id or p.atk_id == g_player.id then
                ArenaHighCache.myMatch = p
            end
        end
        
    end
    for i,v in ipairs(ArenaHighCache.matchStateData32) do
        for k,p in ipairs(v) do
            if p.def_id == g_player.id or p.atk_id == g_player.id then
                ArenaHighCache.myMatch = p
                -- return p
            end
        end
        
    end
    for i,v in ipairs(ArenaHighCache.matchStateData4) do
        for k,p in ipairs(v) do
            if p.def_id == g_player.id or p.atk_id == g_player.id then
                ArenaHighCache.myMatch = p
                 
            end
        end
        
    end
 
    if #ArenaHighCache.myMatch == 0 then
    else
        return  ArenaHighCache.myMatch
    end

    return nil
end

function ArenaHighCache.initMatchRank(reader)
    ArenaHighCache.ArenaRankList = {}
    ArenaHighCache.ArenaRankPraise = {}
    for i,v in ipairs(reader.praise) do
        table.insert( ArenaHighCache.ArenaRankPraise, v )
    end
    for i,v in ipairs(reader.rodeo) do
        local data = {}
        data.playerid = v.playerid
        data.name = v.name
        if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" then
            data.name = g_name_decode(v.name)
        else
            data.name = v.name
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
        data.isCanPraise = table.indexof( ArenaHighCache.ArenaRankPraise, i ) or 0
        table.insert( ArenaHighCache.ArenaRankList, data )
    end
end    

function ArenaHighCache.initBiliData(reader)
    for i,v in ipairs(reader.bullet) do
        local data = {}
        data.playerid = v.playerid
        data.context = v.context
        table.insert( ArenaHighCache.bili  ,data )
    end
end

function ArenaHighCache.updateBiliData(reader)
    for i,v in ipairs(reader.bullet) do
        local data = {}
        data.playerid = v.playerid
        data.context = v.context
        table.insert( ArenaHighCache.bili ,data )
    end
end
function ArenaHighCache.initMatchStateData(reader)
    ArenaHighCache.matchStateData = {}

    for i,v in ipairs(reader.round) do
        for k,p in ipairs(v.versus) do
            ArenaHighCache.initVersus(p,ArenaHighCache.matchStateData,i,reader.curr_stage,reader.curr_round,reader.curr_section)
        end
    end
end    
function ArenaHighCache.initMatchStateData32(reader)
    ArenaHighCache.matchStateData32 = {}

    for i,v in ipairs(reader.round) do
        for k,p in ipairs(v.versus) do
            ArenaHighCache.initVersus(p,ArenaHighCache.matchStateData32,i,reader.curr_stage,reader.curr_round,reader.curr_section)
        end
    end
end   
function ArenaHighCache.initMatchStateData4(reader)
    ArenaHighCache.matchStateData4 = {}

    for i,v in ipairs(reader.round) do
        for k,p in ipairs(v.versus) do
            ArenaHighCache.initVersus(p,ArenaHighCache.matchStateData4,i,reader.curr_stage,reader.curr_round,reader.curr_section)
        end
    end
     

    -- for i,v in ipairs(reader.round) do
    --     for k,p in ipairs(v.versus) do
    --         -- for i=1,3 do
    --             if i <= ArenaHighCache.stage then
    --                 if i == 1 then
    --                     ArenaHighCache.initVersus(p,ArenaHighCache.matchStateData,i)
    --                 elseif i == 2 then
    --                     ArenaHighCache.initVersus(p,ArenaHighCache.matchStateData32,i) 
    --                 elseif i == 3 then
    --                     ArenaHighCache.initVersus(p,ArenaHighCache.matchStateData4,i)           
    --                 end
    --             end
                
    --         -- end
           
    --     end
    -- end
    
end

-- function ArenaHighCache.updateMyMatch(reader)
--     ArenaHighCache.currMatch.def = {}
--     ArenaHighCache.currMatch.atk = {}
--     local func = function(rodeo,datas)
--         -- local data = {}
--         datas.playerid = rodeo.playerid
--         datas.name = rodeo.name
--         datas.lv = rodeo.lv
--         datas.headid = rodeo.headid
--         datas.frameid = rodeo.frameid
--         datas.modelid = rodeo.modelid
--         datas.title = rodeo.title
--         datas.power = 0
--         datas.hero = {}
--         for i,v in ipairs(rodeo.hero) do
--             local data = {}
            
--             data.id 			= v.id 			
--             data.configid 		= v.configid 		
--             data.lv 			= v.lv 			
--             data.fight 			= v.fight 	
--             datas.power = datas.power + v.fight		
--             data.star 			= v.star 			
--             data.breaklv		= v.breaklv		
--             data.rune_hole		= {}
--             data.equip_hole		= {}
--             data.fixed_skill	= {}
--             data.learn_skill	= {}
--             data.attribute      = {}
--             data.lock			= v.lock	
    
--             for k,m in ipairs(v.rune_hole) do
--                 table.insert(data.rune_hole,m)
--             end
--             for k,m in ipairs(v.equip_hole) do
--                 table.insert(data.equip_hole,m)
--             end
--             for k,m in ipairs(v.fixed_skill) do
--                 local tempData = {}
--                 tempData.unlock = m.unlock
--                 tempData.lv = m.lv
--                 table.insert(data.fixed_skill,tempData)
--             end
--             for k,m in ipairs(v.learn_skill) do
--                 table.insert(data.learn_skill,m)
--             end
--             for k,m in ipairs(v.attribute) do
--                 local tempData = {}
--                 tempData.id    = m.id
--                 tempData.value = m.value
--                 table.insert(data.attribute,tempData)
--             end
    
--             table.insert( datas.hero, data )
--         end
        
--         datas.item = {}
--         for i,v in ipairs(rodeo.item) do
--             local data = {}
--             local data = {}
--             data.id				= v.id			
--             data.configid		= v.configid	
--             data.count			= v.count		
--             data.heroid			= v.heroid		
--             data.prop			= {}
--             if v.score then
--                 data.score = v.score
--             end
--             for k,m in ipairs(v.prop) do
--                 local tempData = {}
--                 tempData.id = m.id
--                 tempData.value = m.value
--                 table.insert(data.prop,tempData)
--             end
--             data.skill			= {}
--             for k,m in ipairs(v.skill) do
--                 table.insert(data.skill,m)
--             end
--             data.ready_prop		= {}
--             for k,m in ipairs(v.ready_prop) do
--                 local tempData = {}
--                 tempData.id = m.id
--                 tempData.value = m.value
--                 table.insert(data.ready_prop,tempData)
--             end
--             data.ready_skill	= {}
--             for k,m in ipairs(v.ready_skill) do
--                 table.insert(data.ready_skill,m)
--             end
--             table.insert( datas.item, data )
--         end
--         datas.line = {}
--         datas.line.index = rodeo.lineup.index
--         datas.line.lineuptype = rodeo.lineup.lineuptype
--         datas.line.formationid = rodeo.lineup.formationid
--         datas.line.weaponid = rodeo.lineup.weaponid
--         datas.line.heartenid = rodeo.lineup.heartenid
--         datas.line.heroid = {}
--         for k,m in ipairs(rodeo.lineup.heroid) do
--             table.insert(datas.line.heroid,m)
--         end
--         datas.artifact = {}
--         for i,v in ipairs(rodeo.artifact) do
--             local data = {}
--             data.configid  = v.configid --配置id
--             data.exp       = v.exp      --经验
--             data.lv        = v.lv 		--等级
--             data.skilllv   = v.skilllv 	--技能等级
--             data.refinelv  = v.refinelv --静炼等级
--             data.sealcount = v.sealcount --封印数量

--             table.insert(data.artifact, data)
            
--         end
--         table.insert(datas, data )
--     end
--     func(reader.versus.def,ArenaHighCache.myMatch.def)
--     func(reader.versus.atk,ArenaHighCache.myMatch.atk)

--     -- if g_manager:find("UIArenaHigh") then
        
--     -- end
-- end

function ArenaHighCache.setAtkAndDef(reader)
    -- printLog(reader)
    local data = {}
    data.battleid = reader.versus.battleid
    data.groupid = reader.versus.groupid
    data.atkwin = reader.versus.atkwin
    data.versusid = reader.versus.versusid
    data.curr_round = ArenaHighCache.round
    data.stage = ArenaHighCache.stage
    data.atk = {}
    data.def = {}
    function setplayer(value,datas)
        datas.playerid = value.playerid
        datas.name = value.name
        if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" then
            datas.name = g_name_decode(value.name)
        else
            datas.name = value.name
        end
        datas.lv = value.lv
        datas.headid = value.headid
        datas.frameid = value.frameid
        datas.modelid = value.modelid
        datas.title = value.title
        datas.power = 0
        datas.hero = {}

        for i,v in ipairs(value.hero) do
            datas.power = datas.power + v.fight			
            table.insert( datas.hero, HeroCache.copyReaderData(v))
        end
        if value.reliefer and value.reliefer.configid > 0 then
            datas.reliefer = HeroCache.copyReaderData(value.reliefer)
        end
        datas.item = {}
        for i,v in ipairs(value.item) do
            local data = {}
            local data = {}
            data.id				= v.id			
            data.configid		= v.configid	
            data.count			= v.count		
            data.heroid			= v.heroid		
            data.prop			= {}
            if v.score then
                data.score = v.score
            end
            for k,m in ipairs(v.prop) do
                local tempData = {}
                tempData.id = m.id
                tempData.value = m.value
                table.insert(data.prop,tempData)
            end
            data.skill			= {}
            for k,m in ipairs(v.skill) do
                table.insert(data.skill,m)
            end
            data.ready_prop		= {}
            for k,m in ipairs(v.ready_prop) do
                local tempData = {}
                tempData.id = m.id
                tempData.value = m.value
                table.insert(data.ready_prop,tempData)
            end
            data.ready_skill	= {}
            for k,m in ipairs(v.ready_skill) do
                table.insert(data.ready_skill,m)
            end
            table.insert( datas.item, data )
        end
        datas.line = {}
        
        datas.line.index = value.lineup.index
        datas.line.lineuptype = value.lineup.lineuptype
        datas.line.formationid = value.lineup.formationid
        datas.line.weaponid = value.lineup.weaponid
        datas.line.heartenid = value.lineup.heartenid
        datas.line.relieferid = value.lineup.relieferid
        datas.line.heroid = {}
        for k,m in ipairs(value.lineup.heroid) do
            table.insert(datas.line.heroid,m)
        end
        datas.artifact = {}
        
        datas.artifact.configid  = value.artifact.configid --配置id
        datas.artifact.exp       = value.artifact.exp      --经验
        datas.artifact.lv        = value.artifact.lv 		--等级
        datas.artifact.skilllv   = value.artifact.skilllv 	--技能等级
        datas.artifact.refinelv  = value.artifact.refinelv --静炼等级
        datas.artifact.sealcount = value.artifact.sealcount --封印数量
        datas.artifact.skinId    = value.artifact.skinid
        datas.totem = {}
        if value.totem then
            for i,v in ipairs(value.totem) do
                local data = {}
                data.configid = v.configid
                data.lv = v.lv
                data.grade = v.grade
                data.heroid = v.heroid
                table.insert( datas.totem, data )
            end
        end
        datas.exclusives = {}
        if value.exclusives then
            for i,v in ipairs(value.exclusives) do
                local trick = {}
                trick.id = v.id
                trick.configid = v.configid
                trick.heroid = v.heroid
                trick.level = v.level
                trick.grade = v.grade
                table.insert(datas.exclusives, trick)
            end
        end
    end
    
    setplayer(reader.versus.atk,data.atk)
    setplayer(reader.versus.def,data.def)
    ArenaHighCache.currMatch = data
end

function ArenaHighCache.initVersus(reader,datas,round,curr_stage,curr_round,curr_section)
    local data = {}
    -- data.battleid = reader.battleid
    -- data.atkwin = reader.atkwin
    data.groupid = reader.groupid
    data.curr_round = curr_round
    data.round = round
    data.stage = curr_stage
    data.section = curr_section
    data.atk_name = reader.atk.name
    data.def_name = reader.def.name
    if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" then
        data.atk_name = g_name_decode(reader.atk.name)
        data.def_name = g_name_decode(reader.def.name)
    end

    data.atk_id = reader.atk.playerid
    data.def_id = reader.def.playerid
    data.versusid = reader.versusid
    data.atkwin = reader.atkwin
    datas[reader.groupid] = datas[reader.groupid] or {}
    table.insert( datas[reader.groupid], data )
end

function ArenaHighCache.matchAtkAndDef( ... )
    -- body
end

function ArenaHighCache.initChampRodeo(rodeo,datas)
    for i,v in ipairs(rodeo) do
        local data = {}
        data.playerid = v.playerid
        data.name = v.name
        if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" then
            data.name = g_name_decode(v.name)
        end
        data.lv = v.lv
        data.headid = v.headid
        data.frameid = v.frameid
        data.modelid = v.modelid
        data.title = v.title
        data.hero = {}
        for i,v in ipairs(rodeo.hero) do
            table.insert( data.hero, HeroCache.copyReaderData(v) )
        end
        if rodeo.reliefer and rodeo.reliefer.configid > 0 then
            data.reliefer = HeroCache.copyReaderData(rodeo.reliefer)
        end
        
        data.item = {}
        for i,v in ipairs(rodeo.item) do
            local data = {}
            local data = {}
            data.id				= v.id			
            data.configid		= v.configid	
            data.count			= v.count		
            data.heroid			= v.heroid		
            data.prop			= {}
            if v.score then
                data.score = v.score
            end
            for k,m in ipairs(v.prop) do
                local tempData = {}
                tempData.id = m.id
                tempData.value = m.value
                table.insert(data.prop,tempData)
            end
            data.skill			= {}
            for k,m in ipairs(v.skill) do
                table.insert(data.skill,m)
            end
            data.ready_prop		= {}
            for k,m in ipairs(v.ready_prop) do
                local tempData = {}
                tempData.id = m.id
                tempData.value = m.value
                table.insert(data.ready_prop,tempData)
            end
            data.ready_skill	= {}
            for k,m in ipairs(v.ready_skill) do
                table.insert(data.ready_skill,m)
            end
            table.insert( data.item, data )
        end
        data.line = {}
        for i=1,20 do
            data.line[i] = {
                {
                    lineuptype	= i,
                    index		= 0,
                    formationid	= 1,
                    weaponid	= 0,
                    heartenid    = 0,
                    relieferid    = 0,
                    heroid		= {
                        0,0,0,0,0,0,0,0,0
                    }
                }
            }
        end
        for i,v in ipairs(rodeo.lineups) do
            local data = {}
            data.index = v.index
            data.lineuptype = v.lineuptype
            data.formationid = v.formationid
            data.heartenid = v.heartenid
            data.weaponid = v.weaponid
            data.relieferid = v.relieferid
            data.heroid = {}
            for k,m in ipairs(v.heroid) do
                table.insert(data.heroid,m)
            end
            data.line[v.lineuptype][1] = data
        end
        data.artifact = {}
        for i,v in ipairs(rodeo.artifact) do
            local data = {}
            data.configid  = v.configid --配置id
            data.exp       = v.exp      --经验
            data.lv        = v.lv 		--等级
            data.skilllv   = v.skilllv 	--技能等级
            data.refinelv  = v.refinelv --静炼等级
            data.sealcount = v.sealcount --封印数量
            data.skinId    = v.skinid
            table.insert(data.artifact, data)
            
        end
        data.totem = {}
        if rodeo.totem then
            for i,v in ipairs(rodeo.totem) do
                local data = {}
                data.configid = v.configid
                data.lv = v.lv
                data.grade = v.grade
                data.heroid = v.heroid
                table.insert( data.totem, data )
            end
        end
        table.insert(datas, data )
    end
end

function ArenaHighCache.initGuessList(reader)
    printLog(reader)
    -- ArenaHighCache.guessListData.def = {}
    -- ArenaHighCache.guessListData.atk = {}
    -- ArenaHighCache.initChampRodeo(reader.def,ArenaHighCache.guessListData.def)
    -- ArenaHighCache.initChampRodeo(reader.atk,ArenaHighCache.guessListData.atk)
    ArenaHighCache.guessListData = {}
    for i,v in ipairs(reader.log) do
        local data = {}
        data.atk_id = v.atk_id
        data.atk_name = v.atk_name
        data.atk_lv = v.atk_lv
        data.atk_configid = v.atk_configid
        data.atk_headframe = v.atk_headframe
        data.def_name = v.def_name

        if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" then
            data.atk_name = g_name_decode(v.atk_name)
            data.def_name = g_name_decode(v.def_name)
        end
        
        data.def_id = v.def_id
        data.def_lv = v.def_lv
        data.def_configid = v.def_configid
        data.def_headframe = v.def_headframe
        data.battleid = v.battleid
        data.atkwin = v.atkwin
        data.stage = v.stage
        data.round = v.round
        data.betnum = v.betnum
        data.awardnum = v.awardnum

        table.insert( ArenaHighCache.guessListData,data )
    end
end

function ArenaHighCache.initCurrGuessList(reader)
    -- ArenaHighCache.guessed = {}
    local guess1 = reader.atk_odds
    local guess2 = reader.def_odds
    if guess1 == 0 or guess2 == 0 then
        return 
    end
    ArenaHighCache.guessed.def = {}
    ArenaHighCache.guessed.atk = {}
    ArenaHighCache.guessed.guessed =  reader.guessed
    ArenaHighCache.guessed.atk_odds = reader.atk_odds
    ArenaHighCache.guessed.def_odds = reader.def_odds
    ArenaHighCache.guessed.battleid = reader.vs.battleid
   
    ArenaHighCache.guessed.atkwin = reader.vs.atkwin
    ArenaHighCache.guessed.groupid = reader.vs.groupid
    -- ArenaHighCache.guessed.guessed = reader.vs.guessed
    ArenaHighCache.guessed.playerid = reader.guessid
    printLog(reader.guessid)
    print("============***************-------------------","reader.guessid")
    local func = function(rodeo,datas)
        -- local data = {}
        datas.playerid = rodeo.playerid
        datas.name = rodeo.name
        datas.lv = rodeo.lv
        datas.headid = rodeo.headid
        datas.frameid = rodeo.frameid
        datas.modelid = rodeo.modelid
        datas.title = rodeo.title
        datas.power = 0
        datas.hero = {}
        for i,v in ipairs(rodeo.hero) do
            datas.power = datas.power + v.fight		
            table.insert( datas.hero, HeroCache.copyReaderData(v) )
        end
        if rodeo.reliefer and rodeo.reliefer.configid > 0 then
            datas.reliefer = HeroCache.copyReaderData(rodeo.reliefer)
        end
        
        datas.item = {}
        for i,v in ipairs(rodeo.item) do
            local data = {}
            local data = {}
            data.id				= v.id			
            data.configid		= v.configid	
            data.count			= v.count		
            data.heroid			= v.heroid		
            data.prop			= {}
            if v.score then
                data.score = v.score
            end
            for k,m in ipairs(v.prop) do
                local tempData = {}
                tempData.id = m.id
                tempData.value = m.value
                table.insert(data.prop,tempData)
            end
            data.skill			= {}
            for k,m in ipairs(v.skill) do
                table.insert(data.skill,m)
            end
            data.ready_prop		= {}
            for k,m in ipairs(v.ready_prop) do
                local tempData = {}
                tempData.id = m.id
                tempData.value = m.value
                table.insert(data.ready_prop,tempData)
            end
            data.ready_skill	= {}
            for k,m in ipairs(v.ready_skill) do
                table.insert(data.ready_skill,m)
            end
            table.insert( datas.item, data )
        end
        datas.line = {}
        datas.line.index = rodeo.lineup.index
        datas.line.lineuptype = rodeo.lineup.lineuptype
        datas.line.formationid = rodeo.lineup.formationid
        datas.line.weaponid = rodeo.lineup.weaponid
        datas.line.heartenid = rodeo.lineup.heartenid
        datas.line.relieferid = rodeo.lineup.relieferid
        datas.line.heroid = {}
        for k,m in ipairs(rodeo.lineup.heroid) do
            table.insert(datas.line.heroid,m)
        end
        datas.totem = {}
			if rodeo.totem then
				for i,v in ipairs(rodeo.totem) do
					local data = {}
					data.configid = v.configid
					data.lv = v.lv
					data.grade = v.grade
					data.heroid = v.heroid
					table.insert( datas.totem, data )
				end
			end
        datas.artifact = {}
        
        for i,v in ipairs(rodeo.artifact) do
            local data = {}
            data.configid  = v.configid --配置id
            data.exp       = v.exp      --经验
            data.lv        = v.lv 		--等级
            data.skilllv   = v.skilllv 	--技能等级
            data.refinelv  = v.refinelv --静炼等级
            data.sealcount = v.sealcount --封印数量
            data.skinId    = v.skinid
            table.insert(data.artifact, data)
            
        end

        datas.exclusives = {}
        if rodeo.exclusives then
            for i,v in ipairs(rodeo.exclusives) do
                local trick = {}
                trick.id = v.id
                trick.configid = v.configid
                trick.heroid = v.heroid
                trick.level = v.level
                trick.grade = v.grade
                table.insert(datas.exclusives, trick)
            end
        end

        table.insert(datas, data )
    end
    func(reader.vs.def,ArenaHighCache.guessed.def)
    func(reader.vs.atk,ArenaHighCache.guessed.atk)
end

function ArenaHighCache.onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_ARENA_CHAMP_INIT_RESP  then
        if  reader.returncode == 0 then
            ArenaHighCache.inintMainData(reader)
            if g_show_winer then
                g_show_winer = nil
                g_openDlgWithName("UIArenaHighWiner")
            end
            if tonumber(cc.UserDefault:getInstance():getStringForKey(g_player.id.."matchEnd")) == 1 and ArenaHighCache.matchState ~= 2 and g_player.lv >8 then  --and ArenaHighCache.starTime == 0
                g_openDlgWithName("UIArenaHighWiner")
            end
        end
    elseif msgId == msg_pb.MSGID_ARENA_CHAMP_LOG_RESP then  
        if  reader.returncode == 0 then
            ArenaHighCache.initMatchLog(reader)
        end
    elseif msgId == msg_pb.MSG_ARENA_CHAMP_GUESS_UPDATE_RESP then
        if reader.returncode == 0 then
            ArenaHighCache.guessed.atk_odds = reader.atk_odds
            ArenaHighCache.guessed.def_odds = reader.def_odds
        end
    elseif msgId == msg_pb.MSGID_ARENA_CHAMP_RANK_RESP then
        -- printLog(reader)  1  
        if  reader.returncode == 0 then
            ArenaHighCache.initMatchRank(reader)
        end
    elseif msgId == msg_pb.MSGID_ARENA_CHAMP_BULLET_LIST_RESP then
        if  reader.returncode == 0 then
            ArenaHighCache.initBiliData(reader)
        end
    elseif msgId == msg_pb.MSGID_ARENA_CHAMP_SEND_BULLET_RESP then
        if  reader.returncode == 0 then
            -- ArenaHighCache.updateBiliData(reader)
        end
    elseif msgId == msg_pb.MSGID_ARENA_CHAMP_STAGE_RESP then
        -- printLog(reader) 
        if  reader.returncode == 0 then
            print("9********************************************************")
            local stage = reader.curr_stage
            local req_stage = reader.req_stage
            -- printLog(reader.req_stage)
            -- printLog(reader)

            if stage == 1 or req_stage == 1 then
                ArenaHighCache.initMatchStateData(reader)
            elseif stage == 2 or req_stage == 2 then
                ArenaHighCache.initMatchStateData32(reader)
            elseif stage == 3 or req_stage == 3 then
                ArenaHighCache.initMatchStateData4(reader)
            end
            print("9********************************************************")

        end 
    elseif msgId == msg_pb.MSGID_ARENA_CHAMP_GUESS_LIST_RESP then
        -- printLog(reader)
        if  reader.returncode == 0 then
            ArenaHighCache.initGuessList(reader)
        end  
    elseif msgId == msg_pb.MSGID_ARENA_CHAMP_GUESS_INFO_RESP then
        if  reader.returncode == 0 then
            ArenaHighCache.initCurrGuessList(reader)
        end 
    elseif msgId == msg_pb.MSGID_ARENA_CHAMP_UPDATE_RESP then
        if reader.returncode == 0 then
            printLog(reader)
            if reader.section ~= 2   then
                ArenaHighCache.stage = reader.stage
                ArenaHighCache.round = reader.round
                ArenaHighCache.section = reader.section
                local reader2 = arena_pb.MSG_ARENA_CHAMP_STAGE_REQ()
                reader2.stage = reader.stage
                NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_CHAMP_STAGE_REQ,reader2)
                print(ArenaHighCache.section,ArenaHighCache.stage,"~~~~~~~~~~~~~~~~")
            end
            if reader.section == 1 then
                ArenaHighCache.guessLeftOrRight = 0
                if not g_manager:find("UIArenaHigh") and not g_manager:find("UIArenaMain") and g_player.lv >7  then
                    g_openDlgWithName("UIArenaHighTips")
                end
            end
            -- if reader.section == 2 or reader.section == 2 then
                NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_CHAMP_GUESS_INFO_REQ)
            -- end
            if reader.section == 2 then
                ArenaHighCache.isCanGuess = true
                PushManager.push()
            end
            if reader.section == 3  then
                NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_CHAMP_RANK_REQ)
            end
            ArenaHighCache.getMyMatch()
        end
    elseif msgId == msg_pb.MSGID_ARENA_CHAMP_GUESS_AWARD_RESP then
        if reader.returncode == 0 then
            g_award(reader)
        end
    elseif msgId == msg_pb.MSGID_ARENA_CHAMP_START_RESP then
        if reader.returncode == 0 then
            cc.UserDefault:getInstance():setStringForKey(g_player.id.."matchEnd",1)
            -- 
            NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_CHAMP_INIT_REQ)
            ArenaHighCache.stage = 1
            ArenaHighCache.round = 1
            ArenaHighCache.section = 1
            ArenaHighCache.matchStateData = {}
            ArenaHighCache.matchStateData32 = {}
            ArenaHighCache.matchStateData4 = {}
            local reader2 = arena_pb.MSG_ARENA_CHAMP_STAGE_REQ()
            reader2.stage = 1
            NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_CHAMP_STAGE_REQ,reader2)
        end
    elseif msgId == msg_pb.MSGID_ARENA_CHAMP_END_RESP then
        if reader.returncode == 0 then
            ArenaHighCache.stage = 0
            ArenaHighCache.round = 0
            ArenaHighCache.section = 0
            if  ArenaHighCache.myScore ~= 0 and g_player.lv >8 then  --and ArenaHighCache.starTime == 0
                g_show_winer = true
            end
            ArenaHighCache.isCanGuess = false
            print('冠军赛结束')
            cc.UserDefault:getInstance():setStringForKey(g_player.id.."matchSettle",1)
            NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_CHAMP_INIT_REQ)
            
           
        end
    elseif msgId == msg_pb.MSGID_ARENA_CHAMP_GUESS_UPDATE_RESP then
        if reader.returncode == 0 then
            if ArenaHighCache.guessed and #ArenaHighCache.guessed ~=0 then
                ArenaHighCache.guessed.atk_odds = reader.atk_odds
                ArenaHighCache.guessed.def_odds = reader.def_odds
            end
        end
    -- elseif msgId == msg_pb.MSGID_ARENA_CHAMP_VERSUS_RESP then
    --     if reader.returncode == 0 then
    --         ArenaHighCache.updateMyMatch(reader)
    --     end 
    elseif msgId == msg_pb.MSGID_ARENA_CHAMP_VERSUS_RESP then
        if  reader.returncode == 0 then
            ArenaHighCache.setAtkAndDef(reader)
        end    
    end
end

function ArenaHighCache.guessRed()
    return ArenaHighCache.isCanGuess
end

return ArenaHighCache