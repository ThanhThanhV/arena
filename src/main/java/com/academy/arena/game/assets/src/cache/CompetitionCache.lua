local CompetitionCache = {}

CompetitionCache.info = {}
CompetitionCache.rank = {}
CompetitionCache.def_line = {}
CompetitionCache.atk_line = {}
CompetitionCache.fightRank = 0
CompetitionCache.fightOldRank = 0
CompetitionCache.score = 0
CompetitionCache.oldScore = 0
function CompetitionCache.initData(reader)

    print("=============================")
    -- printLog(reader)
    print("=============================")
    -- CompetitionCache.count = g_tab("TAB_Vip",320,"u_Configure")[1]
    -- CompetitionCache.canBuyCount = g_tab("TAB_Vip",321,"u_Configure")[1]
    -- CompetitionCache.starttime      = reader.starttime
    -- CompetitionCache.endtime        = reader.endtime
    CompetitionCache.score          = reader.score
    CompetitionCache.daytaskmark    = reader.daytaskmark
    CompetitionCache.scoremark      = reader.scoremark
    CompetitionCache.fightcount     = reader.fightcount
    CompetitionCache.wincount       = reader.wincount
    CompetitionCache.matching       = reader.matching
    CompetitionCache.failCount      = reader.failcount
    CompetitionCache.redspot        = reader.redspot
    CompetitionCache.scoreInfo      = {}
    CompetitionCache.tasklist       = {}
    CompetitionCache.sinfo          = {}
    for i,v in ipairs(reader.scorelist) do
        local data = {}
        data.rank = v.rank
        data.num = v.num
        table.insert( CompetitionCache.scoreInfo,data)
    end
    table.sort( CompetitionCache.scoreInfo,function(a,b)
        return a.rank <b.rank
    end )
    for i,v in ipairs(reader.tasklist) do
        local data = {}
        data.pos = v.pos
        data.count = v.count
        data.des = v.des
        data.rewardid = v.rewardid
        data.tasktype = v.tasktype
        data.award = {}
        for k,p in ipairs(v.reward) do
            local a = {}
            a.configid = p.configid
            a.count = p.count
            table.insert( data.award, a )
        end
        
        table.insert( CompetitionCache.tasklist,data)
    end
  
    CompetitionCache.starttime = reader.sinfo.starttime
    CompetitionCache.endimte = reader.sinfo.endimte

    CompetitionCache.sinfo.outside = reader.sinfo.outside
    CompetitionCache.sinfo.inside = reader.sinfo.inside
    CompetitionCache.sinfo.activityname = reader.sinfo.activityname
    CompetitionCache.sinfo.status = reader.sinfo.status
    CompetitionCache.sinfo.picture = reader.sinfo.picture
    CompetitionCache.sinfo.delayday = reader.sinfo.delayday
    CompetitionCache.sinfo.activityid = reader.sinfo.activityid
    CompetitionCache.sinfo.des = reader.sinfo.des
    CompetitionCache.sinfo.gmid = reader.sinfo.gmid

    if reader.rival then
        CompetitionCache.RivalInfo = {}
        CompetitionCache.RivalInfo.info = {}
        CompetitionCache.RivalInfo.info.score = reader.rival.info.score
        CompetitionCache.RivalInfo.info.serverid = reader.rival.info.serverid
        CompetitionCache.RivalInfo.info.servername = reader.rival.info.servername
        CompetitionCache.RivalInfo.info.instance = reader.rival.info.instance
        CompetitionCache.RivalInfo.info.servernick = reader.rival.info.servernick
        CompetitionCache.RivalInfo.info.actor = CompetitionCache.initActor(reader.rival.info.actor)
        CompetitionCache.RivalInfo.lineup = {}
        for i,v in ipairs(reader.rival.lines) do
            local line = {}
            line.formationid = v.formationid
            line.reliefer = v.reliefer
            line.index = v.index
            line.artifactid = v.artifactid
            line.power = v.power
            line.heros = {}
            for i_,v_ in ipairs(v.heroid) do
                table.insert( line.heros,v_ )
            end
            table.insert( CompetitionCache.RivalInfo.lineup, line )
        end

        CompetitionCache.matchTime = reader.matchtime
        CompetitionCache.resetcount = reader.resetcount
    end
    


    NetWorkManager.sendMsg(msg_pb.MSGID_COMPETITION_SAVELIST_REQ)
    PushManager.push()

end

function CompetitionCache.getScoreReward( reader )
    CompetitionCache.rank       = reader.rank
    -- CompetitionCache.scoremark  =  reader.scoremark
end

function CompetitionCache.initRank(reader)
    CompetitionCache.myScoreInfo = {}
    CompetitionCache.myScoreInfo.rank   = reader.info.rank
    CompetitionCache.myScoreInfo.num    = reader.info.num
    for i, v in ipairs(CompetitionCache.scoreInfo) do
        if v.rank == reader.info.rank  then
            v.num = reader.info.num
            break
        end
    end
    CompetitionCache.rankList = {}
    for i,v in ipairs(reader.ranklist) do
        local data = {}
        data.rank = v.rank
        data.score = v.score
        data.serverid = v.serverid
        data.servername = v.servername
        data.instance = v.instance
        data.actor = CompetitionCache.initActor(v.actor)
        table.insert(CompetitionCache.rankList,data)
    end

end

function CompetitionCache.initMatch(reader)
    -- printLog(reader)
    CompetitionCache.resetcount = reader.resetcount
    CompetitionCache.matchTime = reader.matchtime
    CompetitionCache.RivalInfo = {}
    CompetitionCache.RivalInfo.info = {}
    CompetitionCache.RivalInfo.info.score = reader.rival.info.score
    CompetitionCache.RivalInfo.info.serverid = reader.rival.info.serverid
    CompetitionCache.RivalInfo.info.servername = reader.rival.info.servername
    CompetitionCache.RivalInfo.info.instance = reader.rival.info.instance
    CompetitionCache.RivalInfo.info.actor = CompetitionCache.initActor(reader.rival.info.actor)
    CompetitionCache.RivalInfo.lineup = {}
    for i,v in ipairs(reader.rival.lines) do
        local line = {}
        line.formationid = v.formationid
        line.reliefer = v.reliefer
        line.index = v.index
        line.artifactid = v.artifactid
        line.power = v.power
        line.heros = {}
        for i_,v_ in ipairs(v.heroid) do
            table.insert( line.heros,v_ )
        end
        table.insert( CompetitionCache.RivalInfo.lineup, line )
    end
end

function CompetitionCache.getMyRank( score)
    local score = score or CompetitionCache.score
    for i,v in ipairs(g_tabSrc("TAB_NationalArena")) do
        if  v.u_RankLv[1] <= score and score <= v.u_RankLv[2] then
            return v.id
        end 
    end
    return #g_tabSrc("TAB_NationalArena")
end

-- function CompetitionCache.saveLine(reader)
--     CompetitionCache.lines = {}
--     for i,v in ipairs(reader.lines) do
--         local data = {}
--         data.heroid = {}
--         for k,p in ipairs(v.heroid) do
--             table.insert( data.heroid, p )
--         end
--         data.formationid = v.formationid
--         data.reliefer = v.reliefer
--         data.index = v.index
        
--         table.insert( CompetitionCache.lines, data )
--     end
-- end



function CompetitionCache.initHero( data )
    local heroInfo = {}
    heroInfo.heroid = data.heroid
    heroInfo.heroid = data.herolv
    heroInfo.heroid = data.herostar
    heroInfo.heroid = data.herobreak

    return heroInfo
end

function CompetitionCache.initActor(data)
    local actor = {}
    actor.playerid      = data.playerid
    actor.name          = data.name
    if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
        actor.name = g_name_decode(data.name)
    end
    actor.lv            = data.lv
    actor.power         = data.power
    actor.headid        = data.headid
    actor.frameid       = data.frameid
    actor.modelid       = data.modelid
    actor.title         = data.title
    
    return actor
end

function CompetitionCache.warrecord(reader)
    CompetitionCache.fightlog = {}
    CompetitionCache.groudFightlog = {}
    local recordlog = {}
    local recordstage = {}
    for i,v in ipairs(reader.fightlog) do
        local data = {}
        data.id = v.id
        data.teamid         = v.id
        data.group          = v.group
        -- print(data.group)
        -- print("==============================666666666")
        data.battleid       = v.battleid
        data.result         = v.result
        data.play           = v.play
        data.forward        = v.forward
        data.praise         = v.praise
        data.maxround       = v.maxround
        data.round          = v.round
        data.instance       = v.instance
        data.create_time    = v.create_time
             
        data.ack            = CompetitionCache.initPlayerData(v.ack)
        data.def            = CompetitionCache.initPlayerData(v.def)
        data.node           = v.note
        -- for k,p in ipairs(v.note) do
        --     local notes = {}
        --     notes.id		= p.id		
        --     notes.configid	= p.configid	
        --     notes.hurt		= p.hurt		
        --     notes.cure		= p.cure		
        --     notes.star		= p.star		
        --     notes.advancelv	= p.advancelv
        --     notes.position	= p.position	
        --     notes.lv		= p.lv	
        --     notes.wtype		= p.wtype	
        --     notes.skinid	= p.skinid	
        --     table.insert(data.node,notes)
        -- end
        CompetitionCache.groudFightlog[data.group] = CompetitionCache.groudFightlog[data.group] or {}
        CompetitionCache.groudFightlog[data.group].act_power = CompetitionCache.groudFightlog[data.group].act_power or 0
        CompetitionCache.groudFightlog[data.group].act_power = CompetitionCache.groudFightlog[data.group].act_power + data.ack.power
        CompetitionCache.groudFightlog[data.group].def_power = CompetitionCache.groudFightlog[data.group].def_power or 0
        CompetitionCache.groudFightlog[data.group].def_power = CompetitionCache.groudFightlog[data.group].def_power + data.def.power
        table.insert( CompetitionCache.groudFightlog[data.group],data )
        if data.ack.rank ~= 0 then
            table.insert( CompetitionCache.fightlog,data )
        end
        
    end
    for i,v in ipairs( CompetitionCache.fightlog) do
        v.act_power = CompetitionCache.groudFightlog[v.group].act_power
        v.def_power = CompetitionCache.groudFightlog[v.group].def_power
    end

end

function CompetitionCache.initPlayerData(data)
    local playerData = {}
    playerData.id               = data.id
    playerData.name             = data.name
    if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
        playerData.name = g_name_decode(data.name)
    end
    playerData.headid           = data.headid
    playerData.headframe        = data.headframe
    playerData.title            = data.title
    playerData.modelid          = data.modelid
    playerData.modelid          = data.modelid
    playerData.power            = data.power
    playerData.lv               = data.lv
    playerData.formationid      = data.formationid
    playerData.instance         = data.instance
    playerData.herolist         = data.herolist
    playerData.itemlist         = data.itemlist
    playerData.reliefer         = data.reliefer
    -- printLog(data.reliefer)
    -- print("------------------------------------")
    -- playerData.artifact         = data.artifact
    -- playerData.lineup           = data.lineup
    -- playerData.reliefer         = data.reliefer
    playerData.rank             = data.rank
    playerData.oldrank          = data.oldrank
    playerData.score            = data.score
    playerData.oldscore         = data.oldscore
    playerData.serverid         = data.serverid
    playerData.servernick       = data.servernick
    
    playerData.line = {}
    
    playerData.line.index = data.lineup.index
    playerData.line.lineuptype = data.lineup.lineuptype
    playerData.line.formationid = data.lineup.formationid
    playerData.line.weaponid = data.lineup.weaponid
    playerData.line.heartenid = data.lineup.heartenid
    playerData.line.relieferid = data.lineup.relieferid
    playerData.line.heroid = {}
    for k,m in ipairs(data.lineup.heroid) do
        table.insert(playerData.line.heroid,m)
    end
    playerData.artifact = {}
    
    playerData.artifact.configid  = data.artifact.configid --配置id
    playerData.artifact.exp       = data.artifact.exp      --经验
    playerData.artifact.lv        = data.artifact.lv 		--等级
    playerData.artifact.skilllv   = data.artifact.skilllv 	--技能等级
    playerData.artifact.refinelv  = data.artifact.refinelv --静炼等级
    playerData.artifact.sealcount = data.artifact.sealcount --封印数量

        
    return playerData
    
end

function CompetitionCache.initMyTeam(reader)
    -- printLog(reader)
    -- CompetitionCache.def_line = {}
    local rank = CompetitionCache.getMyRank()
    local lines = CompetitionCache.atk_line[reader.lines.index] or {}
    lines.index = reader.lines.index
    lines.lineuptype = reader.lines.linetype
    lines.formationid = reader.lines.formationid
    lines.weaponid = reader.lines.artifactid
    lines.heartenid = 0
    lines.power = reader.lines.power
    if reader.lines.reliefer > 0 then
        lines.relieferid = reader.lines.reliefer * 10000 + rank
    else
        lines.relieferid = 0
    end
    lines.heroid = {0,0,0,0,0,0,0,0,0}
    for k,m in ipairs(reader.lines.heroid) do
        if m > 0 then
            lines.heroid[k] = m * 10000 + rank
        end
    end
    if reader.lines.linetype == 0 then
        CompetitionCache.def_line[reader.lines.index + 1] = lines
        -- table.insert(CompetitionCache.def_line, lines)
    else
        CompetitionCache.atk_line[reader.lines.index + 1] = lines
    end
    g_player.lineups[18] = CompetitionCache.def_line
end

function CompetitionCache.onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_COMPETITION_INFO_RESP then
        if reader.returncode == 0 then
            CompetitionCache.initData(reader)
        end
    elseif msgId == msg_pb.MSGID_COMPETITION_GETSCOREREWARD_RESP then
        if reader.returncode  == 0 then
            CompetitionCache.getScoreReward( reader )
        end
    elseif msgId == msg_pb.MSGID_COMPETITION_GETTASKREWARD_RESP then
        if reader.returncode  == 0 then
            CompetitionCache.daytaskmark  =  reader.daytaskmark
        end
    elseif msgId == msg_pb.MSGID_COMPETITION_RANK_RESP then
        if reader.returncode  == 0 then
            CompetitionCache.initRank(reader)
        end    
    elseif msgId == msg_pb.MSGID_COMPETITION_MATCHING_RESP  then
        if  reader.returncode == 0 then
            -- printLog(reader)
            CompetitionCache.initMatch(reader)
        end   
    elseif msgId == msg_pb.MSGID_COMPETITION_SAVELINE_RESP then    
        if  reader.returncode == 0 then
            CompetitionCache.initMyTeam(reader)
        end
    elseif msgId == msg_pb.MSGID_COMPETITION_SAVELIST_RESP then
        if  reader.returncode == 0 then
            -- print('-==========-----------------_+-=-=-=-+_+_+-=----------=-=-----------------------=-=----------------------=-=-===============-=----')
            
            -- for i,v in ipairs(reader.lines) do
            --     if v.linetype == 0 then
            --         CompetitionCache.def_line[v.index] = CompetitionCache.def_line[v.index] or {}
            --         CompetitionCache.def_line[v.index].linetype = v.linetype
            --         CompetitionCache.def_line[v.index].artifactid = v.artifactid
            --         CompetitionCache.def_line[v.index].reliefer = v.reliefer
            --         CompetitionCache.def_line[v.index].index = v.index
            --         CompetitionCache.def_line[v.index].formationid = v.formationid
            --         CompetitionCache.def_line[v.index].heroid = {}
            --         for k,p in ipairs(v.heroid) do
            --             CompetitionCache.def_line[v.index].heroid[k] = p
            --         end
            --     else
            --         CompetitionCache.atk_line[v.index] = CompetitionCache.atk_line[v.index] or {}
            --         CompetitionCache.atk_line[v.index].linetype = v.linetype
            --         CompetitionCache.atk_line[v.index].artifactid = v.artifactid
            --         CompetitionCache.atk_line[v.index].reliefer = v.reliefer
            --         CompetitionCache.atk_line[v.index].index = v.index
            --         CompetitionCache.atk_line[v.index].formationid = v.formationid
            --         CompetitionCache.atk_line[v.index].heroid = {}
            --         for k,p in ipairs(v.heroid) do
            --             CompetitionCache.atk_line[v.index].heroid[k] = p
            --         end 
            --     end
                
            -- end
            -- dump(#reader.lines)
            CompetitionCache.def_line = {}
            CompetitionCache.atk_line = {}
            local rank = CompetitionCache.getMyRank()
            -- if #reader.lines == 0 then
            --     local reader2 = competition_pb.MSG_COMPETITION_SAVELINE_REQ()
            --     local heroNum = 1
            --     local heros = {}
            --     for i,v in ipairs(g_tabSrc("TAB_NationalHero")) do
            --         if heroNum <= 5 and v.Rank == 1 and v.HeroStar == 5 then
            --             heroNum = heroNum + 1
            --             table.insert( heros, v.Heroid)
            --         end
            --         if heroNum == 6 and v.Rank == 1 and v.HeroStar == 5 then
            --             heroNum = heroNum + 1
            --             reader2.lines.reliefer = v.Heroid
            --             break
            --         end
            --     end

            --     local lines = {}
            --     lines.index = 0
            --     lines.lineuptype = 0
            --     lines.formationid = 1
            --     lines.weaponid = 1
            --     lines.heartenid = 0
            --     lines.relieferid = reader2.lines.reliefer * 10000 + rank
            --     lines.heroid = {}
                
            --     local index = 0
            --     for i=1,9 do
            --         if i == 2 or i == 4 or i == 6 or i == 7 or i == 9 then
            --             index = index + 1
            --             reader2.lines.heroid:append(heros[index])
            --             lines.heroid[i] = heros[index] * 10000 + rank
            --         else
            --             reader2.lines.heroid:append(0)
            --             lines.heroid[i] = 0
            --         end
            --     end
            --     table.insert(CompetitionCache.def_line, lines)
                
            --     reader2.lines.index = 1
            --     reader2.lines.artifactid = 1
            --     reader2.lines.linetype = 0
            --     reader2.lines.formationid = 1
            --     NetWorkManager.sendMsg(msg_pb.MSGID_COMPETITION_SAVELINE_REQ,reader2)
            -- end
            for i,v in ipairs(reader.lines) do
                local lines = {}
                lines.index = v.index
                lines.lineuptype = v.linetype
                lines.formationid = v.formationid
                lines.weaponid = v.artifactid
                lines.heartenid = 0
                lines.power = v.power
                if v.reliefer > 0 then
                    lines.relieferid = v.reliefer * 10000 + rank
                else
                    lines.relieferid = 0
                end
                lines.heroid = {0,0,0,0,0,0,0,0,0}
                for k,m in ipairs(v.heroid) do
                    if m > 0 then
                        lines.heroid[k] = m * 10000 + rank
                    end
                end
                if v.linetype == 0 then
                    table.insert(CompetitionCache.def_line, lines)
                else
                    table.insert(CompetitionCache.atk_line, lines)
                end
            end
            for i=#CompetitionCache.def_line + 1,3 do
                local lines = {}
                lines.index = i - 1
                lines.lineuptype = 0
                lines.formationid = 1
                lines.weaponid = 0
                lines.heartenid = 0
                lines.relieferid = 0
                lines.heroid = {0,0,0,0,0,0,0,0,0}
                table.insert(CompetitionCache.def_line, lines)
            end
            for i=#CompetitionCache.atk_line + 1,3 do
                local lines = {}
                lines.index = i - 1
                lines.lineuptype = 1
                lines.formationid = 1
                lines.weaponid = 0
                lines.heartenid = 0
                lines.relieferid = 0
                lines.heroid = {0,0,0,0,0,0,0,0,0}
                table.insert(CompetitionCache.atk_line, lines)
            end
            g_player.lineups[18] = CompetitionCache.def_line
        end
    elseif msgId == msg_pb.MSGID_COMPETITION_WARRECORD_RESP then     
        if reader.returncode == 0 then
            CompetitionCache.redspot = 0
            CompetitionCache.warrecord(reader)
        end
    elseif msgId == msg_pb.MSGID_PLAYER_VIPCOUNT_RESP then
        if reader.returncode == 0 then
            for i,v in ipairs(reader.countlist) do
                if v.viptype == 30021 then
                    CompetitionCache.buyCount = v.count
                    CompetitionCache.canBuyCount = g_getVipCount(30021) - v.count
                end
                if v.viptype == 30020 then
                    CompetitionCache.count = g_getVipCount(30020) - v.count
                end
            end
        end  
    elseif msgId == msg_pb.MSGID_PLAYER_VIPCOUNT_UPDATE_RESP then    
        if reader.returncode == 0 then
            -- printLog(reader)
            -- for i,v in ipairs(reader.count) do
                if reader.count.viptype == 30021 then
                    CompetitionCache.buyCount = reader.count.count
                    CompetitionCache.canBuyCount = g_getVipCount(30021) - reader.count.count
                end
                if reader.count.viptype == 30020 then
                    CompetitionCache.count = g_getVipCount(30020) - reader.count.count
                end
            -- end
        end  
    elseif msgId == msg_pb.MSGID_COMPETITION_HERO_RESP then
        if reader.returncode == 0 then
            -- printLog(reader)
            CompetitionCache.initHero( reader )
        end  
    elseif msgId == msg_pb.MSGID_COMPETITION_PERCENTAGE_RESP then    
        if reader.returncode == 0 then
            CompetitionCache.percentage = reader.percentage
        end 
        
    elseif msgId == msg_pb.MSGID_COMPETITION_CHALLENGE_RESP then
        if  reader.returncode then 
            CompetitionCache.fightRank = reader.rank
            CompetitionCache.fightOldRank = reader.oldrank
            CompetitionCache.score = reader.score
            CompetitionCache.oldScore = reader.oldscore
            CompetitionCache.battleScore = reader.score
            print('挑战积分 CompetitionCache.battleScore', CompetitionCache.battleScore)
            CompetitionCache.battleOldscore = reader.oldscore
            print('挑战积分 CompetitionCache.battleOldscore', CompetitionCache.battleOldscore)
            CompetitionCache.fightcount = reader.fightcount
            CompetitionCache.wincount = reader.wincount
            CompetitionCache.failCount = reader.failcount
            CompetitionCache.battleids = reader.battleids
            CompetitionCache.result = reader.result
            CompetitionCache.battleData = UILine:getBattleData({data = reader.data[1]})
            print('战斗结果 CompetitionCache.battleData.returncode', CompetitionCache.battleData.returncode)
            CompetitionCache.initAgain()
            CompetitionCache.scoreInfo = {}
            for i,v in ipairs(reader.scorelist) do
                local data = {}
                data.rank = v.rank
                data.num = v.num
                table.insert( CompetitionCache.scoreInfo,data)
            end
            table.sort( CompetitionCache.scoreInfo,function(a,b)
                return a.rank <b.rank
            end )
        end     
    elseif msgId == msg_pb.MSGID_COMPETITION_SCORECHANGE_RESP then     
        if  reader.returncode then 
            CompetitionCache.fightRank = reader.rank
            CompetitionCache.fightOldRank = reader.oldrank
            CompetitionCache.score = reader.score
            CompetitionCache.oldScore = reader.oldscore
            CompetitionCache.redspot = 1
            CompetitionCache.initAgain()
            CompetitionCache.scoreInfo = {}
            for i,v in ipairs(reader.scorelist) do
                local data = {}
                data.rank = v.rank
                data.num = v.num
                table.insert( CompetitionCache.scoreInfo,data)
            end
            table.sort( CompetitionCache.scoreInfo,function(a,b)
                return a.rank <b.rank
            end )
        end   
    elseif msgId == msg_pb.MSGID_COMPETITION_UPDATESCOREMARK_RESP then
        if    reader.returncode == 0 then
            CompetitionCache.scoremark = reader.scoremark
        end        
    end    
end

function CompetitionCache.initHero( reader )
    local v = reader.hero
    local data = {}
	data.id 			= v.id 			
	data.configid 		= v.configid 	
	data.lv 			= v.lv 			
	data.fight 			= v.fight 			
	data.star 			= v.star 			
	data.breaklv		= v.breaklv		
	data.skinid			= v.skinid		
	data.lock			= v.lock
	data.rune_hole		= {}
	data.equip_hole		= {}
	data.fixed_skill	= {}
	data.learn_skill	= {}
	data.attribute      = {}
	data.soul_hole		= {}
	data.treasure_hole  = {}
	if v.soul_hole then
		for k,m in ipairs(v.soul_hole) do
			table.insert( data.soul_hole,m)
		end
	end
    if v.treasure_hole then
        for k,m in ipairs(v.treasure_hole) do
            table.insert(data.treasure_hole,m)
        end
    end
	
	if v.rune_hole then
		for k,m in ipairs(v.rune_hole) do
			table.insert(data.rune_hole,m)
		end
	end
	if v.equip_hole then
		for k,m in ipairs(v.equip_hole) do
			table.insert(data.equip_hole,m)
		end
	end
	if v.fixed_skill then
		for k,m in ipairs(v.fixed_skill) do
			local tempData = {}
			tempData.unlock = m.unlock
			tempData.lv = m.lv
			table.insert(data.fixed_skill,tempData)
		end
	end
	if v.learn_skill then
		for k,m in ipairs(v.learn_skill) do
			table.insert(data.learn_skill,m)
		end
	end
	if v.attribute then
		for k,m in ipairs(v.attribute) do
			local tempData = {}
			tempData.id    = m.id
			tempData.value = m.value
			table.insert(data.attribute,tempData)
		end
	end

    CompetitionCache.lookHeroData = data
end

function CompetitionCache.getActAllHeroTimes( ... )
   return CompetitionCache.endimte
end

function CompetitionCache.getActAllHeroOutView( ... )
    if CompetitionCache.endimte and CompetitionCache.sinfo and CompetitionCache.sinfo.delayday then
        local outview = CompetitionCache.endimte + CompetitionCache.sinfo.delayday * 24 * 3600 < g_server_time
        if outview and ActivityCache.datacaches[CompetitionCache.sinfo.gmid] then
            local status = ActivityCache.datacaches[CompetitionCache.sinfo.gmid].sinfo.status
            if outview then
                ActivityCache.datacaches[CompetitionCache.sinfo.gmid].sinfo.status = 2
            end
            return outview and status ~= 2
        end
    end
end

function CompetitionCache.getHero( heroid,score )
    for i,v in ipairs(g_tab("TAB_NationalHero")) do
        if v.Heroid == heroid and CompetitionCache.getMyRank(score) == v.Rank then
            local data = {}
            data.configid = v.Heroid
            data.star = v.HeroStar
            data.lv = v.HeroLv
            data.breaklv = v.HeroBreak
            return data
        end
    end
end

function CompetitionCache.changeRed()
    if CompetitionCache.endimte and g_server_time > CompetitionCache.endimte  then
        return
    end
    if CompetitionCache.redspot == 1 then
        return true
    end
end

function CompetitionCache.initAgain( ... )
    local id = CompetitionCache.getMyRank(CompetitionCache.score)
    local oldId = CompetitionCache.getMyRank(CompetitionCache.oldScore)
    local data = g_tab("TAB_NationalArena",id)
    local oldData = g_tab("TAB_NationalArena",oldId)
    if id ~= oldId then
        NetWorkManager.sendMsg(msg_pb.MSGID_COMPETITION_INFO_REQ)
    end   
end

return CompetitionCache