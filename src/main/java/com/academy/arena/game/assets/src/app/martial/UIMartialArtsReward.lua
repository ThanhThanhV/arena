local UIMartialArtsReward = class("UIMartialArtsReward",UIBase)

function UIMartialArtsReward:onInit()
    self.csbPath = "res/ccs/UIMartialArtsReward.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_35.png",self)
    self.Panel_get_item = g_seekWidgetByName(self._root,"Panel_get_item")
    self.ListView_rank_reward = g_seekWidgetByName(self._root,"ListView_rank_reward")

    self.Text_notice = g_seekWidgetByName(self._root,"Text_notice")
    --my
    self.Text_rank_all_my = g_seekWidgetByName(self._root,"Text_rank_all_my")
    self.ListView_reward_my = g_seekWidgetByName(self._root,"ListView_reward_my")
    self.Image_rank_all_my = g_seekWidgetByName(self._root,"Image_rank_all_my")
    self.week = os.date("%w",g_now_time())
    self.isActiveOpen = false
    if tonumber(self.week) == 6 or tonumber(self.week) == 0 then
        self.isActiveOpen = true
    end
    self.Panel_goods = g_seekWidgetByName(self._root,"Panel_goods")
    self.RankNum = {
        "number_1.png",
        "number_2.png",
        "number_3.png"
    }
    self.data = g_tabSrc("TAB_WarArenaRank")
    
    g_createListViewItem(self,self.ListView_rank_reward,1,self.data,self.Panel_get_item,handler(self,self.updateItem),#self.data)
    if ZoneCache.myRank <=3 and ZoneCache.myRank ~= 0 then
        self.Text_rank_all_my:hide()
        self.Image_rank_all_my:loadTexture(self.RankNum[ZoneCache.myRank],1)
    else
        self.Text_rank_all_my:setString(ZoneCache.myRank)
        self.Image_rank_all_my:hide()
    end
    if not self.isActiveOpen or ZoneCache.myRank >1000 then
        self.Text_rank_all_my:setString(g_getStrById(1924))
        self.Text_rank_all_my:show()
        self.Image_rank_all_my:hide()
        self.ListView_reward_my:hide()
    end
    if ZoneCache.myRank <=1000 and ZoneCache.myRank >0 then
        for i,v in ipairs(g_tabSrc("TAB_WarArenaRank")) do
            if ZoneCache.myRank >= v.RankMin and ZoneCache.myRank <= v.RankMax then
                local  dataValue= {}
                for k,p in ipairs(g_tabSrc("TAB_Drop")) do
                    if p.DropID == v.DropId then
                        -- dataValue = p
                        -- break
                        table.insert( dataValue,p )
                    end
                end
                local award = {}
                for i_,v_ in ipairs(v.u_Show) do
                    local data = {}
                    data.configid = v_[1]
                    data.count = v_[2]
                    table.insert( award,data )
                end
                for i,v in ipairs(award) do
                    local item = self.Panel_goods:clone()
                   
                    local nitem = G_ItemAll:icon({configid = v.configid,netData = v})
                    item:addChild(nitem)
                    g_showItemTips(item,{configid = v.configid})
                    self.ListView_reward_my:pushBackCustomItem(item)
                end
                break
            end
        end
    end
    
end

function UIMartialArtsReward:updateItem(item)
    local data = item.data
    local Image_rank = g_seekWidgetByName(item,"Image_rank")
    local Text_rank = g_seekWidgetByName(item,"Text_rank")
    local ListView_reward = g_seekWidgetByName(item,"ListView_reward")
    if data.RankMin == data.RankMax then
        Text_rank:hide()
        Image_rank:loadTexture(self.RankNum[data.RankMax],1)
    else
        Image_rank:hide()
        Text_rank:setString(data.RankMin.."-"..data.RankMax )
    end
    -- for i,v in ipairs(data.u_Awards) do
    --     local item = self.Panel_goods:clone()
    --     local d = {}
    --     d.configid = v[1]
    --     d.count = v[2]
    --     local nitem = G_ItemAll:icon({configid = v[1],netData = d})
    --     item:addChild(nitem)
    --     g_showItemTips(item,{configid = v[1]})
    --     ListView_reward:pushBackCustomItem(item)
    -- end
    local  dataValue= {}
    for k,p in ipairs(g_tabSrc("TAB_Drop")) do
        if p.DropID == data.DropId then
            -- dataValue = p
            -- break
            table.insert( dataValue,p )
        end
    end
    local award = {}
    for i_,v_ in ipairs(data.u_Show) do
        local data = {}
        data.configid = v_[1]
        data.count = v_[2]
        table.insert( award,data )
    end
    for i,v in ipairs(award) do
        local item = self.Panel_goods:clone()
       
        local nitem = G_ItemAll:icon({configid = v.configid,netData = v})
        item:addChild(nitem)
        g_showItemTips(item,{configid = v.configid})
        ListView_reward:pushBackCustomItem(item)
    end
end

return UIMartialArtsReward