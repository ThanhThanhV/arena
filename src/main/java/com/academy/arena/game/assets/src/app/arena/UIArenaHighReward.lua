local UIArenaHighReward = class("UIArenaHighReward",UIBase)

function UIArenaHighReward:onInit()
    self.csbPath = "res/ccs/UIArenaHighReward.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.RankNum = {
        "number_1.png",
        "number_2.png",
        "number_3.png"
    }
    self.ListView_rank_reward = g_seekWidgetByName(self._root,"ListView_rank_reward")
    self.Panel_get_item = g_seekWidgetByName(self._root,"Panel_get_item")
    self.Panel_goods = g_seekWidgetByName(self._root,"Panel_goods")

    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_60.png",self)
    self.data = g_tabSrc("TAB_ChampionReward")
    g_createListViewItem(self,self.ListView_rank_reward,1,self.data,self.Panel_get_item,handler(self,self.updateItem),#self.data)
end


function UIArenaHighReward:updateItem(item)
    local data = item.data
    local Image_reward_rank = g_seekWidgetByName(item,"Image_rank")
    local Text_reward_rank = g_seekWidgetByName(item,"Text_rank")
    local ListView_reward = g_seekWidgetByName(item,"ListView_reward")
    -- ListView_reward:setScaleX(-1)
    if data.u_Rank[1]  <=3 then
        Image_reward_rank:show()
        Text_reward_rank:hide()
        Image_reward_rank:loadTexture(self.RankNum[ data.u_Rank[1] ],1)
    else
        Image_reward_rank:hide()
        Text_reward_rank:show()
        Text_reward_rank:setString(data.u_Rank[1].."-"..data.u_Rank[2])
    end
    local drop = {}
    for i,v in ipairs(g_tabSrc("TAB_Drop")) do
        if v.DropID == data.DropId then
            table.insert( drop,v )
        end
    end
    for i,v in ipairs(data.u_Show) do
        local cell = self.Panel_goods:clone()
        local netData = {}
        netData.configid = v[1]
        netData.count = v[2]
        -- cell:setScaleX(-1)
        local nitem = G_ItemAll:icon({configid = v[1],netData = netData})
        cell:addChild(nitem)
        g_showItemTips(cell,{configid = v[1]})
        ListView_reward:pushBackCustomItem(cell)
    end

end

return UIArenaHighReward