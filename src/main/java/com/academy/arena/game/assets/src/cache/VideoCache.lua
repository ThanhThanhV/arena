local VideoCache = {}
VideoCache.info = {}
VideoCache.collect = {}
VideoCache.myVideo = {}
VideoCache.praise = 0
VideoCache.collectTimes = 0


function VideoCache.initData(reader)
    VideoCache.info[reader.fighttype] = {}
   VideoCache.CollectVideo = {}
   VideoCache.CollectVideoFight = {}
    if not reader.fighttype then
        return 
    end
    VideoCache.praise = reader.praisenum or 0

    for i,v in ipairs(reader.recordlist) do
        local data = {}
        data.id = v.id
        data.fighttype = v.fighttype
        data.battleid = v.battleid
        data.result = v.result
        data.play = v.play
        data.forward = v.forward
        data.praise = v.praise
        data.maxround = v.maxround
        data.round = v.round
        data.instance = v.instance
        data.node = {}

        for i,v in ipairs(v.note) do
            local notes = {}
            notes.id        = v.id      
            notes.configid  = v.configid    
            notes.hurt      = v.hurt        
            notes.cure      = v.cure        
            notes.star      = v.star        
            notes.advancelv = v.advancelv
            notes.position  = v.position    
            notes.lv        = v.lv  
            notes.skinid    = v.skinid  
            notes.atk       = v.atk  
            table.insert(data.node,notes)
        end
        data.atk = {}
        VideoCache.initPlayer(v.ack,data.atk)
        data.def = {}
        VideoCache.initPlayer(v.def,data.def)

        data.param = {}
        for i,v in ipairs(v.param) do
            
        end
        data.praised = v.praised
        data.collection = v.collection
        data.create_time = v.create_time

        table.insert( VideoCache.info[reader.fighttype],data)

    end
        VideoCache.CollectVideo = GameUserDefault.getLocalData(g_serverid.."_"..g_player.id.."_".."collectVideoFight")
        for i,v in ipairs(VideoCache.CollectVideo) do
            local list = GameUserDefault.getLocalData(g_serverid.."_"..g_player.id.."_".."collectVideoReader"..v.battleid)
            table.insert(VideoCache.CollectVideoFight,list)
        end
end

function VideoCache.initPlayer(reader,datas)
    datas.id = reader.id
    datas.name = reader.name
    if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
        datas.name = g_name_decode(reader.name)
    end 
    datas.headid = reader.headid
    datas.headframe = reader.headframe
    datas.title = reader.title
    datas.modelid = reader.modelid
    datas.power = reader.power
    datas.lv = reader.lv
    datas.formationid = reader.formationid
    datas.rank = reader.rank
    datas.serverid = reader.serverid
    datas.server_flag = reader.server_flag
    datas.hero = {}
    for i,v in ipairs(reader.herolist) do
        table.insert( datas.hero, HeroCache.copyReaderData(v))
    end
    if reader.reliefer and reader.reliefer.configid > 0 then
        datas.reliefer = HeroCache.copyReaderData(reader.reliefer)
    end
    
    datas.item = {}
    for i,v in ipairs(reader.itemlist) do
        local data = {}
        data.id             = v.id          
        data.configid       = v.configid    
        data.count          = v.count       
        data.heroid         = v.heroid      
        data.prop           = {}
        if v.score then
            data.score = v.score
        end
        for k,m in ipairs(v.prop) do
            local tempData = {}
            tempData.id = m.id
            tempData.value = m.value
            table.insert(data.prop,tempData)
        end
        data.skill          = {}
        for k,m in ipairs(v.skill) do
            table.insert(data.skill,m)
        end
        data.ready_prop     = {}
        for k,m in ipairs(v.ready_prop) do
            local tempData = {}
            tempData.id = m.id
            tempData.value = m.value
            table.insert(data.ready_prop,tempData)
        end
        data.ready_skill    = {}
        for k,m in ipairs(v.ready_skill) do
            table.insert(data.ready_skill,m)
        end
        table.insert( datas.item, data )
    end
    datas.totem = {}
    if reader.totem then
        for i,v in ipairs(reader.totem) do
            local data = {}
            data.configid = v.configid
            data.lv = v.lv
            data.grade = v.grade
            data.heroid = v.heroid
            table.insert( datas.totem, data )
        end
    end
    datas.line = {}
    datas.line.index = reader.lineup.index
    datas.line.lineuptype = reader.lineup.lineuptype
    datas.line.formationid = reader.lineup.formationid
    datas.line.weaponid = reader.lineup.weaponid
    datas.line.relieferid = reader.lineup.relieferid
    datas.line.heroid = {}
    for k,m in ipairs(reader.lineup.heroid) do
        table.insert(datas.line.heroid,m)
    end
    datas.artifact = {}
    for i,v in ipairs(reader.artifact) do
        local data = {}
        data.configid  = v.configid --配置id
        data.exp       = v.exp      --经验
        data.lv        = v.lv       --等级
        data.skilllv   = v.skilllv  --技能等级
        data.refinelv  = v.refinelv --静炼等级
        data.sealcount = v.sealcount --封印数量

        table.insert(datas.artifact, data)
        
    end
    datas.exclusive = {}
    if reader.exclusives then
        for i,v in ipairs(reader.exclusives) do
            local trick = {}
            trick.id = v.id
            trick.configid = v.configid
            trick.heroid = v.heroid
            trick.level = v.level
            trick.grade = v.grade
            table.insert(datas.exclusive, trick)
        end
    end
end

function VideoCache.initCollectData( reader )

    VideoCache.collect = {}

    for i,v in ipairs(reader.recordlist) do
        local data = {}
        data.id = v.id
        data.fighttype = v.fighttype
        data.battleid = v.battleid
        data.result = v.result
        data.play = v.play
        data.forward = v.forward
        data.praise = v.praise
        data.maxround = v.maxround
        data.round = v.round
        data.instance = v.instance
        data.node = {}
        -- data.node = v.node
        -- for i,v in ipairs(v.node) do
        for i,v in ipairs(v.note) do
            local notes = {}
            notes.id        = v.id      
            notes.configid  = v.configid    
            notes.hurt      = v.hurt        
            notes.cure      = v.cure        
            notes.star      = v.star        
            notes.advancelv = v.advancelv
            notes.position  = v.position    
            notes.lv        = v.lv  
            notes.skinid    = v.skinid  
            notes.atk        = v.atk  
            table.insert(data.node,notes)
        end
        data.atk = {}
        VideoCache.initPlayer(v.ack,data.atk)
        data.def = {}
        VideoCache.initPlayer(v.def,data.def)

        data.param = {}
        for i,v in ipairs(v.param) do
            
        end
        data.praised = v.praised
        data.collection = v.collection
        data.create_time = v.create_time

        table.insert( VideoCache.collect,data)
        VideoCache.collect = VideoCache.CollectVideo 
    end
    VideoCache.collectTimes = #VideoCache.collect
end

function VideoCache.myVideoData(reader)
    VideoCache.myVideo = {}
    if not reader.recordlist then
        return 
    end
    for i,v in ipairs(reader.recordlist) do
        local data = {}
        data.id = v.id
        data.fighttype = v.fighttype
        data.battleid = v.battleid
        data.result = v.result
        data.play = v.play
        data.forward = v.forward
        data.praise = v.praise
        data.maxround = v.maxround
        data.round = v.round
        data.instance = v.instance
        data.node = {}
    
        for i,v in ipairs(v.note) do
            local notes = {}
            notes.id        = v.id      
            notes.configid  = v.configid    
            notes.hurt      = v.hurt        
            notes.cure      = v.cure        
            notes.star      = v.star        
            notes.advancelv = v.advancelv
            notes.position  = v.position    
            notes.lv        = v.lv  
            notes.skinid        = v.skinid  
            notes.atk        = v.atk  
            table.insert(data.node,notes)
        end
        -- end
        data.atk = {}
        VideoCache.initPlayer(v.ack,data.atk)
        data.def = {}
        VideoCache.initPlayer(v.def,data.def)

        data.param = {}
        for i,v in ipairs(v.param) do
            
        end
        data.praised = v.praised
        data.collection = v.collection
        data.create_time = v.create_time

        table.insert( VideoCache.myVideo,data)

    end
end


function VideoCache.updateData(reader)
    for i,v in ipairs(VideoCache.collect) do
        if v.id == reader.id then
            table.removebyvalue(VideoCache.collect,v)
            break
        end
    end



end

function VideoCache.onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_WARREPORT_LIST_RESP then
        if reader.returncode == 0 then
            VideoCache.initData(reader)
        end
    elseif msgId == msg_pb.MSGID_WARREPORT_COLLECTION_RESP then
        if  reader.returncode ==   0 then
            VideoCache.updateData(reader)
        end   
    elseif msgId == msg_pb.MSGID_WARREPORT_PRAISE_RESP then
        if reader.returncode == 0 then
            VideoCache.praise = VideoCache.praise + 1
            for i,v in ipairs(VideoCache.info) do
                if v.id == reader.id then
                    v.praised = 1
                end
            end
        end
    elseif msgId == msg_pb.MSGID_WARREPORT_COLLECTION_LIST_RESP then
        if  reader.returncode ==   0 then
            -- printLog(reader)
            VideoCache.initCollectData(reader)
        end  
    elseif msgId == msg_pb.MSGID_WARREPORT_PERSONAL_RECORD_RESP then 
        if reader.returncode == 0 then
            -- printLog(reader)
            VideoCache.myVideoData(reader)
        end
    end
end

return VideoCache