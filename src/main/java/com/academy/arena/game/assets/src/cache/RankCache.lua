local RankCache = {}
RankCache.boxinfo = {}

function RankCache.onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_RANKING_BOX_RESP and reader.returncode == 0 then
        RankCache.boxinfo[reader.ranktype] = reader

    elseif msgId == msg_pb.MSGID_WORLDRANK_PLAYER_LIST_RESP and reader.returncode == 0 then
        -- printLog(reader)
    elseif msgId == msg_pb.MSGID_WORLDRANK_GUILD_LIST_RESP and reader.returncode == 0 then
        -- dump("123456")
        --  printLog(reader)
    elseif msgId == msg_pb.MSGID_WORLDRANK_ATTENDANT_LIST_RESP and reader.returncode == 0 then
        RankCache.FollowerInfo = {}
        for i, v in ipairs(reader.list) do
            local data = {}
            data.configid = v.configid
            data.lv = v.lv
            data.fight = v.fight
            data.star = v.star
            data.name = v.name
            data.playerid = v.playerid
            data.heroid = v.heroid
            -- data.skinid = 4450811
            data.srvinfo = {}
            data.srvinfo.serverid = v.srvinfo.serverid
            data.srvinfo.name = v.srvinfo.name
            data.srvinfo.flag = v.srvinfo.flag
            data.srvinfo.instance = v.srvinfo.instance
            table.insert(RankCache.FollowerInfo, data)
        end
        table.sort( RankCache.FollowerInfo, function(a,b) 
            return a.fight > b.fight
        end )
    end
end

function RankCache.getFollowerRankbyHeroid(heroid,configid)
    local heros = {}
    if RankCache.FollowerInfo and next(RankCache.FollowerInfo) then
        for i,v in ipairs(RankCache.FollowerInfo) do
            heros[v.configid] = heros[v.configid] or {}
            table.insert(heros[v.configid],v)
        end
    end
    if heros[configid] then
        for i,v in ipairs(heros[configid]) do
            if v.heroid == heroid then
                v.rank = i
                return v
            end
        end
    end
end

-- 宝箱红点
function RankCache.reddotBoxType(pushtype, boxtype)
    for k,v in pairs(RankCache.boxinfo) do
        if v.ranktype == boxtype then
            for i,box in ipairs(v.list) do
                if box.reward == 0 and #box.list > 0 then
                    return true
                end
            end
        end
    end
end

function RankCache.reddotReward()
    for k,v in pairs(RankCache.boxinfo) do
        for i,box in ipairs(v.list) do
            if box.reward == 0 and #box.list > 0 then
                return true
            end
        end
    end
end

function RankCache.reddotBoxIndex(pushtype, canrwd)
    if canrwd then
        return true
    end
end

return RankCache