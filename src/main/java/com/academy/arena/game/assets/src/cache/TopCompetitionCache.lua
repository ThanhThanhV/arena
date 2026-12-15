local TopCompetitionCache = {}

TopCompetitionCache._myrank = 0
TopCompetitionCache.rivallist = {}

TopCompetitionCache.final = {}
TopCompetitionCache.RankRecord = {}

function TopCompetitionCache.initData(reader)
    TopCompetitionCache.openday        = reader.openday
    TopCompetitionCache.rank           = reader.rank
    TopCompetitionCache.rankscore      = reader.rankscore
    TopCompetitionCache.currank        = reader.currank
    TopCompetitionCache.scoremark      = reader.scoremark
    TopCompetitionCache.matchtime      = reader.matchtime
    TopCompetitionCache.thumbsmark     = reader.thumbsmark
    TopCompetitionCache.elitescore     = reader.elitescore
    TopCompetitionCache.myrank         = reader.myrank
    TopCompetitionCache.Arrzoneid      = {}
    TopCompetitionCache.season         = reader.season
    TopCompetitionCache.curzoneid      = reader.curzoneid
    TopCompetitionCache.rival          = TopCompetitionCache.initRival(reader.rival)
    TopCompetitionCache.result         = {}
    TopCompetitionCache.redpot         = reader.redpot
    TopCompetitionCache.winmark        = reader.winmark
    TopCompetitionCache.rankingmark    = reader.rankingmark
    TopCompetitionCache.winnum         = reader.winnum
    TopCompetitionCache.maxrank        = reader.maxrank

    for i,v in ipairs(reader.zoneid) do
        table.insert(TopCompetitionCache.Arrzoneid,v)
    end
    for i,v in ipairs(reader.result) do
        table.insert(TopCompetitionCache.result,v)
    end

end

function TopCompetitionCache.initTopRecord(data)
    TopCompetitionCache.topRecord = {}
    for i,v in ipairs(data.list) do
        local topRecord = {}
        topRecord[1]        = v.currank
        topRecord[2]        = v.maxrank
        topRecord[3]        = v.ordinarycount
        topRecord[4]        = v.ordinarywin
        topRecord[5]        = v.maxhurt
        
        topRecord[6]        = v.curscore
        topRecord[7]        = v.maxscore
        topRecord[8]        = v.seniorcount
        topRecord[9]        = v.seniorwin
        topRecord[10]       = v.maxwin

        -- topRecord[11]       = v.maxhurt
        topRecord[11]       = v.season

        topRecord[12]           = {}
        topRecord[12].id        = v.rival.id
        topRecord[12].name      = v.rival.name
        topRecord[12].headid    = v.rival.headid
        topRecord[12].headframe = v.rival.headframe
        topRecord[12].title     = v.rival.title
        topRecord[12].modelid   = v.rival.modelid
        topRecord[12].power     = v.rival.power
        topRecord[12].lv        = v.rival.lv
        topRecord[12].instance  = v.rival.instance
        topRecord[12].serverid  = v.rival.serverid
        topRecord[12].hurt      = v.rival.hurt

        topRecord[13]           = {}
        topRecord[13].id        = v.mvp.id
        topRecord[13].configid  = v.mvp.configid
        topRecord[13].lv        = v.mvp.lv
        topRecord[13].star      = v.mvp.star
        topRecord[13].fight     = v.mvp.fight
        topRecord[13].breaklv   = v.mvp.breaklv
        topRecord[13].skinid    = v.mvp.skinid
        table.insert(TopCompetitionCache.topRecord,topRecord)
    end
end

function TopCompetitionCache.initRankRecord( data )
    print("***********************************************")
    TopCompetitionCache.RankRecord = {}
    for i,v in ipairs(data.list) do
        local RankRecord      = {}
        RankRecord.zoneid     = v.zoneid
        RankRecord.season     = v.season
        RankRecord.rank       = v.rank
        RankRecord.roleid     = v.roleid
        RankRecord.name       = v.name
        if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
            RankRecord.name = g_name_decode(v.name)
        end 
        RankRecord.headid     = v.headid
        RankRecord.headframe  = v.headframe
        RankRecord.title      = v.title
        RankRecord.modelid    = v.modelid
        RankRecord.power      = v.power
        RankRecord.lv         = v.lv
        RankRecord.instance   = v.instance
        RankRecord.serverid   = v.serverid
        RankRecord.create_time= v.create_time
        RankRecord.fabulousnum= v.fabulousnum
        RankRecord.servername= v.servername
        RankRecord.factionname= v.factionname
        table.insert(TopCompetitionCache.RankRecord,RankRecord)
    end
     table.sort( TopCompetitionCache.RankRecord, function ( a,b )
            return a.create_time > b.create_time
        end )
     print("*********************************************************")
    -- body
end

function TopCompetitionCache.initRival( data )
    local rival = {}
    rival.currank       = data.currank
    rival.actor         = TopCompetitionCache.initActor(data.actor)
    rival.lineposv      = data.linepos
    rival.hero          = {}
    rival.item          = {}
    rival.lineup        = {}
    rival.artifact      = {}
    rival.reliefer      = {}
    for i,v in ipairs(data.hero) do
        table.insert( rival.hero, HeroCache.copyReaderData(v))
    end
    if data.reliefer and data.reliefer.configid > 0 then
        rival.reliefer = HeroCache.copyReaderData(data.reliefer)
    end
    for i,v in ipairs(data.item) do

    --     local data = {}
    --     local data = {}
    --     data.id				= v.id			
    --     data.configid		= v.configid	
    --     data.count			= v.count		
    --     data.heroid			= v.heroid		
    --     data.prop			= {}
    --     if v.score then
    --         data.score = v.score
    --     end
    --     for k,m in ipairs(v.prop) do
    --         local tempData = {}
    --         tempData.id = m.id
    --         tempData.value = m.value
    --         table.insert(data.prop,tempData)
    --     end
    --     data.skill			= {}
    --     for k,m in ipairs(v.skill) do
    --         table.insert(data.skill,m)
    --     end
    --     data.ready_prop		= {}
    --     for k,m in ipairs(v.ready_prop) do
    --         local tempData = {}
    --         tempData.id = m.id
    --         tempData.value = m.value
    --         table.insert(data.ready_prop,tempData)
    --     end
    --     data.ready_skill	= {}
    --     for k,m in ipairs(v.ready_skill) do
    --         table.insert(data.ready_skill,m)
    --     end
        table.insert(rival.item, ItemCache.newReaderData(v))
    end

    rival.totem = {}
    for i,v in ipairs(data.totem) do
        local data = {}
        data.configid = v.configid
        data.lv = v.lv
        data.grade = v.grade
        data.heroid = v.heroid
        table.insert( rival.totem, data )
    end
    rival.exclusives = {}
    if data.exclusives then
        for i,v in ipairs(data.exclusives) do
            local trick = {}
            trick.id = v.id
            trick.configid = v.configid
            trick.heroid = v.heroid
            trick.level = v.level
            trick.grade = v.grade
            table.insert(rival.exclusives, trick)
        end
    end
    rival.line = {}
    
    rival.line.index        = data.lineup.index
    rival.line.lineuptype   = data.lineup.lineuptype
    rival.line.formationid  = data.lineup.formationid
    rival.line.weaponid     = data.lineup.weaponid
    rival.line.heartenid    = data.lineup.heartenid
    rival.line.relieferid   = data.lineup.relieferid
    rival.line.heroid       = {}
    for k,m in ipairs(data.lineup.heroid) do
        table.insert(rival.line.heroid,m)
    end
    
    rival.artifact.configid  = data.artifact.configid --配置id
    rival.artifact.exp       = data.artifact.exp      --经验
    rival.artifact.lv        = data.artifact.lv 		--等级
    rival.artifact.skilllv   = data.artifact.skilllv 	--技能等级
    rival.artifact.refinelv  = data.artifact.refinelv --静炼等级
    rival.artifact.sealcount = data.artifact.sealcount --封印数量
    rival.artifact.skinId    = data.artifact.skinid
    if rival.actor.playerid == 0 then
        rival = {}
    end
    return rival
end 

function TopCompetitionCache.initActor(data)
    local actor = {}
    actor.playerid          = data.playerid
    actor.name              = data.name
    if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
        actor.name = g_name_decode(data.name)
    end 
    actor.lv                = data.lv
    actor.power             = data.power
    actor.headid            = data.headid
    actor.frameid           = data.frameid
    actor.modelid           = data.modelid
    actor.title             = data.title
    actor.gender            = data.gender or 1
    actor.factionname       = data.factionname
    actor.instance          = data.instance
    actor.serverid          = data.serverid
    actor.servername        = data.servername
    actor.servernick        = data.servernick
    actor.id                = data.id
    actor.exclusive_id      = data.exclusive_id

    return  actor
end
function TopCompetitionCache.initLog(sender)
    -- if TopCompetitionCache.hot == 1 then
        TopCompetitionCache.log = {}
    -- else
        TopCompetitionCache.otherlog = {}    
    -- end
    for i,data in ipairs(sender) do
        local log = {}
        log.id = data.id
        log.group = data.group
        log.battleid = data.battleid
        log.result = data.result
        log.play = data.play
        log.forward = data.forward
        log.praise = data.praise
        log.maxround = data.maxround
        log.round = data.round
        log.note = data.note
        log.ack = TopCompetitionCache.initPlayer(data.ack)
        log.def = TopCompetitionCache.initPlayer(data.def)
        log.instance = data.instance
        log.create_time = data.create_time
        if TopCompetitionCache.hot == 0 then
            table.insert( TopCompetitionCache.log,log )
            table.sort( TopCompetitionCache.log, function ( a,b )
                return a.create_time >b.create_time
            end )
        else
            table.insert( TopCompetitionCache.otherlog,log )
            table.sort( TopCompetitionCache.otherlog, function ( a,b )
                return a.create_time >b.create_time
            end )
        end
    end
    
    
end

function TopCompetitionCache.initPlayer(data)
    local player = {}
    player.id = data.id
    player.name = data.name
    if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
        player.name = g_name_decode(data.name)
    end 
    player.headid = data.headid
    player.headframe = data.headframe
    player.title = data.title
    player.modelid = data.modelid
    player.power = data.power
    player.lv = data.lv
    player.formationid = data.formationid
    player.instance = data.instance
    player.herolist = {}
    for i,v in ipairs(data.herolist) do
        table.insert( player.herolist, HeroCache.copyReaderData(v))
        printLog(HeroCache.copyReaderData(v))
    end

    if data.reliefer and data.reliefer.configid > 0 then
        player.reliefer = HeroCache.copyReaderData(data.reliefer)

    end
    player.item = {}
    for i,v in ipairs(data.itemlist) do
    --     local data = {}
    --     data.id				= v.id			
    --     data.configid		= v.configid	
    --     data.count			= v.count		
    --     data.heroid			= v.heroid		
    --     data.prop			= {}
    --     printLog(v)

    --     if v.score then
    --         data.score = v.score
    --     end
    --     for k,m in ipairs(v.prop) do
    --         local tempData = {}
    --         tempData.id = m.id
    --         tempData.value = m.value
    --         table.insert(data.prop,tempData)
    --     end
    --     data.skill			= {}
    --     for k,m in ipairs(v.skill) do
    --         table.insert(data.skill,m)
    --     end
    --     data.ready_prop		= {}
    --     for k,m in ipairs(v.ready_prop) do
    --         local tempData = {}
    --         tempData.id = m.id
    --         tempData.value = m.value
    --         table.insert(data.ready_prop,tempData)
    --     end
    --     data.ready_skill	= {}
    --     for k,m in ipairs(v.ready_skill) do
    --         table.insert(data.ready_skill,m)
    --     end
    --     table.insert( player.item, data )
        table.insert(player.item, ItemCache.newReaderData(v))
    end
    player.line = {}
    
    player.line.index        = data.lineup.index
    player.line.lineuptype   = data.lineup.lineuptype
    player.line.formationid  = data.lineup.formationid
    player.line.weaponid     = data.lineup.weaponid
    player.line.heartenid    = data.lineup.heartenid
    player.line.relieferid   = data.lineup.relieferid
    player.line.heroid       = {}
    for k,m in ipairs(data.lineup.heroid) do
        table.insert(player.line.heroid,m)
    end
    player.artifact = {}
    player.artifact.configid  = data.artifact.configid  --配置id
    player.artifact.exp       = data.artifact.exp       --经验
    player.artifact.lv        = data.artifact.lv 		--等级
    player.artifact.skilllv   = data.artifact.skilllv 	--技能等级
    player.artifact.refinelv  = data.artifact.refinelv  --静炼等级
    player.artifact.sealcount = data.artifact.sealcount --封印数量
    player.artifact.skinId    = data.artifact.skinid
    player.rank = data.rank
    player.oldrank = data.oldrank
    player.score = data.score
    player.oldscore = data.oldscore
    player.elitescore = data.elitescore
    player.oldelitescore = data.oldelitescore
    player.serverid = data.serverid
    player.servername = data.servername
    return player
end

function TopCompetitionCache.onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_TOPCOMPETITION_INFO_RESP then
        if reader.returncode == 0 then
            -- printLog("++++++MSGID_TOPCOMPETITION_INFO_RESP++++++111111111111111111")
            -- printLog(reader)
            -- printLog("++++++++++++++++++++++++++++++++222222222222222222")
            TopCompetitionCache.initData(reader)
        end
    elseif msgId == msg_pb.MSGID_TOPCOMPETITION_GETSCOREREWARD_RESP then
        if reader.returncode == 0 then
            
            TopCompetitionCache.rank = reader.rank
            TopCompetitionCache.scoremark = reader.scoremark
        end
    elseif msgId == msg_pb.MSGID_TOPCOMPETITION_MATCHING_RESP then
        if reader.returncode == 0 then
            TopCompetitionCache.rival = TopCompetitionCache.initRival(reader.rival)
            TopCompetitionCache.matchtime = reader.matchtime
        end    
    elseif msgId == msg_pb.MSGID_TOPCOMPETITION_CHALLENGE_RESP then
        if reader.returncode == 0 then
            -- printLog("+++++TOPCOMPETITION_CHALLENGE+111111111111111111")
            -- printLog(reader)
            -- printLog("++++++++++++++++++++++++++++++++222222222222222222")

            TopCompetitionCache.data = reader.data
            TopCompetitionCache.currankNow = reader.currank
            TopCompetitionCache.oldrank = reader.oldrank
            TopCompetitionCache.rankscore = reader.rankscore
            TopCompetitionCache.oldrankscore = reader.oldrankscore
            TopCompetitionCache.elitescore = reader.elitescore
            TopCompetitionCache.oldelitescore = reader.oldelitescore
            TopCompetitionCache.winnum = reader.winnum
            TopCompetitionCache.resultTime = {}
            
            for i,v in ipairs(reader.result) do
                local result = v
                table.insert(TopCompetitionCache.resultTime,result)
            end

        end 
    elseif msgId == msg_pb.MSGID_TOPCOMPETITION_WARRECORD_RESP then    
        if reader.returncode == 0 then
            print('reader.fighttype', reader.fighttype)
            if reader.fighttype == 1 then
                TopCompetitionCache._redpot = 0
            else
                TopCompetitionCache.redpot = 0
            end
            TopCompetitionCache.hot = reader.hot
            TopCompetitionCache.initLog(reader.fightlog)
        end
    elseif msgId == msg_pb.MSGID_PLAYER_VIPCOUNT_UPDATE_RESP then    
        if reader.returncode == 0 then
            if reader.count.viptype == 100001 then
                TopCompetitionCache.buyCount = reader.count.count
                TopCompetitionCache.canBuyCount = TopCompetitionCache.vipCount(g_player.vip,100001) - reader.count.count
            end
            if reader.count.viptype == 100000 then
                TopCompetitionCache.count =  g_getVipCount(100000) - reader.count.count
            end
            if reader.count.viptype == 100011 then
                TopCompetitionCache._buyCount = reader.count.count
                TopCompetitionCache._canBuyCount = TopCompetitionCache.vipCount(g_player.vip,100011) - reader.count.count
            end
            if reader.count.viptype == 100010 then
                TopCompetitionCache._count =  g_getVipCount(100010) - reader.count.count
            end
        end  

    elseif msgId == msg_pb.MSGID_TOPCOMPETITION_HISTORY_RESP then
        if reader.returncode == 0 then
            -- printLog("++++++++++++++++++++++++++++++++111111111111111111")
            -- printLog(reader)
            -- printLog("++++++++++++++++++++++++++++++++222222222222222222")
            TopCompetitionCache.initTopRecord(reader)
        end

    elseif msgId == msg_pb.MSGID_TOPCOMPETITION_RANK_RESP  then
        if reader.returncode == 0 then
            -- printLog(reader)
            TopCompetitionCache.zoneid = reader.zoneid
            TopCompetitionCache.initRankRecord(reader)
        end
    elseif msgId == msg_pb.MSGID_TOPCOMPETITION_THUMBS_RESP then
        TopCompetitionCache.thumbsmark     = reader.thumbsmark

    elseif msgId == msg_pb.MSGID_TOPCOMPETITION_ACHREWARD_RESP then
        if reader.type == 1 then
            TopCompetitionCache.winmark        = reader.mark
        else
            TopCompetitionCache.rankingmark    = reader.mark
        end

    elseif msgId == msg_pb.MSGID_PLAYER_VIPCOUNT_RESP then
        if reader.returncode == 0 then
        
            for i,v in ipairs(reader.countlist) do
                if v.viptype == 100001 then
                    TopCompetitionCache.buyCount = v.count
                    TopCompetitionCache.canBuyCount =  g_getVipCount(100001) - v.count
                end
                if v.viptype == 100000 then
                    TopCompetitionCache.count = g_getVipCount(100000) - v.count
                end
                if v.viptype == 100011 then
                    TopCompetitionCache._buyCount = v.count
                    TopCompetitionCache._canBuyCount =  g_getVipCount(100011) - v.count
                end
                if v.viptype == 100010 then
                    TopCompetitionCache._count = g_getVipCount(100010) - v.count
                end
            end
        end

    elseif msgId == msg_pb.MSGID_TOPCOMPETITION_GETRIVAL_RESP then
        if reader.returncode == 0 then
            -- printLog("++++++++++++++++++++++++++++++++111111111111111111--")
            -- printLog(reader)
            -- printLog("++++++++++++++++++++++++++++++++222222222222222222++")
            TopCompetitionCache.refresh = reader.refresh
            TopCompetitionCache._myrank = reader.myrank
            TopCompetitionCache._redpot = reader.redpot
            print('reader.redpot 111', reader.redpot)
            -- printLog(reader)
            TopCompetitionCache.rivallist = {}

            for i,v in ipairs(reader.rivallist) do
                -- printLog(v)
                table.insert(TopCompetitionCache.rivallist,TopCompetitionCache.initRival(v))
            end

        end

    elseif msgId == msg_pb.MSGID_TOPCOMPETITION_RANKLIST_RESP then
        if reader.returncode == 0 then
            --  printLog("++++++++++++++++++++++++++++++++111111111111111111")
            -- printLog(reader)
            -- printLog("++++++++++++++++++++++++++++++++222222222222222222")
            TopCompetitionCache.rankList ={}  
            for i,v in ipairs(reader.list) do
                table.insert(TopCompetitionCache.rankList,TopCompetitionCache.initActor(v))

            end
        end
    elseif msgId == msg_pb.MSGID_TOPCOMPETITION_LEGEND_RESP then
        if reader.returncode == 0 then
             printLog("++++++++++++++++++++++++++++++++111111111111111111")
            printLog(reader)
            printLog("++++++++++++++++++++++++++++++++222222222222222222")
            TopCompetitionCache.initRankRecord(reader)

            if g_top_final_end then
                g_top_final_end = nil
                local final_winn = GameUserDefault.getString('final_winn_'..g_player.id)
                local lists = string.split(final_winn, '_')
                if lists[2] == 'false' then
                    GameUserDefault.setString('final_winn_'..g_player.id, TopCompetitionCache.season..'_true_'..g_getAppointTimestamp(59, 35, 20))
                    if #TopCompetitionCache.RankRecord > 0 then
                        g_openDlgWithName('UISupremeFinalWinner')
                    end
                end
            end
            if TopCompetitionCache.final.section_time == 0 then
                local final_winn = GameUserDefault.getString('final_winn_'..g_player.id)
                if final_winn == '' then
                    local time = (g_tab('TAB_StageSeason', 4, 'StartTime') - TopCompetitionCache.openday) * 24 * 3600 + g_getAppointTimestamp(59, 35, 20)
                    GameUserDefault.setString('final_winn_'..g_player.id, TopCompetitionCache.season..'_false_'..time)
                else
                    local lists = string.split(final_winn, '_')
                    if lists[2] == 'false' and g_server_time > tonumber(lists[3]) then
                        GameUserDefault.setString('final_winn_'..g_player.id, TopCompetitionCache.season..'_true_'..lists[3])
                        if #TopCompetitionCache.RankRecord > 0 then
                            g_openDlgWithName('UISupremeFinalWinner')
                        end
                    end
                    if tonumber(lists[1]) ~= TopCompetitionCache.season then
                        local time = (g_tab('TAB_StageSeason', 4, 'StartTime') - TopCompetitionCache.openday) * 24 * 3600 + g_getAppointTimestamp(59, 35, 20)
                        if g_server_time >= time then
                            GameUserDefault.setString('final_winn_'..g_player.id, TopCompetitionCache.season..'_true_'..time)
                            if #TopCompetitionCache.RankRecord > 0 then
                                g_openDlgWithName('UISupremeFinalWinner')
                            end
                        else
                            GameUserDefault.setString('final_winn_'..g_player.id, TopCompetitionCache.season..'_false_'..time)
                        end
                    end
                end
            end
        end
    elseif msgId == msg_pb.MSGID_TOPCOMPETITION_PRELIMINARYRECORD_RESP then
        if reader.returncode == 0 then
             printLog("++++++++++++++++++++++++++++++++111111111111111111")
            printLog(reader)
            printLog("++++++++++++++++++++++++++++++++222222222222222222")
            TopCompetitionCache.hot = reader.hot
            TopCompetitionCache.TopCompetitionCache.initLog(reader.fightlog)
        end

    elseif msgId ==msg_pb.MSGID_TOPCOMPETITION_PRECHALLENGE_RESP then
        if reader.returncode == 0 then
            TopCompetitionCache._oldrank = TopCompetitionCache._myrank
            TopCompetitionCache._myrank = reader.myrank
            TopCompetitionCache.winnum = reader.winnum
            if reader.data.returncode == 1 then
                TopCompetitionCache.rivallist = {}
                for i,v in ipairs(reader.rivallist) do
                    table.insert(TopCompetitionCache.rivallist,TopCompetitionCache.initRival(v))
                end
            end

        end
    elseif msgId == msg_pb.MSGID_TOPCOMPETITION_REDPOT_RESP then
        if reader.returncode == 0 then
            if reader.type == 1 then
                TopCompetitionCache.redpot = reader.redpot
            else
                print('reader.redpot 1121', reader.redpot)
                TopCompetitionCache._redpot = reader.redpot
                if g_manager:find('UISupremeFight') then
                    NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_GETRIVAL_REQ)
                end
            end
        end
        
    --段位赛决赛
    elseif msgId == msg_pb.MSGID_TOPCOMPETITION_FINAL_INIT_RESP and reader.returncode == 0 then
        TopCompetitionCache.final.started = reader.started
        TopCompetitionCache.final.rank = reader.rank
        TopCompetitionCache.final.stage = reader.stage
        TopCompetitionCache.final.round = reader.round
        TopCompetitionCache.final.section = reader.section
        TopCompetitionCache.final.start_time = reader.start_time + g_init_zone_time + 20 * 3600 --start_time定为0点显示对战列表，正式开始加20小时
        TopCompetitionCache.final.section_time = reader.section_time
        TopCompetitionCache.final.guessnum = reader.guessnum
        print('决赛初始化')
        print('reader.started', reader.started)
        print('TopCompetitionCache.final.stage', TopCompetitionCache.final.stage)
        print('TopCompetitionCache.final.round', TopCompetitionCache.final.round)
        print('TopCompetitionCache.final.section', TopCompetitionCache.final.section)
        local round = 0
        if TopCompetitionCache.final.stage == 1 then
            round = TopCompetitionCache.final.round
        elseif TopCompetitionCache.final.stage == 2 then
            round = TopCompetitionCache.final.round + 3
        elseif TopCompetitionCache.final.stage == 3 then
            round = TopCompetitionCache.final.round + 5
        end
        TopCompetitionCache.final.cur_round = round
        for i,v in ipairs(g_tabSrc('TAB_StageFinRound')) do
            if v.Round == TopCompetitionCache.final.cur_round then
                TopCompetitionCache.final.sec_endtime = TopCompetitionCache.final.section_time + v.u_Time[reader.section]
            end
        end
        for i=1,reader.stage do
            local reader = topcompetition_pb.MSG_TOPCOMPETITION_STAGE_REQ()
            reader.stage = i
            NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_STAGE_REQ, reader)
        end
        NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_LAST_VERSUS_REQ)

    elseif msgId == msg_pb.MSGID_TOPCOMPETITION_GUESS_INFO_RESP and reader.returncode == 0 then
        TopCompetitionCache.final.vs = TopCompetitionCache.initTopVersus(reader.vs)
        TopCompetitionCache.final.guessed = reader.guessed
        TopCompetitionCache.final.atk_odds = reader.atk_odds
        TopCompetitionCache.final.def_odds = reader.def_odds
        TopCompetitionCache.final.guessid = reader.guessid

    elseif msgId == msg_pb.MSGID_TOPCOMPETITION_GUESS_UPDATE_RESP and reader.returncode == 0 then
        TopCompetitionCache.final.atk_odds = reader.atk_odds
        TopCompetitionCache.final.def_odds = reader.def_odds

    elseif msgId == msg_pb.MSGID_TOPCOMPETITION_GUESS_RESP and reader.returncode == 0 then
        print('竞猜id reader.rodeoid', reader.rodeoid)
        TopCompetitionCache.final.guessid = reader.rodeoid
        TopCompetitionCache.final.guessed = 1
        
    elseif msgId == msg_pb.MSGID_TOPCOMPETITION_FINAL_RANK_RESP and reader.returncode == 0 then
        TopCompetitionCache.final.ranks = {}
        for i,v in ipairs(reader.actor) do
            table.insert(TopCompetitionCache.final.ranks, TopCompetitionCache.initActor(v))
        end

    elseif msgId == msg_pb.MSGID_TOPCOMPETITION_BULLET_LIST_RESP and reader.returncode == 0 then
        TopCompetitionCache.final.bullets = {}
        for i,v in ipairs(reader.bullet) do
            local bullet = {}
            bullet.playerid = v.playerid
            bullet.context = v.context
            table.insert(TopCompetitionCache.final.bullets, bullet)
        end

    elseif msgId == msg_pb.MSGID_TOPCOMPETITION_SEND_BULLET_RESP and reader.returncode == 0 then
        TopCompetitionCache.final.bullet = {}
        for i,v in ipairs(reader.bullet) do
            local bullet = {}
            bullet.playerid = v.playerid
            bullet.context = g_decodeURI( v.context)
            table.insert(TopCompetitionCache.final.bullet, bullet)
        end

    elseif msgId == msg_pb.MSGID_TOPCOMPETITION_STAGE_RESP and reader.returncode == 0 then
        TopCompetitionCache.final.curr_stage = reader.curr_stage
        TopCompetitionCache.final.curr_round = reader.curr_round
        TopCompetitionCache.final.curr_section = reader.curr_section
        TopCompetitionCache.final.req_stage = reader.req_stage
        TopCompetitionCache.final.rounds = {}
        for i,v in ipairs(reader.round) do
            table.insert(TopCompetitionCache.final.rounds, TopCompetitionCache.initTopRound(v))
        end
        print('阶段数据返回')
        print('STAGE  reader.curr_stage', reader.curr_stage)
        print('STAGE  reader.curr_round', reader.curr_round)
        print('STAGE  reader.curr_section', reader.curr_section)
        print('STAGE  reader.req_stage', reader.req_stage)
        for i,v in ipairs(TopCompetitionCache.final.rounds) do
            print('stage:'..reader.req_stage, 'round:'..i, '长度：'..#v)
        end
        TopCompetitionCache.final.stage_sort = TopCompetitionCache.final.stage_sort or {}
        TopCompetitionCache.final.stage_sort[reader.req_stage] = table.clone(TopCompetitionCache.final.rounds)
        print('')
        print('')

    elseif msgId == msg_pb.MSGID_TOPCOMPETITION_GUESS_LIST_RESP and reader.returncode == 0 then
        TopCompetitionCache.final.logs = {}
        for i,v in ipairs(reader.log) do
            table.insert(TopCompetitionCache.final.logs, TopCompetitionCache.initGuessLog(v))
        end

    elseif msgId == msg_pb.MSGID_TOPCOMPETITION_UPDATE_RESP and reader.returncode == 0 then
        -- enum TopSection
        --     cs_ready = 1; // 准备阶段
        --     cs_guess = 2; // 竞猜阶段
        --     cs_battle = 3;// 战斗阶段
        -- enum TopStage
        --     cs_selection = 1; // 选拔赛
        --     cs_eliminate = 2; // 淘汰赛
        --     cs_semifinals = 3;// 半决赛
        TopCompetitionCache.final.stage = reader.stage
        TopCompetitionCache.final.round = reader.round
        TopCompetitionCache.final.section = reader.section
        TopCompetitionCache.final.section_time = reader.sectime --阶段开启时间
        local round = 0
        if TopCompetitionCache.final.stage == 1 then
            round = TopCompetitionCache.final.round
        elseif TopCompetitionCache.final.stage == 2 then
            round = TopCompetitionCache.final.round + 3
        elseif TopCompetitionCache.final.stage == 3 then
            round = TopCompetitionCache.final.round + 5
        end
        TopCompetitionCache.final.cur_round = round
        for i,v in ipairs(g_tabSrc('TAB_StageFinRound')) do
            if v.Round == TopCompetitionCache.final.cur_round then
                TopCompetitionCache.final.sec_endtime = TopCompetitionCache.final.section_time + v.u_Time[reader.section]
            end
        end
        print('阶段更新')
        print('UPDATE reader.stage', reader.stage)
        print('UPDATE reader.round', reader.round)
        print('UPDATE reader.section', reader.section)
        print('UPDATE reader.sectime', reader.sectime)
        print('')
        if reader.section == 1 and g_server_time >= TopCompetitionCache.final.start_time then
            if not g_manager:find("UISupremeFinalTips") and not g_manager:find("UISupremeFinal") and g_itemnodes_cp then
                g_openDlgWithName("UISupremeFinalTips")
            end
        end
        local readr = topcompetition_pb.MSG_TOPCOMPETITION_STAGE_REQ()
        readr.stage = reader.stage
        NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_STAGE_REQ, readr)
        if reader.section == 3 then
            TopCompetitionCache.final.playvs = true
        end
        if reader.section == 2 or reader.section == 3 then
            NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_GUESS_INFO_REQ)
        end
        NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_LAST_VERSUS_REQ)

    elseif msgId == msg_pb.MSGID_TOPCOMPETITION_VERSUS_RESP and reader.returncode == 0 then
        TopCompetitionCache.final.versus =  TopCompetitionCache.initTopVersus(reader.versus)

    elseif msgId == msg_pb.MSGID_TOPCOMPETITION_LAST_VERSUS_RESP and reader.returncode == 0 then
        TopCompetitionCache.final.lastversus =  TopCompetitionCache.initTopVersus(reader.versus)

    elseif msgId == msg_pb.MSGID_TOPCOMPETITION_START_RESP and reader.returncode == 0 then
        print('决赛开启')
        print('')
        NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_FINAL_INIT_REQ)

    elseif msgId == msg_pb.MSGID_TOPCOMPETITION_END_RESP and reader.returncode == 0 then
        print('决赛结束')
        print('')
        g_top_final_end = true
        TopCompetitionCache.final.end_flag = true
        NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_FINAL_INIT_REQ)
        NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_FINAL_REWARD_LIST_REQ)
        NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_LEGEND_REQ)

    elseif msgId == msg_pb.MSGID_TOPCOMPETITION_GUESS_AWARD_RESP and reader.returncode == 0 then
        TopCompetitionCache.final.guessnum = reader.guessnum
        print('當前竞猜币：', reader.guessnum)
        local award = {}
        for i,v in ipairs(reader.award) do
            local data = {}
            data.configid = v.configid
            data.count =  v.count
            data.id = v.id
            if v.star and v.star ~= 0 then
                data.star = v.star
            end
            if v.lv and v.lv ~= 0 then
                data.lv = v.lv
            end
            if v.breaklv and v.breaklv ~= 0 then
                data.breaklv = v.breaklv
            end
            table.insert( award,data )
        end
        dump(award)
        if #award >0 then
            g_openDlgWithName('UISupremeFinalGuessWin', DlgManager._border, award)
        end

    elseif msgId == msg_pb.MSGID_TOPCOMPETITION_LOOK_RESP and reader.returncode == 0 then
        local look = {}
        look.playerid = reader.rivallist.actor.playerid
        look.actorid = reader.rivallist.actor.actorid
        look.name = reader.rivallist.actor.name
        if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
            look.name = g_name_decode(reader.rivallist.actor.name)
        end 
        look.factionid = reader.rivallist.actor.factionid
        look.factionname = reader.rivallist.actor.factionname
        look.lv = reader.rivallist.actor.lv
        look.headid = reader.rivallist.actor.headid
        look.frameid = reader.rivallist.actor.frameid
        look.title = reader.rivallist.actor.title
        look.power = reader.rivallist.actor.power
        look.praise = reader.rivallist.actor.praise
        look.rank = reader.rivallist.actor.rank
        look.gender =reader.rivallist.actor.gender
        look.currank = reader.rivallist.currank
        look.toprank = reader.rivallist.toprank
        look.viplv = reader.rivallist.actor.viplv
        look.modelid = reader.rivallist.actor.modelid
        look.hero = {}
        if reader.rivallist.reliefer and reader.rivallist.reliefer.configid >0  then
            look.reliefer = HeroCache.copyReaderData(reader.rivallist.reliefer)
        end
        for i,v in ipairs(reader.rivallist.hero) do
            table.insert( look.hero, HeroCache.copyReaderData(v) )
        end
        
        look.item = {}
        for i,v in ipairs(reader.rivallist.item) do
            table.insert( look.item, ItemCache.newReaderData(v) )
        end
        look.totem = {}
			if reader.totem then
				for i,v in ipairs(reader.totem) do
					local data = {}
					data.configid = v.configid
					data.lv = v.lv
					data.grade = v.grade
					data.heroid = v.heroid
					table.insert( look.totem, data )
				end
			end
        look.exclusives = {}
        if reader.exclusives then
            for i,v in ipairs(reader.exclusives) do
                local trick = {}
                trick.id = v.id
                trick.configid = v.configid
                trick.heroid = v.heroid
                trick.level = v.level
                trick.grade = v.grade
                table.insert(look.exclusives, trick)
            end
        end
        TopCompetitionCache.final.look = look

    elseif msgId == msg_pb.MSGID_TOPCOMPETITION_FINAL_REWARD_LIST_RESP and reader.returncode == 0 then
        TopCompetitionCache.final.awdlist = {}
        TopCompetitionCache.final.awdmambers = {}
        print('红包列表', #reader.reward)
        for i,v in ipairs(reader.reward) do
            local reawd = {}
            reawd.rewardid = v.rewardid
            reawd.season = v.season
            reawd.rank = v.rank
            reawd.playerid = v.playerid
            reawd.playername = v.playername
            if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
                reawd.playername = g_name_decode(v.playername)
            end 
            table.insert(TopCompetitionCache.final.awdlist, reawd)
            local rder = topcompetition_pb.MSG_TOPCOMPETITION_FINAL_REWARD_INFO_REQ()
            rder.rewardid = v.rewardid
            NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_FINAL_REWARD_INFO_REQ, rder)
            print(' v.rewardid',  v.rewardid)
        end        

    elseif msgId == msg_pb.MSGID_TOPCOMPETITION_FINAL_REWARD_INFO_RESP and reader.returncode == 0 then
        for i,v in ipairs(reader.mem) do
            if i == 1 then
                TopCompetitionCache.final.awdmambers[v.rewardid] = {}
            end
            table.insert(TopCompetitionCache.final.awdmambers[v.rewardid], TopCompetitionCache.initRewardMembers(v))
        end

    elseif msgId == msg_pb.MSGID_TOPCOMPETITION_FINAL_REWARD_RESP and reader.returncode == 0 then
        print('红包奖励', reader.mem.rewardid)
        for i,v in ipairs(reader.award) do
            print(i,v.configid, v.count)
        end
        local rder = topcompetition_pb.MSG_TOPCOMPETITION_FINAL_REWARD_INFO_REQ()
        rder.rewardid = reader.mem.rewardid
        NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_FINAL_REWARD_INFO_REQ, rder)
    end
end

function TopCompetitionCache.initRewardMembers(v)
    local meber = {}
    meber.rewardid = v.rewardid
    meber.playerid = v.playerid
    meber.playername = v.playername
    if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
        meber.playername = g_name_decode(v.playername)
    end 
    meber.configid = v.configid
    meber.headid = v.headid
    meber.headframe = v.headframe
    meber.lv = v.lv
    meber.createtime = v.createtime
    return v
end

function TopCompetitionCache.getFightVersusList(stage, group)
    if not TopCompetitionCache.final.stage_sort then
        return {}
    end
    local rounds = TopCompetitionCache.final.stage_sort[stage]
    local round1 = {}
    if rounds and #rounds > 0 then
        for i,v in ipairs(rounds[1]) do
            if v.groupid == group then
                table.insert(round1, v)
            end
        end
    else
        return {}
    end
    local versus = {}
    if stage == 1 then
        for i=1,3 do
            if i == 1 then
                table.insert(versus, round1)
            else
                table.insert(versus, TopCompetitionCache.getBackendVersus(versus[i-1], rounds[i]))
            end
        end
    else
        for i=1,2 do
            if i == 1 then
                table.insert(versus, round1)
            else
                table.insert(versus, TopCompetitionCache.getBackendVersus(versus[i-1], rounds[i]))
            end
        end
    end
    return versus
end

function TopCompetitionCache.getBackendVersus(front, backend)
    if front and #front > 0 and backend and #backend > 0 then
        local versus = {}
        local sertin = {}
        for i,v in ipairs(front) do
            for j,k in ipairs(backend) do
                if v.atk.rodeoid == k.atk.rodeoid or v.def.rodeoid == k.atk.rodeoid or v.def.rodeoid == k.def.rodeoid or v.atk.rodeoid == k.def.rodeoid then
                    if not table.indexOf(sertin, k.atk.rodeoid) and not table.indexOf(sertin, k.def.rodeoid) then
                        for m,n in ipairs(front) do
                            if k.atk.rodeoid == n.atk.rodeoid or k.atk.rodeoid == n.def.rodeoid then
                                k.atkfront = n
                                break
                            end
                        end
                        for m,n in ipairs(front) do
                            if k.def.rodeoid == n.atk.rodeoid or k.def.rodeoid == n.def.rodeoid then
                                k.deffront = n
                                break
                            end
                        end
                        table.insert(versus, k)
                        table.insert(sertin, k.atk.rodeoid)
                        table.insert(sertin, k.def.rodeoid)
                    end
                end
            end
        end
        return versus
    else
        return nil
    end
end

function TopCompetitionCache.isNowStageWeedout(stage, round)
    if TopCompetitionCache.final.stage_sort[stage] then
        local rounds = TopCompetitionCache.final.stage_sort[stage]
        if rounds and rounds[round] then
            for i,vers in ipairs(rounds[round]) do
                if vers.atk.playerid == g_player.id or vers.def.playerid == g_player.id then
                    return true
                end
            end
        end
    end
end

function TopCompetitionCache.getMaxStageWeedout()
    local versinfunc = function(versuss)
        for j,vers in ipairs(versuss) do
            if vers.atk.playerid == g_player.id or vers.def.playerid == g_player.id then
                return true
            end
        end
    end
    for j=1,TopCompetitionCache.final.stage do
        local rounds = TopCompetitionCache.final.stage_sort[j]
        for i,versuss in ipairs(rounds) do
            if not versinfunc(versuss) then
                if j == 1 then
                    return i
                elseif j == 2 then
                    return 3 + i
                elseif j == 3 then
                    return 5 + i 
                end
            end
            if j == 3 and i == 2 then
                return 7
            end
        end
    end
end

function TopCompetitionCache.initGuessLog(v)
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
    data.result = v.result          
    data.stage = v.stage           
    data.round = v.round           
    data.betnum = v.betnum          
    data.awardnum = v.awardnum        
    data.guess_name = v.guess_name        
    return data
end

function TopCompetitionCache.initTopRound(v)
    local versus = {}
    for i,vs in ipairs(v.versus) do
        table.insert(versus, TopCompetitionCache.initVersusShow(vs))
    end
    return versus
end

function TopCompetitionCache.initVersusShow(v)
    local data = {}
    data.atk = TopCompetitionCache.initVersusActor(v.atk)
    data.def = TopCompetitionCache.initVersusActor(v.def)
    data.versusid = v.versusid
    data.groupid = v.groupid
    data.battleid = v.battleid
    data.result = v.result
    return data
end

function TopCompetitionCache.initVersusActor(v)
    local data = {}
    data.rodeoid = v.rodeoid
    data.name = v.name
    if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
        data.name = g_name_decode(v.name)
    end 
    data.headid = v.headid
    data.headframe = v.headframe
    data.servernick = v.servernick
    data.playerid = v.playerid
    return data
end

function TopCompetitionCache.initTopVersus(v)
    local data = {}
    data.atk = TopCompetitionCache.initTopActor(v.atk)
    data.def = TopCompetitionCache.initTopActor(v.def)
    data.battleid = v.battleid
    data.result = v.result
    data.groupid = v.groupid
    data.versusid = v.versusid
    return data
end

function TopCompetitionCache.initTopActor(data)
    local actor = {}
    actor.rodeoid           = data.rodeoid
    actor.playerid          = data.playerid
    actor.name              = data.name
    if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
        actor.name = g_name_decode(data.name)
    end 
    actor.lv                = data.lv
    actor.headid            = data.headid
    actor.frameid           = data.frameid
    actor.modelid           = data.modelid
    actor.title             = data.title
    actor.lineup = {}
    actor.lineup.formationid = data.lineup.formationid
    actor.lineup.weaponid = data.lineup.weaponid
    actor.lineup.heartenid = data.lineup.heartenid
    actor.lineup.relieferid = data.lineup.relieferid
    actor.lineup.heroid = {}
    for k,m in ipairs(data.lineup.heroid) do
        table.insert(actor.lineup.heroid,m)
    end
    actor.artifact = {}
    actor.artifact.configid = data.artifact.configid
    actor.artifact.skinid = data.artifact.skinid
    actor.hero = {}
    for i,v in ipairs(data.hero) do
        table.insert(actor.hero, HeroCache.copyReaderData(v))
    end
    actor.item = {}
     for i,v in ipairs(data.item) do
        table.insert(actor.item, ItemCache.newReaderData(v))
    end
    if data.reliefer and data.reliefer.configid > 0 then
        actor.reliefer = HeroCache.copyReaderData(data.reliefer)
    end
    actor.totem = {}
    if data.totem then
        for i,v in ipairs(data.totem) do
            local data = {}
            data.configid = v.configid
            data.lv = v.lv
            data.grade = v.grade
            data.heroid = v.heroid
            table.insert( actor.totem, data )
        end
    end
    actor.exclusives = {}
    if data.exclusives then
        for i,v in ipairs(data.exclusives) do
            local trick = {}
            trick.id = v.id
            trick.configid = v.configid
            trick.heroid = v.heroid
            trick.level = v.level
            trick.grade = v.grade
            table.insert(actor.exclusives, trick)
        end
    end
    return actor
end

function TopCompetitionCache.groudFightlog(group)
    local data = {}
    if group == 1 then
        data = TopCompetitionCache.otherlog
    else
        data = TopCompetitionCache.log
    end
    return data

end

function TopCompetitionCache.redPoint()
    if g_player.worldLv >= g_tab("TAB_GlobleValue",10246,"Value") and g_player.lv >= g_tab("TAB_GlobleValue",10245,"Value") then
        -- 常规赛
        if ActivityCache.reddotSupremeFightFund() then
            return true
        end
        if TopCompetitionCache.changeRed() or TopCompetitionCache.btnRedPot() or TopCompetitionCache.challengeRedPot() then
            return true
        end
        -- 预赛
        if TopCompetitionCache.openday and TopCompetitionCache.openday <= g_tab("TAB_StageSeason", 3, 'FinishTime') and TopCompetitionCache.openday >= g_tab("TAB_StageSeason", 3, 'StartTime') then
            return TopCompetitionCache.reddotChampFinalPre()
        end
        -- 决赛
        if TopCompetitionCache.openday and TopCompetitionCache.openday <= g_tab("TAB_StageSeason", 4, 'FinishTime') and TopCompetitionCache.openday >= g_tab("TAB_StageSeason", 4, 'StartTime') then
            return TopCompetitionCache.reddotChamFinalTab()
        end
        
        if TopCompetitionCache.shopReddot() then
            return true
        end   
    end
end

function TopCompetitionCache.reddotChamFinalTab()
    if TopCompetitionCache.openday and TopCompetitionCache.openday <= g_tab("TAB_StageSeason", 4, 'FinishTime') and TopCompetitionCache.openday >= g_tab("TAB_StageSeason", 4, 'StartTime') then
        if TopCompetitionCache.reddotChampFinalPreThumb() then
            return true
        end
        if TopCompetitionCache.reddotChamFinalGuess() then
            return true
        end
    end
end

function TopCompetitionCache.reddotChamFinalGuess()
    if TopCompetitionCache.final.section == 2 and TopCompetitionCache.final.guessed ~= 1 then
        return true
    end
end

function TopCompetitionCache.reddotChampFinalPre()
    if TopCompetitionCache.openday and TopCompetitionCache.openday <= g_tab("TAB_StageSeason", 3, 'FinishTime') and TopCompetitionCache.openday >= g_tab("TAB_StageSeason", 3, 'StartTime') then
        if g_server_time < g_getAppointTimestamp(59, 30, 23) and TopCompetitionCache._count > 0 and TopCompetitionCache._myrank ~= 1 then
            if TopCompetitionCache.rank >= g_tab("TAB_GlobleValue", 10258, 'Value') and g_server_time <= g_getAppointTimestamp(0, 30, 23) then
                return true
            end
        end
       
        if TopCompetitionCache.reddotChampFinalPreRecords() then
            return true
        end
        if TopCompetitionCache.reddotChampFinalPreAchi() then
            return true
        end
    end
     if TopCompetitionCache.reddotChampFinalPreThumb() then
            return true
        end
end

function TopCompetitionCache.reddotChampFinalPreThumb()
     if TopCompetitionCache.RankRecord and #TopCompetitionCache.RankRecord > 0 then
        for i,v in ipairs(TopCompetitionCache.RankRecord) do
            if not g_isFinishByIndex(TopCompetitionCache.thumbsmark, v.rank) then
                return true
            end
        end
    end
end

function TopCompetitionCache.reddotChampFinalPreRecords()
     if TopCompetitionCache._redpot == 1 then
        return true
    end
end

function TopCompetitionCache.reddotChampFinalPreAchi()
    for i,v in ipairs(g_tabSrc('TAB_StagePreliminaryAch')) do
         if v.Type == 1 then
            if not g_isFinishByIndex(TopCompetitionCache.winmark, v.Pos) and TopCompetitionCache.winnum >= v.Param then
               return true
            end
        else
             if not g_isFinishByIndex(TopCompetitionCache.rankingmark, v.Pos) and TopCompetitionCache.maxrank > 0 and TopCompetitionCache.maxrank <= v.Param then
                return true
            end
        end
    end
end

function TopCompetitionCache.changeRed()
    local time = g_FormatUnixTime2Date(g_server_time)
    local minute = time.hour * 3600 + time.minute * 60 + time.second * 60
    if TopCompetitionCache.count and TopCompetitionCache.count > 0 and minute < 24 * 3600 - 30 * 60 then
        return true
    end
end

function TopCompetitionCache.btnRedPot()
    local award = nil
    if TopCompetitionCache.scoremark and TopCompetitionCache.currank then
        for i,v in ipairs(g_tabSrc("TAB_Stage")) do
            -- printLog("++++++++++++++++++++------******")
            -- printLog(TopCompetitionCache.scoremark)
            if not g_isFinishByIndex(TopCompetitionCache.scoremark,i) and v.id <= TopCompetitionCache.currank and v.FirstReward ~= 0 then
                award = v
                break
            end    
        end
    end

    if award then
        return true
    end
end

function TopCompetitionCache.challengeRedPot()
    if TopCompetitionCache.redpot == 1 then
        return true
    end

end


function TopCompetitionCache.vipCount(param,_type)
    for i,v in ipairs(g_tabSrc("TAB_Vip")) do
        if v.VIPType == _type and param == v.param  then
            return v.u_Configure[1]
        end
    end
end
function TopCompetitionCache.getRankData()
    return g_tab("TAB_Stage",TopCompetitionCache.rank)
end
function TopCompetitionCache.shopReddot()
    -- 每周五上线红点
    local isShow = true
    local reddotalive = GameUserDefault.getString('UISupremeFight'..'_'..'Button_shop'..''..'_'..g_player.id)  -- 每次上线，点进界面一次后消失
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
return TopCompetitionCache