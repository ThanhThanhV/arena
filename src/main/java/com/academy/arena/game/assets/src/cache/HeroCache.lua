
local HeroCache          = {}
HeroCache.heroInfo       = {}
HeroCache.allLearn_skill = {}
HeroCache.starNum        = {}
HeroCache.recommendHero  = {}

function HeroCache.initData(reader)
    HeroCache.heroInfo = {}
    for i, v in ipairs(reader.hero) do
        local data = HeroCache.newReaderData(v)
        table.insert(HeroCache.heroInfo, data)
    end
end

function HeroCache.getFightMaxHero()
    local fight = 0
    local hero = nil
    for i, v in ipairs(HeroCache.heroInfo) do
        if v.fight > fight then
            fight = v.fight
            hero = v
        end
    end
    return hero
end

function HeroCache.initHeroStarHaveNum()
    for i = 1, 30 do
        HeroCache.starNum[i] = 0
    end
    for i, v in ipairs(HeroCache.heroInfo) do
        HeroCache.starNum[v.star] = HeroCache.starNum[v.star] + 1
    end
end

function HeroCache.copyReaderData(v)
    local data         = {}
    data.id            = v.id
    data.configid      = v.configid
    data.lv            = v.lv
    data.fight         = v.fight
    data.star          = v.star
    data.breaklv       = v.breaklv
    data.skinid        = v.skinid
    data.lock          = v.lock
    data.rune_hole     = {}
    data.equip_hole    = {}
    data.fixed_skill   = {}
    data.learn_skill   = {}
    data.attribute     = {}
    data.soul_hole     = {}
    data.treasure_hole = {}
    data.totemid       = v.totemid
    data.starid        = v.starid
    data.stepbits      = v.stepbits
    data.shapeid       = v.shapeid
    data.stand_id        = v.stand_id
    data.orbmentid        = v.orbmentid
    data.aid_skill_index = {}
    data.attendant       = {}
    if v.aid_skill_index then
        for k, m in ipairs(v.aid_skill_index) do
            table.insert(data.aid_skill_index, m)
        end
    end
    if v.soul_hole then
        for k, m in ipairs(v.soul_hole) do
            table.insert(data.soul_hole, m)
        end
    end
    for k, m in ipairs(v.treasure_hole) do
        table.insert(data.treasure_hole, m)
    end
    if v.rune_hole then
        for k, m in ipairs(v.rune_hole) do
            table.insert(data.rune_hole, m)
        end
    end
    if v.equip_hole then
        for k, m in ipairs(v.equip_hole) do
            table.insert(data.equip_hole, m)
        end
    end
    if v.fixed_skill then
        for k, m in ipairs(v.fixed_skill) do
            local tempData = {}
            tempData.unlock = m.unlock
            tempData.lv = m.lv
            table.insert(data.fixed_skill, tempData)
        end
    end
    if v.learn_skill then
        for k, m in ipairs(v.learn_skill) do
            table.insert(data.learn_skill, m)
        end
    end
    if v.attribute then
        for k, m in ipairs(v.attribute) do
            local tempData = {}
            tempData.id    = m.id
            tempData.value = m.value
            table.insert(data.attribute, tempData)
        end
    end
    data.exclusives = {}
    if v.exclusives then
        for i,v in ipairs(v.exclusives) do
            local trick = {}
            trick.id = v.id
            trick.configid = v.configid
            trick.heroid = v.heroid
            trick.level = v.level
            trick.grade = v.grade
            table.insert(data.exclusives, trick)
        end
    end
    data.exclusive_id = v.exclusive_id
    return data
end

function HeroCache.newReaderData(v)
    local data           = HeroCache.getHeroInfo(v.id) or {}
    data.id              = v.id
    data.configid        = v.configid
    -- dump(data.configid)
    data.lv              = v.lv
    data.fight           = v.fight
    data.star            = v.star
    data.breaklv         = v.breaklv
    data.skinid          = v.skinid
    data.rune_hole       = {}
    data.equip_hole      = {}
    data.fixed_skill     = {}
    data.learn_skill     = {}
    data.attribute       = {}
    data.soul_hole       = {}
    data.treasure_hole   = {}
    data.lock            = v.lock
    data.totemid         = v.totemid
    data.starid          = v.starid
    data.stepbits        = v.stepbits
    data.shapeid         = v.shapeid
    data.stand_id        = v.stand_id
    data.orbmentid        = v.orbmentid
    data.aid_skill_index = {}
    data.attendant       = {}
    for i, v in ipairs(v.aid_skill_index) do
        table.insert(data.aid_skill_index, v)
    end
    if data.id == g_player.ready_prophet_heroid then
        data.lock = 2
    end
    for k, m in ipairs(v.soul_hole) do
        table.insert(data.soul_hole, m)
    end
    for k, m in ipairs(v.treasure_hole) do
        table.insert(data.treasure_hole, m)
    end
    for k, m in ipairs(v.rune_hole) do
        table.insert(data.rune_hole, m)
    end
    for k, m in ipairs(v.equip_hole) do
        table.insert(data.equip_hole, m)
    end

    for k, m in ipairs(v.fixed_skill) do
        local tempData = {}
        tempData.unlock = m.unlock
        tempData.lv = m.lv
        table.insert(data.fixed_skill, tempData)
    end
    for k, m in ipairs(v.learn_skill) do
        if not table.indexOf(HeroCache.allLearn_skill, m) and not v.lease then
            table.insert(HeroCache.allLearn_skill, m)
        end
        table.insert(data.learn_skill, m)
    end
    for k, m in ipairs(v.attribute) do
        local tempData = {}
        tempData.id    = m.id
        tempData.value = m.value
        table.insert(data.attribute, tempData)
    end

    if v.attendant then
        data.attendant.configid = v.attendant.configid
        data.attendant.grade = v.attendant.grade
        data.attendant.rank = v.attendant.rank
        if v.attendant.gezhi then
            data.attendant.gezhi = {}
            for k, m in pairs(v.attendant.gezhi) do
                if m then
                    local gezhi = {}
                    gezhi.gzindex = m.gzindex
                    gezhi.property = m.property
                    gezhi.value = m.value
                    gezhi.pinzhi = m.pinzhi
                    table.insert(data.attendant.gezhi, gezhi)
                end
            end
        end

        if v.attendant.later then
            data.attendant.later = {}
            for k, m in pairs(v.attendant.later) do
                if m then
                    local later = {}
                    later.gzindex = m.gzindex
                    later.property = m.property
                    later.value = m.value
                    later.pinzhi = m.pinzhi
                    table.insert(data.attendant.later, later)
                end
            end
        end
    end
    data.exclusives = {}
    if v.exclusives then
        for i,v in ipairs(v.exclusives) do
            local trick = {}
            trick.id = v.id
            trick.configid = v.configid
            trick.heroid = v.heroid
            trick.level = v.level
            trick.grade = v.grade
            table.insert(data.exclusives, trick)
        end
    end
    data.exclusive_id = v.exclusive_id
    return data
end

function HeroCache.updateLearnSkill()
    HeroCache.allLearn_skill = {}
    for h, hero in ipairs(HeroCache.heroInfo) do
        for s, skill in ipairs(hero.learn_skill) do
            if not table.indexOf(HeroCache.allLearn_skill, skill) then
                table.insert(HeroCache.allLearn_skill, skill)
            end
        end
    end
end


function HeroCache.addInfo(reader)
    for i, hero in ipairs(reader.hero) do
        local data = HeroCache.newReaderData(hero)
        table.insert(HeroCache.heroInfo, data)
    end
end

function HeroCache.removeInfo(reader)
    local hero = reader.hero
    local id = hero.id
    table.remove(HeroCache.heroInfo, HeroCache.getHeroInfoIndex(id))
end

function HeroCache.updateInfo(reader)
    local hero = reader.hero
    -- printLog(hero)
    HeroCache.newReaderData(hero)
end

function HeroCache.updateInfos(heros)
    for i, hero in ipairs(heros) do
        HeroCache.newReaderData(hero)
    end
end

function HeroCache.getHeroInfoIndex(id)
    for i, v in ipairs(HeroCache.heroInfo) do
        if v.id == id then
            return i
        end
    end

    return 0
end

function HeroCache.getHeroInfoByConfigid(configid)
    for i, v in ipairs(HeroCache.heroInfo) do
        if v.configid == configid then
            return true
        end
    end

    return false
end

function HeroCache.getHeroInfo(id, _type,isReliefer)
    if _type and _type == GameConst.FIGHT_TYPE_10002 then
        if id == 0 then
            return nil
        end
        local heroid = math.floor(id / 10000)
        local rank = id % 10000
        return LocalData.nationalHero[rank][heroid]
    elseif  _type and _type == GameConst.FIGHT_TYPE_19000 and isReliefer then
        if id == 0 then
            return nil
        end  
        local heroid = math.floor(id / 10000)
        local suppid = ThreeWaysCache.battleData.SupportID
        local hero = table.clone(g_tab("TAB_StoneOceanSupport",suppid))
        hero.id = heroid
        hero.configid = hero.Hero
        hero.star = hero.HeroStar
        hero.lv = hero.HeroLevel
        hero.fight = hero.HeroFight
        hero.race = g_tab("TAB_Hero",hero.Hero,"HeroRace")
        return hero
    elseif _type and _type == GameConst.FIGHT_TYPE_14001 then
        for i, v in ipairs(ExpeditionCache.assistances) do
            if v.hero.id == id then
                return v.hero
            end
        end
        return HeroCache.getHeroInfo(id)
    elseif _type and _type == GameConst.FIGHT_TYPE_17000 then
        local hero = nil
        for i, v in ipairs(HeroCache.heroInfo) do
            if v.star >= 5 and v.id == id then
                hero = table.clone(v)
                hero.totemid = 0
                hero.stand_id = 0
                hero.orbmentid = 0
                hero.skinid = 0
                hero.starid = 0
                hero.equip_hole = { 0, 0, 0, 0 }
                hero.learn_skill = {}
                hero.rune_hole = { -1, -1 }
                hero.soul_hole = { -1, -1, -1, -1 }
                hero.treasure_hole = { 0, 0, 0, 0 }
                break
            end
        end
        if hero then
            local StarID = g_tab("TAB_Hero", hero.configid, "StarID")
            for i, v in ipairs(g_tabSrc("TAB_ElevateStar")) do
                if v.StarID == StarID and v.StarLevel == DuelkingCache.getminstar(hero.star) then
                    level = v.MaxLevel
                end
            end
            hero.star = DuelkingCache.getminstar(hero.star)
            hero.lv = level
        end
        return hero
    else
        for i, v in ipairs(HeroCache.heroInfo) do
            if v.id == id then
                return v
            end
        end
    end

    return nil
end

function HeroCache.isInLineup(id)
    for i, v in pairs(g_player.lineups) do
        for j, n in ipairs(v) do
            for k, m in ipairs(n.heroid) do
                if id == m then
                    return { true, n.lineuptype }
                end
            end
            if id == n.relieferid then
                return { true, n.lineuptype }
            end
        end
    end
end

function HeroCache.getHeroAttValue(heroInfo, attTpe)
    for i, v in ipairs(heroInfo.attribute) do
        if v.id == attTpe then
            return v.value
        end
    end
    return 0
end



function HeroCache.getHeroCount(configid, notneedLock)
    local num = 0
    for i, v in ipairs(HeroCache.heroInfo) do
        if v.configid == configid then
            if notneedLock then -- 如果不计算
                if v.lock == 1 then
                else
                    num = num + 1
                end
            else
                num = num + 1
            end
        end
    end

    return num
end

function HeroCache.getHeroStandByid(id) 
    if HeroCache.StandData and next(HeroCache.StandData) then
        for i,v in ipairs(HeroCache.StandData) do
            if v.heroid == id then
                return v,i
            end
        end
    end
end

function HeroCache.updateStandinfo(reader)
    local stands = table.clone( HeroCache.StandData)
    if next( stands )then
        local ishasStand = false
        for i,v in ipairs(stands) do
            if v.heroid == reader.stand.heroid then
                ishasStand = true
                local data = HeroCache.initStanddata(reader.stand)
                HeroCache.StandData[i] = data
                break
            end
        end
        if not ishasStand then
            local data = HeroCache.initStanddata(reader.stand)
            table.insert(HeroCache.StandData,data)
        end
    else
        local data = HeroCache.initStanddata(reader.stand)
        table.insert(HeroCache.StandData,data)
    end
end

function HeroCache.initStanddata(stand)
    local data = {}
    data.heroid    = stand.heroid     
    data.config    = stand.config  
    data.grade     = stand.grade   
    data.rushcount = stand.rushcount
    data.attribute = {}  
    for k, m in ipairs(stand.attrs) do
        local tempData = {}
        tempData[1]    = m.key
        tempData[2]    = m.value
        table.insert(data.attribute, tempData)
    end
    return data
end

function HeroCache.onMessage(msgId, reader)
    if msgId == msg_pb.MSGID_HERO_BAG_RESP then --获取精灵包裹数据
        print("精灵数据 #hero:" .. #reader.hero)
        -- printLog(reader)
        HeroCache.initData(reader)
        HeroCache.updateLearnSkill()
        HeroCache.initHeroStarHaveNum()
        SkeletonCache:startCache(msg_pb.MSGID_HERO_BAG_RESP) --精灵缓存
    elseif msgId == msg_pb.MSGID_HERO_UPDATE_RESP then --更新精灵数据
        if reader.hero.assistance ~= 0 then
        else
            HeroCache.updateInfo(reader)
            HeroCache.updateLearnSkill()
            HeroCache.initHeroStarHaveNum()
            -- printLog(reader)
            -- print(debug.traceback())
        end
    elseif msgId == msg_pb.MSGID_HERO_DELETE_RESP then --删除精灵
        HeroCache.removeInfo(reader)
        HeroCache.updateLearnSkill()
        HeroCache.initHeroStarHaveNum()
    elseif msgId == msg_pb.MSGID_HERO_CREATE_RESP then --增加精灵
        HeroCache.addInfo(reader)
        HeroCache.updateLearnSkill()
        HeroCache.initHeroStarHaveNum()
        NetWorkManager.sendMsg(msg_pb.MSGID_HERO_HANDBOOK_REQ) --图鉴
        -- elseif msgId == msg_pb.MSGID_HERO_OPEN_SOUL_RESP then
        --  HeroCache.updateInfo(reader)
        -- elseif msgId == msg_pb.MSGID_HERO_RESET_SOUL_RESP then
        --  HeroCache.updateInfo(reader)
        -- elseif msgId == msg_pb.MSGID_HERO_UPLEVEL_SOUL_RESP then
        --  HeroCache.updateInfo(reader)
    elseif msgId == msg_pb.MSGID_HERO_RECOMMEND_RESP and reader.returncode == 0 then
        HeroCache.recommendHero = {}
        for i, v in ipairs(reader.recommend) do
            table.insert(HeroCache.recommendHero, v.award)
        end
    elseif msgId == msg_pb.MSGID_HERO_RECOMMEND_GETAWARD_RESP and reader.returncode == 0 then
        HeroCache.recommendHero = {}
        for i, v in ipairs(reader.recommend) do
            table.insert(HeroCache.recommendHero, v.award)
        end
    elseif msgId == msg_pb.MSGID_STAND_GETINFO_RESP and reader.returncode == 0 then
        HeroCache.StandData = {}
        if reader.stand then
            for i,v in ipairs(reader.stand) do
                local data = HeroCache.initStanddata(v)
                table.insert(HeroCache.StandData,data)
            end
        end
    elseif msgId == msg_pb.MSGID_STAND_ACTIVATE_RESP and reader.returncode == 0 then
        HeroCache.updateStandinfo(reader)
    elseif msgId == msg_pb.MSGID_STAND_RESET_RESP and reader.returncode == 0 then
        g_award(reader)
        -- if HeroCache.StandData[index] then
        --     HeroCache.StandData[index].grade = 0
        --     HeroCache.StandData[index].rushcount = 0
        --     HeroCache.StandData[index].attribute = {}
        -- end
    elseif msgId == msg_pb.MSGID_STAND_UPGRADE_RESP and reader.returncode == 0 then
        HeroCache.updateStandinfo(reader)
    elseif msgId == msg_pb.MSGID_STAND_ADDATT_RESP and reader.returncode == 0 then
        HeroCache.updateStandinfo(reader)
    end
end

--武将主界面红点
function HeroCache.reddotMainLineup()
    if HandbookCache.reddotHandbook() then
        return true
    end
    if HeroCache.reddotStrongerRefer() then
        return true
    end
    if HeroCache.reddotHeroTabMain() then
        return true
    end
    if SacristyCache.heroReddot() then
        return true
    end
    if HeroCache.reddotLineupFrom() then
        return true
    end
    if DueldiskCache.reddotDueldisk() then
        return true
    end
    if supportVehicleCache.roddetMecha() then
        return true
    end
end

--英雄布阵
function HeroCache.reddotLineupFrom()
    if MissionCache.reddotRelieferTask() then
        return true
    end
    if ArtifactCache.reddotGetNew() then
        return true
    end
end

--英雄背包
function HeroCache.reddotHeroTabMain()
    if not g_player.lineups then
        return false
    end
    if HeroCache.reddotStrongerRefer() then
        return true
    end
    local heroids = table.clone(g_player.lineups[1][1].heroid)
    table.insert(heroids, g_player.lineups[1][1].relieferid)
    for i, v in ipairs(heroids) do
        if v > 0 then
            local hero = HeroCache.getHeroInfo(v)
            if HeroCache.reddotHeroUpper(1, hero) then
                return true
            end
            if HeroCache.reddotHeroStar(1, hero) then
                return true
            end
            if HeroCache.reddotHeroEquip(1, hero) then
                return true
            end
            if SkinCache.reddotSkinStateByid(1, hero) then
                return true
            end
            if HeroCache.reddotHeroTreasure(1, hero) then
                return true
            end

            if HeroCache.reddotTalent(1, hero, nil, nil, hero.id) then
                return true
            end
            if HeroCache.reddotExclusive(1, hero) then
                return true
            end
        end
    end
    if SkinCache.reddotSkinMain() then
        return true
    end
   
end

-- 升级 装备
function HeroCache.reddotHeroEach(pushtype, hero)
    --在阵
    if not g_player.lineups then
        return false
    end
    local heroids = table.clone(g_player.lineups[1][1].heroid)
    table.insert(heroids, g_player.lineups[1][1].relieferid)
    for i, v in ipairs(heroids) do
        if v == hero.id then
            if HeroCache.reddotHeroUpper(1, hero) then
                print(g_tab('TAB_Hero', hero.configid, 's_Name'))
                -- dump('return true')
                return true
            end
            if HeroCache.reddotHeroStar(1, hero) then
                -- dump('return true')
                return true
            end
            if HeroCache.reddotHeroEquip(1, hero) then
                -- dump('return true')
                return true
            end
            if HeroCache.reddotHeroTreasure(1, hero) then
                -- dump('return true')
                return true
            end
            if HeroCache.reddotTalent(1, hero, nil, nil, hero.id) then
                -- dump('return true')
                return true
            end
            if HeroCache.reddotExclusive(1, hero) then
                return true
            end
            if SkinCache.reddotSkinStateByid(1, hero) then
                return true
        end
    end
    end
    -- if SkinCache.reddotSkinEach(1, hero) then
    --  return true
    -- end
end

--宝具
function HeroCache.reddotHeroTreasure(pushtype, hero)
    local herodata = hero
    if herodata then
        if herodata.star >= g_tab("TAB_TreasureRule", 1, 'Star') and ((g_player.lv >= g_tab("TAB_TreasureRule", 1, 'OpenLv') and g_player.worldLv >= g_tab("TAB_TreasureRule", 1, 'OpenWorldLv')) or g_player.lv >= g_tab("TAB_TreasureRule", 1, 'OpenLv2')) then
            for i, v in ipairs(ItemCache.itemInfo) do
                if v.heroid == 0 and g_tab('TAB_Item', v.configid, 'ButtonType') == 6 then
                    for j, k in ipairs(herodata.treasure_hole) do
                        if k == 0 and g_tab("TAB_Treasure", v.configid, 'Position') == j then
                            local sunData = ResonanceCache.isSunHero(herodata.id) 
                            if sunData and not g_isFinishByIndex(sunData.Treasure,j) then
                                return false
                            end 
                            return true
                        end
                    end
                end
            end
        end
    end
    -- 冠位从者
    -- if herodata.star >= g_tab("TAB_GlobleValue", 10384, "Value") and g_player.lv >=
        -- g_tab("TAB_GlobleValue", 10383, "Value") then
        -- local cost = g_tab("TAB_Follower", herodata.attendant.grade + 1, "u_Cost")
        -- if next(cost) then
        --     for i, v in ipairs(cost) do
        --         if next(v) and ItemCache.getItemCount(v[1]) < v[2] then
        --             return false
        --         end
        --     end
        -- end
    --     if herodata.attendant.grade == #g_tabSrc("TAB_Follower") - 1 then
    --         return false
    --     end
    --     return true
    -- end

end

function HeroCache.reddotTreasurePostion(pushtype, args)
    local herodata = HeroCache.getHeroInfo(args[1])
    if herodata and herodata.treasure_hole[args[2]] == 0 then
        for i, v in ipairs(ItemCache.itemInfo) do
            if v.heroid == 0 and g_tab('TAB_Item', v.configid, 'ButtonType') == 6 and g_tab("TAB_Treasure", v.configid, 'Position') == args[2] then
                local sunData = ResonanceCache.isSunHero(herodata.id) 
                if sunData and not g_isFinishByIndex(sunData.Treasure,args[2]) then
                    return false
                end 
                return true
            end
        end
    end
end

-- 天赋  下次登录后再显示 当天登录
function HeroCache.reddotTalent(pushtype, hero, root, getname, clickarg)
    local reddotalive = GameUserDefault.getString('UIMyHero' .. '_' .. 'Button_gift' .. clickarg .. '_' .. g_player.id) --, os.date("%j",g_now_time())..'~'..g_player.entertimes..'~'..math.floor(g_now_time()))
    local enters = reddotalive == '' or tonumber(string.split(reddotalive, '~')[2]) ~= g_player.entertimes
    if enters then
        local heroData = hero
        if heroData and heroData.star >= 6 then
            local localHeroData = g_tab("TAB_Hero", heroData.configid)
            local u_Talent = localHeroData.u_Talent
            for i = 1, 3 do
                local sunData = ResonanceCache.isSunHero(hero.id) 
                if sunData and not g_isFinishByIndex(sunData.Fixed_skill,i) then
                    return false
                end 
                local runeType = u_Talent[i][1]
                local needHeroStar = u_Talent[i][2]
                if heroData.star >= needHeroStar then
                    if not heroData.learn_skill[i] then
                        for j, item in ipairs(ItemCache.itemInfo) do
                            if g_tab('TAB_Item', item.configid, 'ItemType') == 9001 then
                                return true
                            end
                        end
                    end
                end
            end
        end


    end
    if (HeroCache.aidreddot(1,hero) and hero.star >= g_tab("TAB_GlobleValue",10284,"Value")) or HeroCache.aidhaveSkill(1,hero) then
        return true
    end
end

function HeroCache.reddotStandUp(pushtype,heroData)
    local herostandData = HeroCache.getHeroStandByid(heroData.id) 
    if herostandData and herostandData.heroid and herostandData.heroid ~= 0 then
        local standData
        for i,v in ipairs(g_tabSrc("TAB_Stand")) do
            if v.Hero == heroData.configid then
                standData = v
            end
        end
        local curatt = {}
        if next(herostandData.attribute) then
            curatt = herostandData.attribute
        else
            curatt = table.clone( standData.u_Attr)
            for i,v in ipairs(curatt) do
                curatt[i][2] = 0
            end
        end
        local isTop = 0
        for i,v in ipairs(standData.u_Attr) do
            if curatt[i][2] == v[2] then
                isTop = isTop + 1
            end
        end
        if isTop >= #standData.u_Attr then
            return
        end
        local curGrad = nil
        for i,v in ipairs(g_tabSrc("TAB_StandGrade")) do
            if v.Stand == standData.id then
                if v.Grade == herostandData.grade  then
                    local hasAll = true 
                    curGrad = v
                    for _i,_v in ipairs (v.u_Cost) do
                        if _v[1] and ItemCache.getItemCount(_v[1])  < _v[2] then
                            hasAll = false
                        end 
                    end
                    dump(hasAll)
                    if hasAll then
                        return hasAll
                    end
                end
            end
        end
        for i,v in ipairs(g_tabSrc("TAB_StandLevel")) do
            if v.LvType == standData.LvType and herostandData.rushcount == v.Level and curGrad and curGrad.LevelLimit > herostandData.rushcount then
                local hasAll = true 
                for _i,_v in ipairs (v.u_Cost) do
                    if _v[1] and ItemCache.getItemCount(_v[1]) < _v[2] then
                        hasAll = false
                    end 
                end
                dump(hasAll)
                if hasAll then
                    return hasAll
                end
            end
        end
    else
        for i,v in ipairs(g_tabSrc("TAB_Stand")) do
            if v.Hero == heroData.configid then
                local hasAll = true
                for _i,_v in ipairs(v.u_ActivateCost) do
                    if ItemCache.getItemCount(_v[1]) < _v[2] then
                        hasAll = false
                    end 
                end
                dump(hasAll)
                return hasAll
            end
        end
    end
end

--升级
function HeroCache.reddotHeroUpper(pushtype, hero)
    -- 共鸣塔不升级

    if ResonanceCache.lv and ResonanceCache.lv ~= 0 then
        for i, v in pairs(ResonanceCache.resonate) do
            if v.heroid == hero.id then
                return
            end
        end
    else
        for i, v in ipairs(ResonanceCache.resonate) do
            if v.heroid == hero.id then
                return
            end
        end
    end
    --升级消耗
    local funcLvup = function(heroData)
        local haveExp = g_player.hero_exp
        local haveGold = g_player.gold
        local nowLv, lv, costExp, costGoldNum = UIMyHero:getHeroCanLvUp(heroData, haveExp, haveGold, heroData.lv, 0, 0, 0)
        if g_player.hero_exp >= costExp and g_player.gold >= costGoldNum then
            return true
        end
    end

    --升阶消耗
    local funcBreakup = function(heroData)
        local breakId = g_tab("TAB_Hero", heroData.configid, "BreakID")
        local breakinfo = LocalData.getHeroBreakInfo(breakId, heroData.breaklv)
        local coinNum = 0
        local itemNum = 0
        local itemId = 0
        for i, v in ipairs(breakinfo.u_NeedItem) do
            if v[1] == 8001 then
                coinNum = v[2]
            else
                itemId = v[1]
                itemNum = v[2]
            end
        end
        if g_player.gold >= coinNum and ItemCache.getItemCount(itemId) >= itemNum then
            return true
        end
    end

    --升星消耗
    local funcStarup = function(heroData)
    end

    --升级 --升阶
    for j, k in ipairs(HeroCache.heroInfo) do
        if k.id == hero.id then
            local localData = g_tab("TAB_Hero", k.configid)
            local starMd    = LocalData.getElevateStarInfo(localData.StarID, k.star) --TAB_ElevateStar
            local breakMd   = LocalData.getHeroBreakInfo(localData.BreakID, k.breaklv) --TAB_BreakThrough
            if k.lv == localData.Maxlv then
                return false
            end
            if k.lv == breakMd.MaxLevel and k.lv == starMd.MaxLevel then --升星
                -- return funcStarup(k)
                return false
            end
            if k.lv == breakMd.MaxLevel and k.lv ~= starMd.MaxLevel then --进阶
                return funcBreakup(k)
            end
            if k.lv ~= breakMd.MaxLevel and k.lv == starMd.MaxLevel then --升星
                -- return funcStarup(k)
                return false
            end
            return funcLvup(k)
        end
    end
end

function HeroCache.reddotHeroLockNextStar(pushtype, _args, root, getName, clickarg, doindex, nowaddeds, nowitemss)
    for j, heroData in ipairs(HeroCache.heroInfo) do
        if heroData.id == _args.hero.id and heroData.star >= 13 then
            local localHeroData = g_tab("TAB_Hero", heroData.configid)
            local nowStarData = LocalData.getElevateStarInfo(localHeroData.StarID, heroData.star)
            local starMd = LocalData.getHeroBaseInfo(heroData.configid, heroData.star)
            local breakMd = LocalData.getHeroBreakInfo(localHeroData.BreakID, heroData.breaklv)
            local maxLv = math.min(starMd.Level, breakMd.MaxLevel)
            if nowStarData then
                local starlvlimit = true
                if heroData.star == 17 or heroData.star == 22 then
                    starlvlimit = true
                else
                    local funstarnum10 = function()
                        local num = HeroCache.starNum[10]
                        -- for i,v in ipairs(HeroCache.heroInfo) do
                        --  if v.star >= 10 then
                        --      num = num + 1
                        --  end
                        -- end
                        if num >= 3 then
                            return true
                        end
                    end
                    local funstarnum11 = function()
                        local num1 = HeroCache.starNum[11]
                        local num2 = HeroCache.starNum[10]
                        -- for i,v in ipairs(HeroCache.heroInfo) do
                        --  if v.star >= 11 then
                        --      num1 = num1 + 1
                        --  end
                        --  if v.star >= 10 then
                        --      num2 = num2 + 1
                        --  end
                        -- end



                        if num1 >= 3 and num2 >= 2 + 3 then
                            return true
                        end
                    end
                    local funstarnum12 = function()
                        local num1 = HeroCache.starNum[12]
                        local num2 = HeroCache.starNum[10]
                        -- for i,v in ipairs(HeroCache.heroInfo) do
                        --  if v.star >= 12 then
                        --      num1 = num1 + 1
                        --  end
                        --  if v.star >= 10 then
                        --      num2 = num2 + 1
                        --  end
                        -- end
                        if num1 >= 3 and num2 >= 2 + 3 then
                            return true
                        end
                    end
                    local funcstarnums = function(u_NeedStar)
                        for i, v in ipairs(u_NeedStar) do
                            local uppnum = 0
                            for j, k in ipairs(HeroCache.starNum) do
                                if j >= v[1] then
                                    uppnum = uppnum + k
                                end
                            end
                            if uppnum < v[2] then
                                return false
                            end
                        end
                        return true
                    end
                    if heroData.star >= 10 and heroData.star <= 12 then
                        if funcstarnums(nowStarData.u_NeedStar) then
                            starlvlimit = false
                        end
                    end
                    -- if heroData.star == 10 and funstarnum10() or heroData.star == 11 and funstarnum11() or heroData.star == 12 and funstarnum12() then
                    --  starlvlimit = false
                    -- end
                end
                if heroData.lv >= starMd.Level then
                    if heroData.lv >= maxLv then
                        local star = nil
                        if heroData.lv == maxLv then
                            star = LocalData.elevateStarModel[localHeroData.StarID]
                        end

                        if star and heroData.star < star[#star].StarLevel and not starlvlimit then
                            --可以点击升星操作
                        else
                            -- dump('return')
                            return
                        end
                    end
                elseif LocalData.getHeroBaseInfo(heroData.configid, heroData.star + 1) and starlvlimit == false then --显示升星按钮条件

                else
                    -- dump('return')
                    return
                end
                for u, u_Consume in ipairs(nowStarData.u_Consume2) do
                    if #u_Consume > 0 then
                        if ItemCache.getItemCount(u_Consume[1]) < u_Consume[2] then --材料不足
                            -- dump('return')
                            return
                        end
                    end
                end
                local needHeros = {}
                local nowaddedid = {}
                local nowitemadd = {}
                if doindex and nowaddeds and nowitemss then --指定位置红点，去除已算过消耗
                    nowaddedid = nowaddeds
                    nowitemadd = nowitemss
                end
                for i, u_Consume in ipairs(nowStarData.u_Consume1) do --吃材料
                    local needcheck = true
                    if doindex and doindex ~= i then
                        needcheck = false
                    end
                    if needcheck then
                        if #u_Consume > 0 then
                            local needRace    = u_Consume[1]
                            local needStar    = u_Consume[2]
                            local needNum     = u_Consume[3]
                            local needQuality = u_Consume[4]
                            if needRace == 0 then --本体
                                needHeros[i] = {}
                                for j, k in ipairs(HeroCache.heroInfo) do
                                    if k.lock == 0 and k.configid == heroData.configid and k.id ~= heroData.id and k.star == needStar and (not UISureAgainUnloads:GcheckSureAgain({k.id})) then
                                        if #needHeros[i] < needNum then
                                            if not table.indexOf(nowaddedid, k.id) then
                                                table.insert(needHeros[i], k.id)
                                                table.insert(nowaddedid, k.id)
                                            end
                                        else
                                            break
                                        end
                                    end
                                end
                                if #needHeros[i] < needNum then
                                    -- dump('return')
                                    return
                                end
                            elseif needRace > 5 then --configid
                                needHeros[i] = {}
                                for j, k in ipairs(HeroCache.heroInfo) do
                                    if k.lock == 0 and k.configid == needRace and k.id ~= heroData.id and k.star == needStar and (not UISureAgainUnloads:GcheckSureAgain({k.id})) then
                                        if #needHeros[i] < needNum then
                                            if not table.indexOf(nowaddedid, k.id) then
                                                table.insert(needHeros[i], k.id)
                                                table.insert(nowaddedid, k.id)
                                            end
                                        else
                                            break
                                        end
                                    end
                                end
                                if #needHeros[i] < needNum then
                                    -- dump('return')
                                    return
                                end
                            elseif needRace == -1 then --不限制
                                needHeros[i] = {}
                                for j, k in ipairs(HeroCache.heroInfo) do
                                    if k.lock == 0 and k.id ~= heroData.id and k.star == needStar and g_tab("TAB_Hero", k.configid, 'IsCoreHero') == 0 and (not UISureAgainUnloads:GcheckSureAgain({k.id})) then
                                        if not table.indexOf(nowaddedid, k.id) and #needHeros[i] < needNum then
                                            table.insert(needHeros[i], k.id)
                                            table.insert(nowaddedid, k.id)
                                        end
                                    end
                                end
                                if #needHeros[i] < needNum then --替身
                                    for j, k in ipairs(ItemCache.itemInfo) do
                                        if g_tab("TAB_Item",k.configid,'ItemType') == 1023 and g_tab("TAB_Item",k.configid,'Star') == needStar then
                                            if not nowitemadd[k.id] then --道具叠加
                                                nowitemadd[k.id] = { total = ItemCache.getItemCount(k.configid), use = 0 }
                                            end
                                            for m = 1, nowitemadd[k.id].total - nowitemadd[k.id].use do
                                                if #needHeros[i] < needNum then
                                                    table.insert(needHeros[i], k.configid)
                                                    nowitemadd[k.id].use = nowitemadd[k.id].use + 1
                                                end
                                            end
                                        end
                                    end
                                end
                                if #needHeros[i] < needNum then
                                    -- dump('return')
                                    return
                                end
                            else --特定种族
                                needHeros[i] = {}
                                for j, k in ipairs(HeroCache.heroInfo) do
                                    if k.lock == 0 and needRace == g_tab("TAB_Hero", k.configid, 'HeroRace') and k.id ~= heroData.id and k.star == needStar and g_tab("TAB_Hero", k.configid, 'IsCoreHero') == 0 and (not UISureAgainUnloads:GcheckSureAgain({k.id})) then
                                        if not table.indexOf(nowaddedid, k.id) and #needHeros[i] < needNum then
                                            table.insert(needHeros[i], k.id)
                                            table.insert(nowaddedid, k.id)
                                        end
                                    end
                                end
                                if #needHeros[i] < needNum then --替身
                                    for j, k in ipairs(ItemCache.itemInfo) do
                                        if g_tab("TAB_Item",k.configid,'ItemType') == 1023 and g_tab("TAB_Item",k.configid,'Star') == needStar and g_tab("TAB_Item",k.configid,'HeroRace') == needRace then
                                            if not nowitemadd[k.id] then --道具叠加
                                                nowitemadd[k.id] = { total = ItemCache.getItemCount(k.configid), use = 0 }
                                            end
                                            for m = 1, nowitemadd[k.id].total - nowitemadd[k.id].use do
                                                if #needHeros[i] < needNum then
                                                    table.insert(needHeros[i], k.configid)
                                                    nowitemadd[k.id].use = nowitemadd[k.id].use + 1
                                                end
                                            end
                                        end
                                    end
                                end
                                if #needHeros[i] < needNum then
                                    -- dump('return')
                                    return
                                end
                            end
                        end
                    end
                end
                if doindex then
                    return true, nowaddedid, nowitemadd
                else
                    return true
                end
            end
            break
        end
    end
end

--升星
function HeroCache.reddotHeroStar(pushtype, hero, root, getName, clickarg, doindex, nowaddeds, nowitemss)
    for j, heroData in ipairs(HeroCache.heroInfo) do
        if heroData.id == hero.id then
            local localHeroData = g_tab("TAB_Hero", heroData.configid)
    --         if heroData.star >= 13 then
    --             local isCanLock = false
                -- if  HeroCache.reddotHeroLockNextStar(pushtype,{hero = hero},root,getName,clickarg,doindex,nowaddeds,nowitemss) then
    --                 isCanLock = true
    --                 break
    --             end
    --             return isCanLock
    --         end
            local nowStarData = LocalData.getElevateStarInfo(localHeroData.StarID, heroData.star)
            local starMd = LocalData.getHeroBaseInfo(heroData.configid, heroData.star)
            local breakMd = LocalData.getHeroBreakInfo(localHeroData.BreakID, heroData.breaklv)
            local maxLv = math.min(starMd.Level, breakMd.MaxLevel)
            if nowStarData then
                local starlvlimit = true
                if heroData.star < 10 then
                    starlvlimit = false
                else
                     if heroData.star >= 13 and heroData.star <18 then
                        if not ResonanceCache.lv or ResonanceCache.lv < g_tab("TAB_GlobleValue",10386,"Value") then
                            return false
                        end 
                        
                    elseif heroData.star >= 18 then 
                        if not ResonanceCache.lv or ResonanceCache.lv < g_tab("TAB_GlobleValue",10387,"Value") then
                            return false
                        end 
                    end 
                    if heroData.star == 17 or heroData.star == 22 then
                        starlvlimit = true
                        return starlvlimit
                    end
                   
                    local funstarnum10 = function()
                        local num = HeroCache.starNum[10]
                        -- for i,v in ipairs(HeroCache.heroInfo) do
                        --  if v.star >= 10 then
                        --      num = num + 1
                        --  end
                        -- end
                        if num >= 3 then
                            return true
                        end
                    end
                    print("11111111111111")
                    local funstarnum11 = function()
                        local num1 = HeroCache.starNum[11]
                        local num2 = HeroCache.starNum[10]
                        -- for i,v in ipairs(HeroCache.heroInfo) do
                        --  if v.star >= 11 then
                        --      num1 = num1 + 1
                        --  end
                        --  if v.star >= 10 then
                        --      num2 = num2 + 1
                        --  end
                        -- end



                        if num1 >= 3 and num2 >= 2 + 3 then
                            return true
                        end
                    end
                    local funstarnum12 = function()
                        local num1 = HeroCache.starNum[12]
                        local num2 = HeroCache.starNum[10]
                        -- for i,v in ipairs(HeroCache.heroInfo) do
                        --  if v.star >= 12 then
                        --      num1 = num1 + 1
                        --  end
                        --  if v.star >= 10 then
                        --      num2 = num2 + 1
                        --  end
                        -- end
                        if num1 >= 3 and num2 >= 2 + 3 then
                            return true
                        end
                    end
                    local funcstarnums = function(u_NeedStar)
                        for i, v in ipairs(u_NeedStar) do
                            local uppnum = 0
                            for j, k in ipairs(HeroCache.starNum) do
                                if j >= v[1] then
                                    uppnum = uppnum + k
                                end
                            end
                            if uppnum < v[2] then
                                return false
                            end
                        end
                        return true
                    end
                    if heroData.star >= 10 and heroData.star <= 22 then
                        if funcstarnums(nowStarData.u_NeedStar) then
                            starlvlimit = false
                        end
                    end
                    -- if heroData.star >=13 and  then
                    --      if funcstarnums(nowStarData.u_NeedStar) then
                    --         starlvlimit = false
                    --     end
                    -- end 
                    -- if heroData.star == 10 and funstarnum10() or heroData.star == 11 and funstarnum11() or heroData.star == 12 and funstarnum12() then
                    --  starlvlimit = false
                    -- end
                end
                if heroData.lv >= starMd.Level then
                    if heroData.lv >= maxLv then
                        local star = nil
                        if ResonanceCache.lv and ResonanceCache.lv ~= 0 and ResonanceCache.isResonateHero(heroData.id) then
                            star = LocalData.elevateStarModel[localHeroData.StarID]
                        else    
                            if heroData.lv == maxLv then
                                star = LocalData.elevateStarModel[localHeroData.StarID]
                            end
                        end    

                        if star and heroData.star < star[#star].StarLevel and not starlvlimit then
                            --可以点击升星操作
                        else
                            print(star, heroData.star,starlvlimit,heroData.lv , maxLv,heroData.configid)
                            dump('return1')
                            return
                        end
                    end
                elseif LocalData.getHeroBaseInfo(heroData.configid, heroData.star + 1) and starlvlimit == false then --显示升星按钮条件

                else
                    dump('return2')
                    return
                end
                for u, u_Consume in ipairs(nowStarData.u_Consume2) do
                    if #u_Consume > 0 then
                        if ItemCache.getItemCount(u_Consume[1]) < u_Consume[2] then --材料不足
                            dump('return3')
                            return
                        end
                    end
                end
                local needHeros = {}
                local nowaddedid = {}
                local nowitemadd = {}
                if doindex and nowaddeds and nowitemss then --指定位置红点，去除已算过消耗
                    nowaddedid = nowaddeds
                    nowitemadd = nowitemss
                end
                for i, u_Consume in ipairs(nowStarData.u_Consume1) do --吃材料
                    local needcheck = true
                    if doindex and doindex ~= i then
                        needcheck = false
                    end
                    if needcheck then
                        if #u_Consume > 0 then
                            local needRace    = u_Consume[1]
                            local needStar    = u_Consume[2]
                            local needNum     = u_Consume[3]
                            local needQuality = u_Consume[4]
                            if needRace == 0 then --本体
                                needHeros[i] = {}
                                for j, k in ipairs(HeroCache.heroInfo) do
                                    if k.lock == 0 and k.configid == heroData.configid and k.id ~= heroData.id and k.star == needStar and (not UISureAgainUnloads:GcheckSureAgain({k.id})) then
                                        if #needHeros[i] < needNum then
                                            if not table.indexOf(nowaddedid, k.id) then
                                                table.insert(needHeros[i], k.id)
                                                table.insert(nowaddedid, k.id)
                                            end
                                        else
                                            break
                                        end
                                    end
                                end
                                if #needHeros[i] < needNum then
                                    -- dump('return')
                                    return
                                end
                            elseif needRace > 5 then --configid
                                needHeros[i] = {}
                                for j, k in ipairs(HeroCache.heroInfo) do
                                    if k.lock == 0 and k.configid == needRace and k.id ~= heroData.id and k.star == needStar and (not UISureAgainUnloads:GcheckSureAgain({k.id})) then
                                        if #needHeros[i] < needNum then
                                            if not table.indexOf(nowaddedid, k.id) then
                                                table.insert(needHeros[i], k.id)
                                                table.insert(nowaddedid, k.id)
                                            end
                                        else
                                            break
                                        end
                                    end
                                end
                                if #needHeros[i] < needNum then
                                    -- dump('return')
                                    return
                                end
                            elseif needRace == -1 then --不限制
                                needHeros[i] = {}
                                for j, k in ipairs(HeroCache.heroInfo) do
                                    if k.lock == 0 and k.id ~= heroData.id and k.star == needStar and g_tab("TAB_Hero", k.configid, 'IsCoreHero') == 0 and (not UISureAgainUnloads:GcheckSureAgain({k.id})) then
                                        if not table.indexOf(nowaddedid, k.id) and #needHeros[i] < needNum then
                                            table.insert(needHeros[i], k.id)
                                            table.insert(nowaddedid, k.id)
                                        end
                                    end
                                end
                                if #needHeros[i] < needNum then --替身
                                    for j, k in ipairs(ItemCache.itemInfo) do
                                        if g_tab("TAB_Item",k.configid,'ItemType') == 1023 and g_tab("TAB_Item",k.configid,'Star') == needStar then
                                            if not nowitemadd[k.id] then --道具叠加
                                                nowitemadd[k.id] = { total = ItemCache.getItemCount(k.configid), use = 0 }
                                            end
                                            for m = 1, nowitemadd[k.id].total - nowitemadd[k.id].use do
                                                if #needHeros[i] < needNum then
                                                    table.insert(needHeros[i], k.configid)
                                                    nowitemadd[k.id].use = nowitemadd[k.id].use + 1
                                                end
                                            end
                                        end
                                    end
                                end
                                if #needHeros[i] < needNum then
                                    dump('return4')
                                    return
                                end
                            else --特定种族
                                needHeros[i] = {}
                                for j, k in ipairs(HeroCache.heroInfo) do
                                    if k.lock == 0 and needRace == g_tab("TAB_Hero", k.configid, 'HeroRace') and k.id ~= heroData.id and k.star == needStar and g_tab("TAB_Hero", k.configid, 'IsCoreHero') == 0 and (not UISureAgainUnloads:GcheckSureAgain({k.id})) then
                                        if not table.indexOf(nowaddedid, k.id) and #needHeros[i] < needNum then
                                            table.insert(needHeros[i], k.id)
                                            table.insert(nowaddedid, k.id)
                                        end
                                    end
                                end
                                if #needHeros[i] < needNum then --替身
                                    for j, k in ipairs(ItemCache.itemInfo) do
                                        if g_tab("TAB_Item",k.configid,'ItemType') == 1023 and g_tab("TAB_Item",k.configid,'Star') == needStar and g_tab("TAB_Item",k.configid,'HeroRace') == needRace then
                                            if not nowitemadd[k.id] then --道具叠加
                                                nowitemadd[k.id] = { total = ItemCache.getItemCount(k.configid), use = 0 }
                                            end
                                            for m = 1, nowitemadd[k.id].total - nowitemadd[k.id].use do
                                                if #needHeros[i] < needNum then
                                                    table.insert(needHeros[i], k.configid)
                                                    nowitemadd[k.id].use = nowitemadd[k.id].use + 1
                                                end
                                            end
                                        end
                                    end
                                end
                                if #needHeros[i] < needNum then
                                    dump('return5')
                                    return
                                end
                            end
                        end
                    end
                end
                if doindex then
                    return true, nowaddedid, nowitemadd
                else
                    return true
                end
            end
            break
        end
    end
end

--英雄装备
function HeroCache.reddotHeroEquip(pushtype, hero)

    for j, k in ipairs(HeroCache.heroInfo) do
        local sunData = ResonanceCache.isSunHero(hero.id) 
        if sunData then
            
        else
            if k.id == hero.id then

                for i = 1, 4 do
                    if HeroCache.reddotEquipPart(1, { part = i, equip_hole = k.equip_hole }) then
                        return true
                    end
                end
                for i, v in ipairs(k.equip_hole) do
                    if v ~= 0 and k.star > 9 and HeroCache.reddotDoSoul(1, { id = hero.id, index = i }, nil, nil, nil, true) then
                        -- if k.soul_hole[i] ~= -1  then
                        --  for i_,v_ in ipairs(g_tabSrc("TAB_ForgeLevel")) do
                        --      if i == v_.Position and k.soul_hole[i] == v_.Level  then
                        --          local isTrue = true
                        --          for i__,v__ in ipairs(v_.u_Cost) do
                        --              if ItemCache.getItemCount(v__[1]) < v__[2] then
                        --                  isTrue = false
                        --              end
                        --          end
                        --          if isTrue then
                        --              return true
                        --          end
                        --      end
                        --  end
                        -- else
                        --  for i_,v_ in ipairs(HeroCache.heroInfo) do
                        --      if g_tab("TAB_Hero",v_.configid,"HeroRace") == g_tab("TAB_Hero",heroid,"HeroRace") then
                        --          return true
                        --      end
                        --  end
                        -- end
                        return true

                    end
                end
            end    
            break
        end
    end

    for i = 1, 2 do
        local sunData = ResonanceCache.isSunHero(hero.id) 
        if sunData and not g_isFinishByIndex(sunData.Rune,i) then
            -- return false
        else 
            if HeroCache.reddotHeroRunePart(1, { id = hero.id, runetyp = i }) then
                return true
            end
        end    
    end
    if HeroCache.checkTotemReddot(pushtype, hero) then
        return true
    end

    if HeroCache.reddotStandUp(pushtype,hero) then
        return true
    end
end

function HeroCache.reddotHeroOneKeyEquip(pushtype, heroid)
    for j, k in ipairs(HeroCache.heroInfo) do
        if k.id == heroid then
            for i = 1, 4 do
                if HeroCache.reddotEquipPart(1, { part = i, equip_hole = k.equip_hole }) then
                    return true
                end
            end
            for i, v in ipairs(k.equip_hole) do
                if v ~= 0 and k.star > 9 and HeroCache.reddotDoSoul(1, { id = heroid, index = i }, nil, nil, nil, true) then
                    return true
                end
            end
            break
        end
    end
end

function HeroCache.reddotEquipPart(pushtype, args)
    for m, n in ipairs(ItemCache.itemInfo) do
        local equip = g_tab("TAB_Item", n.configid)
        -- print(equip.ButtonType, n.heroid, equip.ItemType, args.equip_hole[equip.ItemType - 4000])
        local onnil = equip.ButtonType == 1 and n.heroid == 0 and equip.ItemType - 4000 == args.part and args.equip_hole[equip.ItemType - 4000] == 0
        local morescore = equip.ButtonType == 1 and n.heroid == 0 and equip.ItemType - 4000 == args.part and args.equip_hole[equip.ItemType - 4000] > 0 and g_getEquipScore(n.configid) > g_getEquipScore(args.equip_hole[equip.ItemType - 4000])
        if onnil or morescore then
            return true
        end
    end
end

function HeroCache.reddotMainReseach(...)
    local args = { ... }
    if not g_player or #args == 0 then
        return
    end
    local cantouch = false
    local reddotlive = GameUserDefault.getString(args[3] .. '_' .. args[4] .. args[5] .. '_' .. g_player.id)
    if reddotlive == '' then
        cantouch = true
    end
    local entertimes = GameUserDefault.getString("userenter_" .. g_player.id) --[os.date("%j",g_now_time())..'~'..times)]
    if reddotlive ~= '' and entertimes ~= '' then
        local reddotliveArr = string.split(reddotlive, '~')
        local entertimesArr = string.split(entertimes, '~')
        if tonumber(reddotliveArr[2]) < tonumber(entertimesArr[2]) then
            cantouch = true
        end
    end

    if cantouch then
        for i, v in ipairs(g_tabSrc("TAB_ElevateStar")) do
            if (v.StarLevel == 4 or v.StarLevel == 5) and #v.u_Consume1[1] > 1 then
                local haveNum, needNum = UIResearch:getRiseNum(v)
                if haveNum >= needNum then
                    return true
                end
            end
        end
    end
end

-- 种族红点
function HeroCache.reddotRaceReseach(pushtype, race)
    for i, v in ipairs(g_tabSrc("TAB_ElevateStar")) do
        if v.StarLevel == 4 or v.StarLevel == 5 then
            if race == 6 then
                if (v.StarLevel == 4 or v.StarLevel == 5) and #v.u_Consume1[1] > 1 then
                    local haveNum, needNum = UIResearch:getRiseNum(v)
                    if haveNum >= needNum then
                        return true
                    end
                end
            else
                for j, k in ipairs(HeroCache.heroInfo) do
                    if k.configid == v.StarID and k.star == v.StarLevel and g_tab('TAB_Hero', k.configid, 'HeroRace') == race then
                        if (v.StarLevel == 4 or v.StarLevel == 5) and #v.u_Consume1[1] > 1 then
                            local haveNum, needNum = UIResearch:getRiseNum(v)
                            if haveNum >= needNum then
                                return true
                            end
                        end
                    end
                end
            end
        end
    end
end

function HeroCache.reddotReseach(pushtype, _type)
    if _type == 1 then
        return true
    else
        return false
    end
end

function HeroCache.reddotRaceHero(pushtype, args)
    local haveNum, needNum = UIResearch:getRiseNum(args.riseHero)
    if haveNum >= needNum and args.nowNum < args.needNum then
        return true
    end
end


-- 英雄印记
function HeroCache.reddotHeroRunePart(pushtype, args)
    local heroData = HeroCache.getHeroInfo(args.id)
    local sunData = ResonanceCache.isSunHero(args.id)
    if sunData and not g_isFinishByIndex(sunData.Rune,args.runetyp) then
        return false
    end    
    if heroData then
        local localHeroData = g_tab("TAB_Hero", heroData.configid)
        local u_Rune = localHeroData.u_Rune

        if not u_Rune[args.runetyp] then
            return
        end
        local runeType = u_Rune[args.runetyp][1]
        local needHeroLv = u_Rune[args.runetyp][2]
        local needHeroStar = u_Rune[args.runetyp][3]
        if heroData.lv < needHeroLv or heroData.star < needHeroStar then
            return
        end
        local runeConfigid = ItemCache.getItemInfo(heroData.rune_hole[args.runetyp])
        if runeConfigid and runeConfigid ~= 0 then
            return
        end

        for i, v in ipairs(ItemCache.itemInfo) do
            local itemData = g_tab("TAB_Item", v.configid)
            if itemData.ButtonType == 4 and v.heroid == 0 then
                return true
            end
        end
    end
end

-- 附灵
function HeroCache.reddotSoulTab(pushtype, heroid)
    local sunData = ResonanceCache.isSunHero(heroid) 
    if sunData then
        return false
    end    
    for i = 1, 4 do
        if HeroCache.reddotDoSoul(1, { id = heroid, index = i }, nil, nil, nil, true) then
            return true
        end
    end
end

-- 附灵升级红点
function HeroCache.reddotDoSoul(pushtype, args, root, getName, clickarg, _args)
    local sunData = ResonanceCache.isSunHero(id) 
    if sunData then
        return false
    end  
    local id = args.id
    local index = args.index
    local heroData = HeroCache.getHeroInfo(id)
    if not heroData then
        return
    end
    local soul = heroData.soul_hole[index]
    -- dump(heroData,index)
    local skillLv = heroData.fixed_skill[index].lv
    local u_Skill = g_tab("TAB_Hero", heroData.configid, "u_SkillID")
    if not u_Skill then
        return
    end
    local skill = u_Skill[index]
    local all = {}
    for i, v in ipairs(g_tabSrc("TAB_Skill")) do
        if v.GroupID == skill then
            table.insert(all, v)
        end
    end
    if skillLv >= #all then
        return --满级
    end
    if soul == -1 then --未解锁
        -- if _args then --该附灵未解锁或可升级红点时
        --  return true
        -- else
        --  return
        -- end
        local isCanLock = false
        -- for i,v in ipairs(heroData.equip_hole) do
            if heroData.equip_hole[index]~=0 and g_tab("TAB_Item",heroData.equip_hole[index],"Quality") >=5 and HeroCache.checkRaceHeroRedDot(0,{configid = heroData.configid,index = index}) then
            isCanLock = true
        end


        -- end
        return isCanLock
    end
    local costdata = {}
    for i, v in ipairs(g_tabSrc("TAB_ForgeLevel")) do
        if index == v.Position and v.Level == heroData.soul_hole[index] then
            costdata = v
            break
        end
    end
    if not next(costdata) then --没有消耗  无红点
        return false
    end
    local equilData = g_tab("TAB_Item", heroData.equip_hole[index])
    if not equilData then
        return
    end


    local isTrue = true
    if #costdata.u_Cost == 0 then
        return false
    end
    for i, v in ipairs(costdata.u_Cost) do
        if ItemCache.getItemCount(v[1]) < v[2] then
            return
        end
    end
    local costdata2 = {}
    for i, v in ipairs(g_tabSrc("TAB_ForgeLevel")) do
        if index == v.Position and v.Level == heroData.soul_hole[index] + 1 then
            costdata2 = v
            break
        end
    end
    if not next(costdata2) then --没有消耗  无红点
        return false
    end
    if equilData.Quality < costdata2.EffQuality then
        return
    end
    if equilData.Star < costdata2.EffStar then
        return
    end
    return true
end

-- 附灵解锁红点
function HeroCache.checkRaceHeroRedDot(pushtype, args, root, getName, clickarg, _args)
    local race = g_tab("TAB_Hero", args.configid, "HeroRace")
    -- for i=1,2 do
    --     print(i)
    -- end
    local sunData = ResonanceCache.isSunHero(args.id) 
    if sunData then
        return false
    end    
    local Lock = {}
    for i, v in ipairs(g_tabSrc("TAB_ForgeOpen")) do
        if v.HeroRace == race then
            table.insert(Lock, v)
        end
    end
    for i, v in ipairs(HeroCache.heroInfo) do
        if race == g_tab("TAB_Hero", v.configid, "HeroRace") and v.star == Lock[args.index].u_Cost[1][2] then
            return true
        end
    end
    --检查替身
    for i, v in ipairs(ItemCache.itemInfo) do
        local itemData = g_tab("TAB_Item", v.configid)
        if itemData.ItemType == 1023 and itemData.Star == Lock[args.index].u_Cost[1][2] and itemData.HeroRace == race then
            return true
        end
    end
    return false
end

function HeroCache.aidreddot(pushtype, heroInfo)
    local isenoughero = false
    local isenougitem = false
    if heroInfo.starid >=14 and heroInfo.star < g_tab("TAB_GlobleValue",10388,"Value") then
        return false
    end    
    for i, v in ipairs(g_tabSrc("TAB_AidProject")) do
        if v.GroupId == g_tab("TAB_Hero", heroInfo.configid, "AidProject") and v.StarId == heroInfo.starid + 1 then
            if #v.u_Consume1 >= 1 then
                for j, k in ipairs(v.u_Consume1) do
                    local data = {}
                    data.configid = heroInfo.configid
                    data.id = heroInfo.id
                    data.star = k[2]
                    data.count = k[3]
                    isenoughero = HeroCache.isHeroenough(data)
                end
            else
                isenoughero = true
            end
            if #v.u_Consume2 >= 1 then
                for j, k in ipairs(v.u_Consume2) do
                    local data = {}
                    data.configid = k[1]
                    data.count = k[2]
                    isenougitem = HeroCache.isItemenough(data)
                end
            end
            return isenougitem and isenoughero
        end
    end
end

function HeroCache.aidhaveSkill(pushtype, heroInfo)
    local tree = 1
    if heroInfo.starid > 14 then
        tree = 2
    end
    for i, v in ipairs(g_tabSrc("TAB_AidProject")) do
        if v.GroupId == g_tab("TAB_Hero",heroInfo.configid,"AidProject") and #v.u_Skill >= 1 and v.StarId <= heroInfo.starid and v.Tree == tree then
            if heroInfo.aid_skill_index[v.StarId] and heroInfo.aid_skill_index[v.StarId] == 0 then
                return true
            end
        end
    end
end



function HeroCache.isItemenough(needItem)
    if ItemCache.getItemCount(needItem.configid) >= needItem.count then
        return true
    end
end

function HeroCache.isHeroenough(needHero)
    local heroNum = 0
    if needHero.configid then
        for i, v in ipairs(HeroCache.heroInfo) do
            if v.star == needHero.star and v.configid == needHero.configid and v.id ~= needHero.id  and not UISureAgainUnloads:GcheckSureAgain({v.id}) then
                heroNum = heroNum + 1
            end
        end
        if needHero.count <= heroNum then
            return true
        else
            return false
        end
    else
        return true
    end
end

function HeroCache.checkTotemReddot(pushtype, hero)
    local herodata = hero
    if g_tab("TAB_GlobleValue",10270,"Value") > g_player.levelid or g_tab("TAB_GlobleValue",10271,"Value") >herodata.star then
        return false
    end

    if CardCache.info and next(CardCache.info) then
        for i, v in ipairs(CardCache.info) do
            if v.heroid == 0 and hero.totemid and hero.totemid == 0 then
                return true
            end
        end
        if HeroCache.checkTotemLeveUp(pushtype, hero) then
            return true
        end
    end
end

function HeroCache.reddotStrongerRefer()
    for i, v in ipairs(g_tabSrc('TAB_RecommendLineup')) do
        if HeroCache.reddotStrongerReferType(1, i) then
            return true
        end
    end
end

function HeroCache.reddotStrongerReferType(pushtype, rtype)
    local v = g_tab('TAB_RecommendLineup', rtype)
    local ehide = false
    for t, b in ipairs(v.u_LineupHero) do
        if table.indexOf(ActivityCache.gethandbookData(), b) then
            ehide = true
            break
        end
    end
    if ehide then
        return
    else
    end
    local recommend = HeroCache.recommendHero[rtype]
    if not recommend then
        return
    end
    local havenum = 0
    for i_, v_ in ipairs(v.u_LineupHero) do
        if HandbookCache.getBookvalueByKV(v_, 'getreward') ~= nil then
            havenum = havenum + 1
        end
    end
    for i_, v_ in ipairs(v.u_reward) do
        if g_isFinishByIndex(recommend, i_) then

        elseif havenum >= v.u_reward[i_][1] then
            return true
        end
    end
end

function HeroCache.checkTotemLeveUp(pushtype, hero)
    local totmeid = hero.totemid
    if not totmeid or totmeid == 0 then
        print(totmeid, "1111")
        return false
    end
    local cardData = CardCache.getCard(totmeid)
    local gradeData = {}
    local levelData = {}
    local nextLevelData = {}
    for i, v in ipairs(g_tabSrc("TAB_TotemGrade")) do
        if v.Type == cardData.configid and v.Grade == cardData.grade then
            gradeData = v
        end
    end
    for i, v in ipairs(g_tabSrc("TAB_TotemLevel")) do
        if v.Type == cardData.configid and v.Level == cardData.lv then
            levelData = v
        end
        if v.Type == cardData.configid and v.Level == cardData.lv + 1 then
            nextLevelData = v
        end
    end
    if not next(nextLevelData) then
        return false
    end
    local isCanLevel = true
    if cardData.lv == gradeData.MaxLevel then
        for i, v in ipairs(gradeData.u_Cost) do
            if v[2] > ItemCache.getItemCount(v[1]) then
                isCanLevel = false
            end
        end
        if not next(gradeData) then
            isCanLevel = false
        end
        print(totmeid, isCanLevel, "2222")
        return isCanLevel
    else

        for i, v in ipairs(levelData.u_Cost) do
            if v[2] > ItemCache.getItemCount(v[1]) then
                isCanLevel = false
            end
        end
        if not next(levelData) then
            isCanLevel = false
        end

        print(totmeid, isCanLevel, "3333")
        return isCanLevel
    end
end

function HeroCache.reddotExclusive(pushtype, hero)
    if g_player.lv >= g_tab('TAB_GlobleValue', 10295, 'Value') and hero.star >= g_tab('TAB_GlobleValue', 10296, 'Value') then
        if HeroCache.reddotExclusiveActive(pushtype, hero) then
            return true
        end
        if HeroCache.reddotExclusiveUpper(pushtype, hero) then
            return true
        end
    end
end
function HeroCache.reddotFollower(pushtype, hero)
    if hero.attendant.grade < #g_tabSrc("TAB_Follower") - 1 then
        for i ,v in ipairs(g_tabSrc("TAB_Follower")) do
            if v.Lv == hero.attendant.grade then
                for m, n in ipairs(v.u_Cost) do
                    if ItemCache.getItemCount(n[1]) < n[2] then
                        return false
                    end
                end
            end
        end
        return true
    end
    return false
end
function HeroCache.reddotExclusiveActive(pushtype, hero)
    if hero.exclusive_id > 0 then
        return
    end
    for i, v in ipairs(g_tabSrc('TAB_Exclusive')) do
        if v.Hero == hero.configid then
            if ItemCache.getItemCount(v.u_ActivateCost[1]) >= v.u_ActivateCost[2] then
                return true
            end
        end
    end
end

function HeroCache.reddotExclusiveUpper(pushtype, hero)
    if hero.exclusive_id > 0 then
        local getExclsGrade = function(config, grade)
            for i, v in ipairs(g_tabSrc('TAB_ExclusiveGrade')) do
                if v.Type == config and v.Grade == grade then
                    return v
                end
            end
        end
        local getExclsLevel = function(config, level)
            for i, v in ipairs(g_tabSrc('TAB_ExclusiveLevel')) do
                if v.LvType == g_tab('TAB_Exclusive', config, 'LvType') and v.Level == level then
                    return v
                end
            end
        end
        local getMaxExclsGrade = function(config)
            local grade = 0
            for i, v in ipairs(g_tabSrc('TAB_ExclusiveGrade')) do
                if v.Type == config then
                    if v.Grade > grade then
                        grade = v.Grade
                    end
                end
            end
            return grade
        end
        local exclusive = ExclusiveCache.getExclusive(hero.exclusive_id)
        if exclusive and exclusive.id > 0 then
            local levelcfg = getExclsLevel(exclusive.configid, exclusive.level)
            local gradecfg = getExclsGrade(exclusive.configid, exclusive.grade)
            local maxgrade = getMaxExclsGrade(exclusive.configid)
            local u_cost
            if hero.star < gradecfg.HeroStar then
                return
            end
            if exclusive.level < gradecfg.MaxLevel then
                u_cost = levelcfg.u_Cost
            elseif exclusive.grade < maxgrade then
                u_cost = gradecfg.u_Cost
            end
            if u_cost then
                for i, v in ipairs(u_cost) do
                    if ItemCache.getItemCount(v[1]) < v[2] then
                        return
                    end
                end
                return true
            end
        end
    end
end

return HeroCache