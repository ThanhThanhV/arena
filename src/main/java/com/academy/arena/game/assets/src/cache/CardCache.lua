local  CardCache = {}
CardCache.info = {}

function CardCache.initData(reader)
    CardCache.info = {}
    for i,v in ipairs(reader.totem) do
        local data = {}
        data.configid = v.configid
        data.lv = v.lv
        data.grade = v.grade
        data.heroid = v.heroid
        table.insert( CardCache.info, data )
    end
    
end    

function CardCache.updateTotem(reader)
    for i,v in ipairs(CardCache.info) do
        if v.configid == reader.totem.configid then
            v.lv = reader.totem.lv
            v.grade = reader.totem.grade
            v.heroid = reader.totem.heroid

        end
    end
end

function CardCache.getCard( id )
    for i,v in ipairs(CardCache.info) do
        if id == v.configid then
            return v
        end
    end
    local data = {
        configid = id,
        lv = 1,
        grade =1,
        heroid = 0
    }
    return data
end

function CardCache.onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_TOTEM_LIST_RESP then
        if reader.returncode == 0 then
            printLog(reader)
            CardCache.initData(reader)
        end
    elseif msgId == msg_pb.MSGID_TOTEM_LEVEL_RESP then    
        if reader.returncode == 0 then
            printLog(reader)
            CardCache.updateTotem(reader)
        end
    elseif msgId == msg_pb.MSGID_TOTEM_GRADE_RESP then    
        if reader.returncode == 0 then
            printLog(reader)
            CardCache.updateTotem(reader)
        end
    elseif msgId == msg_pb.MSGID_TOTEM_ATTACHE_RESP then    
        if reader.returncode == 0 then
            printLog(reader)
            CardCache.updateTotem(reader)
        end
    elseif msgId == msg_pb.MSGID_TOTEM_DETTACH_RESP then    
        if reader.returncode == 0 then
            printLog(reader)
            CardCache.updateTotem(reader)
        end 
    elseif msgId == msg_pb.MSGID_TOTEM_RESOLVE_RESP then
        if reader.returncode == 0 then
            CardCache.updateTotem(reader)
        end 
          
    end
end    

return CardCache