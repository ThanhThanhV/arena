local  ExclusiveCache = {}
ExclusiveCache.info = {}

function ExclusiveCache.initData(reader)
    ExclusiveCache.info = {}
    for i,v in ipairs(reader.list) do
        local data = {}
        data.id = v.id
        data.configid = v.configid
        data.heroid = v.heroid
        data.level = v.level
        data.grade = v.grade
        table.insert( ExclusiveCache.info, data )
    end
    
end    

function ExclusiveCache.updateExclusive(reader)
    local update
    for i,v in ipairs(ExclusiveCache.info) do
        if v.id == reader.exclusive.id then
            v.configid = reader.exclusive.configid
            v.heroid = reader.exclusive.heroid
            v.level = reader.exclusive.level
            v.grade = reader.exclusive.grade
            update = true
            break
        end
    end
    if not update then
        local data = {}
        data.id = reader.exclusive.id
        data.configid = reader.exclusive.configid
        data.heroid = reader.exclusive.heroid
        data.level = reader.exclusive.level
        data.grade = reader.exclusive.grade
        table.insert( ExclusiveCache.info, data )

        for i,v in ipairs(HeroCache.heroInfo) do
            if v.id == reader.exclusive.heroid then
                v.exclusive_id = reader.exclusive.id
                break
            end
        end
    end
end

function ExclusiveCache.getExclusive( id, configid )
    for i,v in ipairs(ExclusiveCache.info) do
        if id == v.id then
            return v
        end
    end
    local data = {
        id = 0,
        configid = configid,
        level = 1,
        grade =0,
        heroid = 0
    }
    return data
end

function ExclusiveCache.onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_EXCLUSIVE_INFO_RESP and reader.returncode == 0 then
        ExclusiveCache.initData(reader)
    elseif msgId == msg_pb.MSGID_EXCLUSIVE_ACTIVETE_RESP and reader.returncode == 0 then
        ExclusiveCache.updateExclusive(reader)
    elseif msgId == msg_pb.MSGID_EXCLUSIVE_LEVEL_RESP and reader.returncode == 0 then
        ExclusiveCache.updateExclusive(reader)
    elseif msgId == msg_pb.MSGID_EXCLUSIVE_GRADE_RESP and reader.returncode == 0 then
        ExclusiveCache.updateExclusive(reader)
    elseif msgId == msg_pb.MSGID_EXCLUSIVE_RESOLVE_RESP and reader.returncode == 0 then
        table.removebyvalue(ExclusiveCache.info, ExclusiveCache.getExclusive(HeroCache.getHeroInfo(reader.heroid).exclusive_id))
        HeroCache.getHeroInfo(reader.heroid).exclusive_id = 0
    end
end    

return ExclusiveCache