local ZoneChampion = {}

ZoneChampion.mainData = {}
ZoneChampion.myRank = 0
ZoneChampion.myScore = 0
ZoneChampion.myPraise = 0
ZoneChampion.myMaxRank = 0
ZoneChampion.ChampionMainPraise = {}
ZoneChampion.starTime = 0
ZoneChampion.ChampionMaininfo = {}
ZoneChampion.matchLog = {}
ZoneChampion.matchRank = {}
ZoneChampion.ChampionRankPraise = {}
ZoneChampion.ChampionRankList = {}

ZoneChampion.bili = {}
ZoneChampion.matchStateData = {}
ZoneChampion.matchStateData32 = {}
ZoneChampion.matchStateData4 = {}
ZoneChampion.guessListData = {}

ZoneChampion.guessed = {} -- 当前竞猜
ZoneChampion.guessMoney = 0

ZoneChampion.stage = 0
ZoneChampion.round = 0
ZoneChampion.section = 0

ZoneChampion.myMatch = {}
ZoneChampion.times1 = 0
ZoneChampion.times3 = 0
ZoneChampion.times2 = 0
ZoneChampion.matchState = 0  
function ZoneChampion.inintMainData(reader)
    -- printLog(reader)
    ZoneChampion.myRank = reader.rank
    ZoneChampion.myScore = reader.score
    ZoneChampion.myPraise = reader.bepraise
    ZoneChampion.myMaxRank = reader.max_rank
    ZoneChampion.starTime = reader.start_time

    ZoneChampion.stage = reader.stage
    ZoneChampion.round = reader.round
    ZoneChampion.section = reader.section
    ZoneChampion.fight_count = reader.fight_count
    ZoneChampion.win_count = reader.win_count
    ZoneChampion.praisednum = reader.praisednum
    if ZoneChampion.starTime == 0 then
        -- if g_server_time -ZoneChampion.starTime <24*3600*3  then
            ZoneChampion.matchState = 1 --未开始
        -- elseif  g_server_time -ZoneChampion.starTime >24*3600*3 + 21*3600+5 and g_server_time -ZoneChampion.starTime <24*3600*3 + 22*3600  then  
        --     ZoneChampion.matchState = 3 --第一轮
        -- elseif  g_server_time -ZoneChampion.starTime >24*3600*5 + 21*3600+5 and g_server_time -ZoneChampion.starTime <24*3600*5 + 22*3600  then
        --     ZoneChampion.matchState = 4 --第二轮
        -- elseif  g_server_time -ZoneChampion.starTime >24*3600*3 + 22*3600 and g_server_time - ZoneChampion.starTime <24*3600*5 + 22*3600  then
        --     ZoneChampion.matchState = 5 --第一轮结束  第二轮未开始
        -- elseif g_server_time -ZoneChampion.starTime >24*3600* 6 then
        --     ZoneChampion.matchState = 0 --结束
        -- end
    else
        ZoneChampion.matchState = 2  --冠军赛开始
    end
    for i,v in ipairs(g_tabSrc("TAB_LadderRule")) do
        if v.Stage == reader.stage  and v.Round == reader.round then
            ZoneChampion.times1 = v.u_SectionTime[1] + g_server_time
            ZoneChampion.times2 = v.u_SectionTime[2] + g_server_time
            ZoneChampion.times3 = v.u_SectionTime[3] + g_server_time
            break
        end
    end
    ZoneChampion.sectionTime = {
        ZoneChampion.times1,ZoneChampion.times2,ZoneChampion.times3
    }

    for i=1,3 do
        local reader2 = arena_pb.MSG_ARENA_CHAMP_STAGE_REQ()
        reader2.stage = i
        NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_CHAMP_STAGE_REQ,reader2)
    end
    NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_CHAMP_RANK_REQ)
    ZoneChampion.ChampionMainPraise = {}
    for i,v in ipairs(reader.praise) do
        table.insert( ZoneChampion.ChampionMainPraise, v )
    end
    for i,v in ipairs(reader.actor) do
        local data = {}
        data.actorid = v.actorid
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
        data.isCanPraise = table.indexof( ZoneChampion.ChampionMainPraise, i ) or 0

        table.insert( ZoneChampion.ChampionMaininfo, data )
    end
end

function ZoneChampion.initMatchLog(reader)
    -- if not reader.ChampionLog then
    --     return 
    -- end
    ZoneChampion.matchLog = {}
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
        data.def_id = v.def_id
        data.def_name = v.def_name
        if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
            data.def_name = g_name_decode(v.def_name)
        end 
        data.def_lv = v.def_lv
        data.def_configid = v.def_configid
        data.def_headframe = v.def_headframe
        data.battleid = v.battleid
        data.atkwin = v.atkwin
        data.off_score = v.off_score
        data.stage = v.stage
        data.round = v.round



        table.insert( ZoneChampion.matchLog , data )
    end
end

function ZoneChampion.getMyMatch()
    -- if #ZoneChampion.matchStateData == 0 then
    --     return nil
    -- end
    table.sort( ZoneChampion.matchStateData4,function(a,b)
        return g_sort_table_min(a,b,{"stage","round"})
    end )
    table.sort( ZoneChampion.matchStateData32,function(a,b)
        return g_sort_table_min(a,b,{"stage","round"})
    end )
    table.sort( ZoneChampion.matchStateData,function(a,b)
        return g_sort_table_min(a,b,{"stage","round"})
    end )
    for i,v in ipairs(ZoneChampion.matchStateData4) do
        for k,p in ipairs(v) do
            if p.def.actorid == ZoneCache.actorid or p.atk.actorid ==  ZoneCache.actorid then
                ZoneChampion.myMatch = p
                
            end
        end
        
    end
    for i,v in ipairs(ZoneChampion.matchStateData32) do
        for k,p in ipairs(v) do
            if p.def.actorid ==  ZoneCache.actorid or p.atk.actorid ==  ZoneCache.actorid then
                ZoneChampion.myMatch = p
            end
        end
        
    end
    for i,v in ipairs(ZoneChampion.matchStateData) do
        for k,p in ipairs(v) do
            if p.def.actorid ==  ZoneCache.actorid or p.atk.actorid ==  ZoneCache.actorid then
                ZoneChampion.myMatch = p
            end
        end
        
    end
   
    if #ZoneChampion.myMatch == 0 then
    else
        return  ZoneChampion.myMatch
    end

    return nil
end

function ZoneChampion.initMatchRank(reader)
    ZoneChampion.ChampionRankList = {}
    for i,v in ipairs(reader.praise) do
        table.insert( ZoneChampion.ChampionRankPraise, v )
    end
    for i,v in ipairs(reader.actor) do
        local data = {}
        data.playerid = v.playerid
        data.actorid = v.actorid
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
        data.isCanPraise = table.indexof( ZoneChampion.ChampionRankPraise, i ) or 0
        table.insert( ZoneChampion.ChampionRankList, data )
    end
end    

function ZoneChampion.initBiliData(reader)
    for i,v in ipairs(reader.bullet) do
        local data = {}
        data.playerid = v.playerid
        data.context = v.context
        table.insert( ZoneChampion.bili  ,data )
    end
end

function ZoneChampion.updateBiliData(reader)
    for i,v in ipairs(reader.bullet) do
        local data = {}
        data.playerid = v.playerid
        data.context = v.context
        table.insert( ZoneChampion.bili ,data )
    end
end

-- function ZoneChampion.initMatchStateData(reader)
--     -- printLog(reader)
--     for i,v in ipairs(reader.round) do
--         for k,p in ipairs(v.versus) do
--             if ZoneChampion.stage == 1 then
--                 ZoneChampion.initVersus(p,ZoneChampion.matchStateData,i)
--             elseif ZoneChampion.stage == 2 then
--                 ZoneChampion.initVersus(p,ZoneChampion.matchStateData32,i) 
--             elseif ZoneChampion.stage == 3 then
--                 ZoneChampion.initVersus(p,ZoneChampion.matchStateData4,i)           
--             end
--         end
--     end
    
-- end
function ZoneChampion.initMatchStateData(reader)
    ZoneChampion.matchStateData = {}

    for i,v in ipairs(reader.round) do
        for k,p in ipairs(v.versus) do
            ZoneChampion.initVersus(p,ZoneChampion.matchStateData,i,reader.curr_stage,reader.curr_round,reader.curr_section)
        end
    end
end    
function ZoneChampion.initMatchStateData32(reader)
    
    ZoneChampion.matchStateData32 = {}

    for i,v in ipairs(reader.round) do
        for k,p in ipairs(v.versus) do
            ZoneChampion.initVersus(p,ZoneChampion.matchStateData32,i,reader.curr_stage,reader.curr_round,reader.curr_section)
        end
    end
end   
function ZoneChampion.initMatchStateData4(reader)
    ZoneChampion.matchStateData4 = {}

    for i,v in ipairs(reader.round) do
        for k,p in ipairs(v.versus) do
            ZoneChampion.initVersus(p,ZoneChampion.matchStateData4,i,reader.curr_stage,reader.curr_round,reader.curr_section)
        end
    end
    
end

function ZoneChampion.initVersus(reader,datas,round,curr_stage,curr_round,curr_section)
    local data = {}
    data.battleid = reader.battleid
    data.atkwin = reader.atkwin
    data.groupid = reader.groupid
    data.curr_round = curr_round
    data.round = curr_round
    data.stage = curr_stage
    data.section = curr_section
    data.atk = {}
    data.def = {}
    function setplayer(value,datas)
        datas.playerid = value.playerid
        datas.actorid = value.actorid
        datas.name = value.name
        if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" then
            datas.name = g_name_decode(value.name)
        end 
        datas.lv = value.lv
        datas.headid = value.headid
        datas.frameid = value.frameid
        datas.modelid = value.modelid
        datas.title = value.title
        datas.power = 0
        datas.hero = {}

        for i,v in ipairs(value.hero) do
            local data = {}
            data.id 			= v.id 			
            data.configid 		= v.configid 		
            data.lv 			= v.lv 			
            data.fight 			= v.fight 
            datas.power = datas.power + v.fight			
            data.star 			= v.star 			
            data.breaklv		= v.breaklv		
            data.rune_hole		= {}
            data.equip_hole		= {}
            data.fixed_skill	= {}
            data.learn_skill	= {}
            data.attribute      = {}
            data.lock			= v.lock	
    
            for k,m in ipairs(v.rune_hole) do
                table.insert(data.rune_hole,m)
            end
            for k,m in ipairs(v.equip_hole) do
                table.insert(data.equip_hole,m)
            end
            for k,m in ipairs(v.fixed_skill) do
                local tempData = {}
                tempData.unlock = m.unlock
                tempData.lv = m.lv
                table.insert(data.fixed_skill,tempData)
            end
            for k,m in ipairs(v.learn_skill) do
                table.insert(data.learn_skill,m)
            end
            for k,m in ipairs(v.attribute) do
                local tempData = {}
                tempData.id    = m.id
                tempData.value = m.value
                table.insert(data.attribute,tempData)
            end
    
            table.insert( datas.hero, data )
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
    
            
    end
    
    setplayer(reader.atk,data.atk)
    setplayer(reader.def,data.def)
    datas[reader.groupid] = datas[reader.groupid] or {}
    table.insert( datas[reader.groupid], data )
end

function ZoneChampion.matchAtkAndDef( ... )
    -- body
end

function ZoneChampion.initChampactor(actor,datas)
    for i,v in ipairs(actor) do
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
        for i,v in ipairs(actor.hero) do
            local data = {}
            
            data.id 			= v.id 			
            data.configid 		= v.configid 		
            data.lv 			= v.lv 			
            data.fight 			= v.fight 			
            data.star 			= v.star 			
            data.breaklv		= v.breaklv		
            data.rune_hole		= {}
            data.equip_hole		= {}
            data.fixed_skill	= {}
            data.learn_skill	= {}
            data.attribute      = {}
            data.lock			= v.lock	
    
            for k,m in ipairs(v.rune_hole) do
                table.insert(data.rune_hole,m)
            end
            for k,m in ipairs(v.equip_hole) do
                table.insert(data.equip_hole,m)
            end
            for k,m in ipairs(v.fixed_skill) do
                local tempData = {}
                tempData.unlock = m.unlock
                tempData.lv = m.lv
                table.insert(data.fixed_skill,tempData)
            end
            for k,m in ipairs(v.learn_skill) do
                table.insert(data.learn_skill,m)
            end
            for k,m in ipairs(v.attribute) do
                local tempData = {}
                tempData.id    = m.id
                tempData.value = m.value
                table.insert(data.attribute,tempData)
            end
    
            table.insert( data.hero, data )
        end
        
        data.item = {}
        for i,v in ipairs(actor.item) do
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
        for i,v in ipairs(actor.lineups) do
            local data = {}
            data.index = v.index
            data.lineuptype = v.lineuptype
            data.formationid = v.formationid
            data.weaponid = v.weaponid
            data.heartenid = v.heartenid
            data.relieferid = v.relieferid
            data.heroid = {}
            for k,m in ipairs(v.heroid) do
                table.insert(data.heroid,m)
            end
            data.line[v.lineuptype][1] = data
        end
        data.artifact = {}
        for i,v in ipairs(actor.artifact) do
            local data = {}
            data.configid  = v.configid --配置id
            data.exp       = v.exp      --经验
            data.lv        = v.lv 		--等级
            data.skilllv   = v.skilllv 	--技能等级
            data.refinelv  = v.refinelv --静炼等级
            data.sealcount = v.sealcount --封印数量

            table.insert(data.artifact, data)
            
        end
        table.insert(datas, data )
    end
end

function ZoneChampion.initGuessList(reader)
    -- ZoneChampion.guessListData.def = {}
    -- ZoneChampion.guessListData.atk = {}
    -- ZoneChampion.initChampactor(reader.def,ZoneChampion.guessListData.def)
    -- ZoneChampion.initChampactor(reader.atk,ZoneChampion.guessListData.atk)
    ZoneChampion.guessListData = {}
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

        table.insert( ZoneChampion.guessListData,data )
    end
end

function ZoneChampion.initCurrGuessList(reader)
    ZoneChampion.guessed = {}
    ZoneChampion.guessed.def = {}
    ZoneChampion.guessed.atk = {}
    ZoneChampion.guessed.guessed = reader.guessed
    ZoneChampion.guessed.atk_odds = reader.atk_odds
    ZoneChampion.guessed.def_odds = reader.def_odds
    ZoneChampion.guessed.battleid = reader.vs.battleid
    ZoneChampion.guessed.atkwin = reader.vs.atkwin
    ZoneChampion.guessed.groupid = reader.vs.groupid
    ZoneChampion.guessed.guessed = reader.vs.guessed
    ZoneChampion.guessed.playerid = 0
    local func = function(actor,datas)
        -- local data = {}
        datas.playerid = actor.playerid
        datas.actorid = actor.actorid
        datas.name = actor.name
        if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
            datas.name = g_name_decode(actor.name)
        end 
        datas.lv = actor.lv
        datas.headid = actor.headid
        datas.frameid = actor.frameid
        datas.modelid = actor.modelid
        datas.title = actor.title
        datas.power = 0
        datas.hero = {}
        for i,v in ipairs(actor.hero) do
            local data = {}
            
            data.id 			= v.id 			
            data.configid 		= v.configid 		
            data.lv 			= v.lv 			
            data.fight 			= v.fight 	
            datas.power = datas.power + v.fight		
            data.star 			= v.star 			
            data.breaklv		= v.breaklv		
            data.rune_hole		= {}
            data.equip_hole		= {}
            data.fixed_skill	= {}
            data.learn_skill	= {}
            data.attribute      = {}
            data.lock			= v.lock	
    
            for k,m in ipairs(v.rune_hole) do
                table.insert(data.rune_hole,m)
            end
            for k,m in ipairs(v.equip_hole) do
                table.insert(data.equip_hole,m)
            end
            for k,m in ipairs(v.fixed_skill) do
                local tempData = {}
                tempData.unlock = m.unlock
                tempData.lv = m.lv
                table.insert(data.fixed_skill,tempData)
            end
            for k,m in ipairs(v.learn_skill) do
                table.insert(data.learn_skill,m)
            end
            for k,m in ipairs(v.attribute) do
                local tempData = {}
                tempData.id    = m.id
                tempData.value = m.value
                table.insert(data.attribute,tempData)
            end
    
            table.insert( datas.hero, data )
        end
        
        datas.item = {}
        for i,v in ipairs(actor.item) do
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
        datas.line.index = actor.lineup.index
        datas.line.lineuptype = actor.lineup.lineuptype
        datas.line.formationid = actor.lineup.formationid
        datas.line.weaponid = actor.lineup.weaponid
        datas.line.heartenid = actor.lineup.heartenid
        datas.line.relieferid = actor.lineup.relieferid
        datas.line.heroid = {}
        for k,m in ipairs(actor.lineup.heroid) do
            table.insert(datas.line.heroid,m)
        end
        datas.artifact = {}
        for i,v in ipairs(actor.artifact) do
            local data = {}
            data.configid  = v.configid --配置id
            data.exp       = v.exp      --经验
            data.lv        = v.lv 		--等级
            data.skilllv   = v.skilllv 	--技能等级
            data.refinelv  = v.refinelv --静炼等级
            data.sealcount = v.sealcount --封印数量

            table.insert(data.artifact, data)
            
        end
        table.insert(datas, data )
    end
    func(reader.vs.def,ZoneChampion.guessed.def)
    func(reader.vs.atk,ZoneChampion.guessed.atk)
end

function ZoneChampion.updateMyMatch(reader)
    ZoneChampion.myMatch.def = {}
    ZoneChampion.myMatch.atk = {}
    local func = function(rodeo,datas)
        datas.playerid = rodeo.playerid
        datas.name = rodeo.name
        if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
            datas.name = g_name_decode(rodeo.name)
        end 
        datas.lv = rodeo.lv
        datas.headid = rodeo.headid
        datas.frameid = rodeo.frameid
        datas.modelid = rodeo.modelid
        datas.title = rodeo.title
        datas.power = 0
        datas.hero = {}
        for i,v in ipairs(rodeo.hero) do
            local data = {}
            
            data.id 			= v.id 			
            data.configid 		= v.configid 		
            data.lv 			= v.lv 			
            data.fight 			= v.fight 	
            datas.power = datas.power + v.fight		
            data.star 			= v.star 			
            data.breaklv		= v.breaklv		
            data.rune_hole		= {}
            data.equip_hole		= {}
            data.fixed_skill	= {}
            data.learn_skill	= {}
            data.attribute      = {}
            data.lock			= v.lock	
    
            for k,m in ipairs(v.rune_hole) do
                table.insert(data.rune_hole,m)
            end
            for k,m in ipairs(v.equip_hole) do
                table.insert(data.equip_hole,m)
            end
            for k,m in ipairs(v.fixed_skill) do
                local tempData = {}
                tempData.unlock = m.unlock
                tempData.lv = m.lv
                table.insert(data.fixed_skill,tempData)
            end
            for k,m in ipairs(v.learn_skill) do
                table.insert(data.learn_skill,m)
            end
            for k,m in ipairs(v.attribute) do
                local tempData = {}
                tempData.id    = m.id
                tempData.value = m.value
                table.insert(data.attribute,tempData)
            end
    
            table.insert( datas.hero, data )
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
        datas.artifact = {}
        for i,v in ipairs(rodeo.artifact) do
            local data = {}
            data.configid  = v.configid --配置id
            data.exp       = v.exp      --经验
            data.lv        = v.lv 		--等级
            data.skilllv   = v.skilllv 	--技能等级
            data.refinelv  = v.refinelv --静炼等级
            data.sealcount = v.sealcount --封印数量

            table.insert(data.artifact, data)
            
        end
        table.insert(datas, data )
    end
    func(reader.versus.def,ZoneChampion.myMatch.def)
    func(reader.versus.atk,ZoneChampion.myMatch.atk)

    -- if g_manager:find("UIArenaHigh") then
        
    -- end
end

function ZoneChampion.onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_ZONE_CHAMP_INIT_RESP  then
        if  reader.returncode == 0 then
            ZoneChampion.inintMainData(reader)
            -- cc.UserDefault:getInstance():getStringForKey("matchEnd")
            if cc.UserDefault:getInstance():getStringForKey(g_player.id.."ZonematchEnd") == 1 and ZoneChampion.starTime == 0 then
                g_openDlgWithName("UIArenaHighWiner")
            end
            -- local reader2 = zone_pb.MSG_ZONE_CHAMP_STAGE_REQ()
            -- reader2.stage = 1
            -- NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_CHAMP_STAGE_REQ,reader2)
        end
    elseif msgId == msg_pb.MSGID_ZONE_CHAMP_LOG_RESP then  
        if  reader.returncode == 0 then
            printLog(reader)
            ZoneChampion.initMatchLog(reader)
        end
    elseif msgId == msg_pb.MSGID_ZONE_CHAMP_RANK_RESP then
        -- printLog(reader)  1  
        if  reader.returncode == 0 then
            ZoneChampion.initMatchRank(reader)
        end
    elseif msgId == msg_pb.MSGID_ZONE_CHAMP_BULLET_LIST_RESP then
        if  reader.returncode == 0 then
            ZoneChampion.initBiliData(reader)
        end
    elseif msgId == msg_pb.MSGID_ZONE_CHAMP_SEND_BULLET_RESP then
        if  reader.returncode == 0 then
            ZoneChampion.updateBiliData(reader)
        end
    elseif msgId == msg_pb.MSGID_ZONE_CHAMP_STAGE_RESP then
        -- printLog(reader) 
        if  reader.returncode == 0 then
            -- ZoneChampion.initMatchStateData(reader)
            print("9+++++++++++++++++++++++++++++++++++++++++++++++++++++")
            local stage = reader.curr_stage
            local req_stage = reader.req_stage
            printLog(reader.req_stage)
            printLog(reader.curr_stage)
            printLog(reader.curr_round)
            -- printLog(reader)

            if stage == 1 or req_stage == 1 then
                ZoneChampion.initMatchStateData(reader)
            elseif stage == 2 or req_stage == 2 then
                ZoneChampion.initMatchStateData32(reader)
            elseif stage == 3 or req_stage == 3 then
                ZoneChampion.initMatchStateData4(reader)
            end
            print("9+++++++++++++++++++++++++++++++++++++++++++++++++++++")
        end 
    elseif msgId == msg_pb.MSGID_ZONE_CHAMP_GUESS_LIST_RESP then
        -- printLog(reader)
        if  reader.returncode == 0 then
            ZoneChampion.initGuessList(reader)
        end  
    elseif msgId == msg_pb.MSGID_ZONE_CHAMP_GUESS_INFO_RESP then
        -- printLog(reader)
        if  reader.returncode == 0 then
            if #ZoneChampion.guessed == 0 and ZoneChampion.stage == 0 then
                ZoneChampion.initCurrGuessList(reader)
            elseif     ZoneChampion.stage ~= 0 then
                ZoneChampion.initCurrGuessList(reader)
            end
            
        end 
    elseif msgId == msg_pb.MSGID_ZONE_CHAMP_UPDATE_RESP then
        if reader.returncode == 0 then
            printLog(reader)
            
            for i,v in ipairs(g_tabSrc("TAB_LadderRule")) do
                if v.Stage == reader.stage  and v.Round == reader.round then
                    -- ZoneChampion.times1 = v.u_SectionTime[1] + g_server_time
                    -- ZoneChampion.times2 = v.u_SectionTime[1] + v.u_SectionTime[2] + g_server_time
                    -- ZoneChampion.times3 = v.u_SectionTime[1] + v.u_SectionTime[2] + v.u_SectionTime[3] + g_server_time

                    ZoneChampion.times1 = v.u_SectionTime[1] + g_server_time
                    ZoneChampion.times2 =  v.u_SectionTime[2] + g_server_time
                    ZoneChampion.times3 =  v.u_SectionTime[3] + g_server_time
                    break
                end
            end
            ZoneChampion.sectionTime = {
                ZoneChampion.times1,ZoneChampion.times2,ZoneChampion.times3
            }
            -- if ZoneChampion.stage ~= reader.stage or ZoneChampion.round ~= reader.round  then
            --     if ZoneChampion.stage == 1 and ZoneChampion.round ~= reader.round then
            --         ZoneChampion.matchStateData = {}
            --     end
            --     if ZoneChampion.stage == 2 and ZoneChampion.round ~= reader.round then
            --         ZoneChampion.matchStateData32 = {}
            --     end
            --     if ZoneChampion.stage == 3 and ZoneChampion.round ~= reader.round then
            --         ZoneChampion.matchStateData4 = {}
            --     end
                
            --     ZoneChampion.stage = reader.stage
            --     ZoneChampion.round = reader.round
            --     ZoneChampion.section = reader.section
            --     dump(ZoneChampion.stage)
            --     local reader2 = zone_pb.MSG_ZONE_CHAMP_STAGE_REQ()
            --     reader2.stage = reader.stage
            --     NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_CHAMP_STAGE_REQ,reader2)
            --     print(ZoneChampion.section,ZoneChampion.stage,"~~~~~~~~~~~~~~~~")
            -- end
            -- if reader.section == 2 then
            --     NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_CHAMP_GUESS_INFO_REQ)
            -- end
            -- ZoneChampion.getMyMatch()
            if reader.section ~= 2   then
                ZoneChampion.stage = reader.stage
                ZoneChampion.round = reader.round
                ZoneChampion.section = reader.section
                local reader2 = arena_pb.MSG_ARENA_CHAMP_STAGE_REQ()
                reader2.stage = reader.stage
                NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_CHAMP_STAGE_REQ,reader2)
                print(ZoneChampion.section,ZoneChampion.stage,"~~~~~~~~~~~~~~~~")
            end
            if reader.section == 1 then
                if not g_manager:find("UIArenaHigh") or not g_manager:find("UIArenaMain")  then
                    g_openDlgWithName("UIArenaHighTips")
                end
            end
            if reader.section == 2 then
                NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_CHAMP_GUESS_INFO_REQ)
            end
            if reader.section == 3  then
                NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_CHAMP_RANK_REQ)
            end
            ZoneChampion.getMyMatch()


            
        end
    elseif msgId == msg_pb.MSGID_ZONE_CHAMP_GUESS_AWARD_RESP then
        if reader.returncode == 0 then
            g_award(reader)
        end
    elseif msgId == msg_pb.MSGID_ZONE_CHAMP_START_RESP then
        if reader.returncode ==0  then
            cc.UserDefault:getInstance():setStringForKey(g_player.id.."ZonematchEnd",1)
            NetWorkManager.sendMsg(msg_pb.MSGID_ZONE_CHAMP_INIT_REQ)
        end
    elseif msgId == msg_pb.MSGID_ZONE_CHAMP_END_RESP then
        if reader.returncode ==0  then
            NetWorkManager.sendMsg(msg_pb.MSGID_ARENA_CHAMP_INIT_REQ)
            ZoneChampion.stage = 0
            ZoneChampion.round = 0
            ZoneChampion.section = 0
        end
    elseif msgId == msg_pb.MSGID_ZONE_CHAMP_GUESS_UPDATE_RESP then
        if reader.returncode ==0 then
            if ZoneChampion.guessed and #ZoneChampion.guessed ~=0 then
                ZoneChampion.guessed.atk_odds = reader.atk_odds
                ZoneChampion.guessed.def_odds = reader.def_odds

                
            end
        end
    elseif msgId == msg_pb.MSGID_ZONE_CHAMP_GUESS_MONEY_RESP then
        printLog(reader)
        if  reader.returncode == 0 then
            ZoneChampion.guessMoney = reader.guessnum
        end 
    elseif msgId == msg_pb.MSGID_ZONE_CHAMP_VERSUS_RESP then
        if reader.returncode == 0 then
            ZoneChampion.updateMyMatch(reader)
        end   
    elseif msgId == msg_pb.MSGID_ZONE_CHAMP_RANK_PRAISE_RESP then
        if reader.returncode == 0 then
            -- ZoneChampion.updateMyMatch(reader)
        end         
    end
end

return ZoneChampion