local ForceFightCache = {}
ForceFightCache.winsInfo = {}
ForceFightCache.rank = {}
ForceFightCache.matePlayer = {}
ForceFightCache.likePlayerId = 0
ForceFightCache.likePlayerRank = 0
ForceFightCache.task_schedule = 0
ForceFightCache.challengePlayer = {}
ForceFightCache.recordList = {}
ForceFightCache.taskList = {}
ForceFightCache.isBoxSchedule = false
ForceFightCache.mateTime = 0
ForceFightCache.challengeReturn = false
ForceFightCache.isMate = false

function ForceFightCache.initData()
    ForceFightCache.winsInfo = ForceFightCache.initWinsInfo({})
end

function ForceFightCache.initWinsInfo(reader)
    local winsInfo = {}
    winsInfo.id = reader.id or "0"
    winsInfo.zoneid = reader.zoneid or 0
    winsInfo.playerid = reader.playerid or "0"
    winsInfo.name = reader.name or ""
    winsInfo.lv = reader.lv or "0"
    winsInfo.headframe = reader.headframe or "0"
    winsInfo.modelid = reader.modelid or "0"
    winsInfo.titelid = reader.titelid or "0"
    winsInfo.configid = tonumber(reader.configid) or 0
    winsInfo.serverid = reader.serverid or 0
    winsInfo.servername = reader.servername or ""
    winsInfo.servertitle = reader.servertitle or "0"
    winsInfo.rank = reader.rank or 0 -- 排名
    winsInfo.max_win_num = reader.max_win_num or 0 -- 最高胜场
    winsInfo.current_win_num = reader.current_win_num or 0 -- 当前胜场
    winsInfo.fatigue = reader.fatigue or 0 -- 疲劳值
    winsInfo.power = reader.power or "0" -- 阵容战力
    winsInfo.like_num = reader.like_num or 0 -- 点赞数量
    winsInfo.create_time = reader.create_time or 0
    winsInfo.is_mate = reader.is_mate or 0 -- 是否匹配过
    winsInfo.is_challenge = reader.is_challenge or 0 -- 是否挑战过
    winsInfo.max_win_num_history = reader.max_win_num_history or 0 -- 历史最高胜场
    winsInfo.max_rank = reader.max_rank or 0 -- 历史最高排名
    winsInfo.is_like = reader.is_like or 0 -- 是否点赞过 0：未点赞 1：已点赞
    winsInfo.challenge_count = reader.challenge_count or 0 -- 总可用挑战次数
    winsInfo.use_challenge_count = reader.use_challenge_count or 0 -- 已使用挑战次数
    winsInfo.status = reader.status or 0 -- 状态：0 未开始，1 已匹配，2 已结束，3 已领取宝箱
    winsInfo.is_win = reader.is_win or 0 -- 是否胜利：1 是，2 否
    winsInfo.mate_time = reader.mate_time or 0 -- 上次匹配时间

    return winsInfo
end

function ForceFightCache.onMessage(msgid, reader)
    if msgid == msg_pb.MSGID_WINS_INFO_RESP and reader.returncode == 0 then
        local boxCfg = g_tabSrc("TAB_WinsFight")
        local currentBoxCfg = nil
        local currentBoxIndex = 0
        local nextBoxCfg = nil
        if ForceFightCache.winsInfo.current_win_num then
            for i, cfg in ipairs(boxCfg) do
                if cfg.Round <= ForceFightCache.winsInfo.current_win_num then
                    currentBoxIndex = i
                    currentBoxCfg = cfg
                end
            end

            for i, cfg in ipairs(boxCfg) do
                if cfg.Round <= reader.info.current_win_num then
                    nextBoxCfg = cfg
                end
            end
        end

        -- 宝箱升级了
        if not currentBoxCfg or (nextBoxCfg and nextBoxCfg.Round > currentBoxCfg.Round) then
            ForceFightCache.isBoxSchedule = true
        end
        logError("挑战状态  " .. reader.info.status)
        logError("匹配时间  " .. reader.info.mate_time)
        ForceFightCache.winsInfo = ForceFightCache.initWinsInfo(reader.info)
        if ForceFightCache.winsInfo.mate_time ~= 0 then
            ForceFightCache.mateTime = ForceFightCache.winsInfo.mate_time + g_init_zone_time
        end
    elseif msgid == msg_pb.MSGID_WINS_MATE_RESP then
        if reader.returncode == 0 then
            ForceFightCache.matePlayer = {}
            ForceFightCache.challengePlayer = {}
            ForceFightCache.isMate = true
            for _, info in ipairs(reader.info) do
                table.insert(ForceFightCache.matePlayer, ForceFightCache.initWinsInfo(info))
            end
        end
        NetWorkManager.sendMsg(msg_pb.MSGID_WINS_INFO_REQ)
    elseif msgid == msg_pb.MSGID_WINS_CHALLENGE_RESP and reader.returncode == 0 then
        logError("returncode  " .. reader.batte_data.returncode)
        ForceFightCache.challengeReturn = true
        ForceFightCache.challengePlayer = {}
        ForceFightCache.challengePlayer.playerid = reader.def_info.playerid
        ForceFightCache.challengePlayer.def_info = ForceFightCache.initWinsInfo(reader.def_info)
        ForceFightCache.challengePlayer.batte_data = reader.batte_data
        ForceFightCache.challengePlayer.award = reader.award
        ForceFightCache.challengePlayer.battle_info = reader.battle_info

        if reader.batte_data.returncode == 1 then
            NetWorkManager.sendMsg(msg_pb.MSGID_WINS_LIST_MATE_PLAYER_REQ)
            NetWorkManager.sendMsg(msg_pb.MSGID_WINS_RANK_REQ)
            NetWorkManager.sendMsg(msg_pb.MSGID_WINS_TASK_INFO_REQ)
        end
        NetWorkManager.sendMsg(msg_pb.MSGID_WINS_INFO_REQ)

        for i, info in ipairs(ForceFightCache.matePlayer) do
            if info.playerid == reader.def_info.playerid then
                info.is_challenge = 1
                break
            end
        end
    elseif msgid == msg_pb.MSGID_WINS_LIKE_RESP and reader.returncode == 0 then
        local data = {}
        for i, v in ipairs(reader.award) do
            local award = {}
            award.configid = tonumber(v.configid)
            award.count = v.count
            local str = string.format(g_getStrById(1564), tonumber(v.configid), v.count)
            g_showListTips(str, 2)
        end

        -- if ForceFightCache.likePlayerRank ~= 0 then
        --     local likePlayerInfo = ForceFightCache.rank[ForceFightCache.likePlayerRank]
        --     if likePlayerInfo and likePlayerInfo.is_like == 0 then
        --         likePlayerInfo.like_num = likePlayerInfo.like_num + 1
        --         likePlayerInfo.is_like = 1
        --         ForceFightCache.likePlayerId = 0
        --         ForceFightCache.likePlayerRank = 0
        --     end
        -- end
    elseif msgid == msg_pb.MSGID_WINS_RANK_RESP and reader.returncode == 0 then
        ForceFightCache.rank = {}
        for _, info in ipairs(reader.info) do
            table.insert(ForceFightCache.rank, ForceFightCache.initWinsInfo(info))
        end
    elseif msgid == msg_pb.MSGID_WINS_LIST_MATE_PLAYER_RESP and reader.returncode == 0 then
        ForceFightCache.matePlayer = {}
        for _, info in ipairs(reader.info_list) do
            table.insert(ForceFightCache.matePlayer, ForceFightCache.initWinsInfo(info))
        end
    elseif msgid == msg_pb.MSGID_WINS_AWARD_BOX_RESP and reader.returncode == 0 then
        -- g_award(reader)
        ForceFightCache.winsInfo.status = 3
    elseif msgid == msg_pb.MSGID_WINS_CHALLENGE_RECORD_RESP and reader.returncode == 0 then
        ForceFightCache.recordList = reader.record_list or {}
    elseif msgid == msg_pb.MSGID_WINS_TASK_INFO_RESP and reader.returncode == 0 then
        ForceFightCache.taskList = reader.task_list or {}
        ForceFightCache.task_schedule = reader.task_schedule
    elseif msgid == msg_pb.MSGID_WINS_TASK_AWARD_RESP and reader.returncode == 0 then
        NetWorkManager.sendMsg(msg_pb.MSGID_WINS_TASK_INFO_REQ)
        g_award(reader)
    end
end

function ForceFightCache.redPoint()
    if g_player.lv < g_tab("TAB_GlobleValue", 10442, 'Value') then
        return false
    end

    for i, v in ipairs(g_tabSrc("TAB_SeverFight")) do
        if v.s_OpenUI == "UIForceFightMain" and v.Order == 0 then
            return false
        end
    end

    if ForceFightCache.likeRedPoint() then
        return true
    end

    if ForceFightCache.taskRedPoint() then
        return true
    end

    if ForceFightCache.boxAwardRedPoint() then
        return true
    end

    if ForceFightCache.challengeTimesRedPoint() then
        return true
    end
end

function ForceFightCache.likeRedPoint()
    for i = 1, 3, 1 do
        local info = ForceFightCache.rank[i]
        if info then
            if info.is_like == 0 then
                return true
            end
        end
    end
end

function ForceFightCache.taskRedPoint()
    local taskCfg = g_tabSrc("TAB_WinsTask")
    for i, cfg in ipairs(taskCfg) do
        local taskData = ForceFightCache.taskList[i]
        if taskData then
            if taskData.is_awrd ~= 1 then
                return true
            end
        else
            if ForceFightCache.task_schedule >= cfg.Round then
                return true
            end
        end
    end
end

function ForceFightCache.boxAwardRedPoint()
    if ForceFightCache.winsInfo.status == 2 then
        return true
    end
end

function ForceFightCache.challengeTimesRedPoint()
    local intervalTimeCfg = g_tab("TAB_GlobleValue", 10465, "Value")
    if g_server_time < ForceFightCache.mateTime + intervalTimeCfg  or ForceFightCache.winsInfo.status == 1 then
        return false
    end

    local openWeekCfg = g_tab("TAB_GlobleValue", 10443, "Value")
    local endTimeCfg = g_tab("TAB_GlobleValue", 10445, "Value")
    local openTimeCfg = g_tab("TAB_GlobleValue", 10444, "Value")
    local week = tonumber(os.date("%w", g_server_time))
    if week == 0 then
        week = 7
    end

    local weekList = string.split(tostring(openWeekCfg), "")
    local isOpen = false
    local function func(num)
        return tonumber(string.sub(tostring(openWeekCfg), num, num))
    end
    -- 周一、三、五
    if week == func(1) or week == func(2) or week == func(3) then
        isOpen = true
    end

    local endTime = g_getAppointTimestamp(0, 0, openTimeCfg) + endTimeCfg
    if not isOpen then
        return false
    else
        if g_server_time >= endTime then
            return false
        end
    end

    if ForceFightCache.winsInfo.use_challenge_count < ForceFightCache.winsInfo.challenge_count then
        return true
    end
end

return ForceFightCache
