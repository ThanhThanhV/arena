local TowerPurgatoryCache = {}

TowerPurgatoryCache.TowerPurInfo = {}
TowerPurgatoryCache.count = 0
TowerPurgatoryCache.buycount = 0
TowerPurgatoryCache.curlayer = 0
TowerPurgatoryCache.occlist = {}

TowerPurgatoryCache.star1 = {}
TowerPurgatoryCache.star2 = {}
TowerPurgatoryCache.allStar = 0
TowerPurgatoryCache.getid_1 = {}
TowerPurgatoryCache.getid_2 = {}
TowerPurgatoryCache.activation = 0
function TowerPurgatoryCache.initData(reader)
    TowerPurgatoryCache.count = reader.count
    TowerPurgatoryCache.buycount = reader.buycount
    TowerPurgatoryCache.curlayer = reader.curlayer
    TowerPurgatoryCache.occlist = {}
    for i,v in ipairs(reader.occlist) do
        local data = {}
        data.playerid = v.playerid
        data.name = v.name
        if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
            data.name = g_name_decode(v.name)
        end 
        data.lv = v.lv
        data.headframe = v.headframe
        data.headid = v.headid
        data.modelid = v.modelid
        data.fightpower = v.fightpower
        data.layer = v.layer

        table.insert( TowerPurgatoryCache.occlist,data)
    end
end

function TowerPurgatoryCache.initTask(reader)
    TowerPurgatoryCache.activation = reader.activation
    TowerPurgatoryCache.allStar = reader.starnum
    TowerPurgatoryCache.getid_1 = {}
    TowerPurgatoryCache.getid_2 = {}
    for i,v in ipairs(reader.getid_1) do
        table.insert( TowerPurgatoryCache.getid_1, v )
    end
    for i,v in ipairs(reader.getid_2) do
        table.insert( TowerPurgatoryCache.getid_2, v )
    end
end

function TowerPurgatoryCache.initStar( reader )
    TowerPurgatoryCache.star1 = {}
    TowerPurgatoryCache.star2 = {}
    for i,v in ipairs(reader.star_1) do
        table.insert( TowerPurgatoryCache.star1,v )
    end
    for i,v in ipairs(reader.star_2) do
        table.insert( TowerPurgatoryCache.star2,v )
    end
end

function TowerPurgatoryCache.onMessage(msgId,reader)
    
    if msgId == msg_pb.MSGID_TOWER_PURGATORY_OPEN_RESP  then
        if reader.returncode == 0 then
            -- printLog(reader)
            TowerPurgatoryCache.initData(reader)
        end
    elseif msgId == msg_pb.MSGID_TOWER_PURGATORY_STAR_RESP then
        if reader.returncode == 0 then
            -- printLog(reader)
            TowerPurgatoryCache.initStar(reader)
        end
    elseif msgId == msg_pb.MSGID_TOWER_PURGATORY_TASKOPEN_RESP then
        if reader.returncode == 0 then
            -- printLog(reader)
            TowerPurgatoryCache.initTask(reader)
        end
    elseif msgId == msg_pb.MSGID_TOWER_PURGATORY_OCC_RESP then  
        local data = {}
        data.playerid = reader.occ.playerid
        data.name = reader.occ.name
        if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
            data.name = g_name_decode(reader.occ.name)
        end 
        data.lv = reader.occ.lv
        data.headframe = reader.occ.headframe
        data.headid = reader.occ.headid
        data.modelid = reader.occ.modelid
        data.fightpower = reader.occ.fightpower
        data.layer = reader.occ.layer
  
        for i,v in ipairs(TowerPurgatoryCache.occlist) do
            if v.layer == data.layer then
                TowerPurgatoryCache.occlist[i] = data
                break
            end
        end
    end
end

function TowerPurgatoryCache.reddotPurTower()
    if g_player.tower_process < g_tab("TAB_GlobleValue",10147,"Value") then
        return
    end
    if TowerPurgatoryCache.count > 0 then
        return true
    end
    if TowerPurgatoryCache.checkReddot() then
        return true
    end
    if TowerPurgatoryCache.reddotTowerPurShop() then
        return true
    end
end

function TowerPurgatoryCache.reddotTowerPurShop()
   local goods = ShopCache.getShopData(21).goods
    local ishasGoods = true
    for i,v in ipairs(goods) do
        if v.max_buy ~= 0 and v.max_buy - v.buy_count <= 0 then
            
        else
            ishasGoods = false
            break
        end
    end
    if ishasGoods then
       return false
    end
    local reddotalive = GameUserDefault.getString('UITowerPurgatory'..'_'..'Button_rewards'..'_'..g_player.id)
    local enters = reddotalive == '' or tonumber(reddotalive) ~= tonumber(os.date("%j",g_now_time()))
    if enters then
        return true
    end
end

function TowerPurgatoryCache.checkReddot( ... )
    for i,v in ipairs(g_tabSrc("TAB_PurgatoryPrice")) do
        if v.Type == 1 and 
            TowerPurgatoryCache.allStar >= v.Star and 
            not table.indexOf(TowerPurgatoryCache.getid_1, v.Index) then
            return true
        end
        if v.Type == 2 and 
            TowerPurgatoryCache.allStar >= v.Star and 
            TowerPurgatoryCache.activation ~= 0 and 
            not table.indexOf(TowerPurgatoryCache.getid_2, v.Index) then
            return true
        end
    end
end

function TowerPurgatoryCache.reddotPriceType(pushtype, argtype)
    for i,v in ipairs(g_tabSrc("TAB_PurgatoryPrice")) do
        if argtype == 1 and 
            v.Type == argtype and 
            TowerPurgatoryCache.allStar >= v.Star and 
            not table.indexOf(TowerPurgatoryCache.getid_1, v.Index) then
            return true
        end
        if argtype == 2 and 
            v.Type == argtype and 
            TowerPurgatoryCache.allStar >= v.Star and 
            TowerPurgatoryCache.activation ~= 0 and 
            not table.indexOf(TowerPurgatoryCache.getid_2, v.Index) then
            return true
        end
    end
end

return TowerPurgatoryCache