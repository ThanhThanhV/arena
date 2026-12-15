local UISupremeFinalReward = class("UISupremeFinalReward",UIBase)

function UISupremeFinalReward:onInit()
    self.csbPath = "res/ccs/UISupremeFinalReward.csb"
    self:createNode()
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_162.png",self)
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.RankNum = {
        "number_1.png",
        "number_2.png",
        "number_3.png"
    }
    self.ListView_first = g_seekWidgetByName(self._root,"ListView_first")
    self.Panel_get_item = g_seekWidgetByName(self._root,"Panel_get_item")
    self.Panel_goods_1 = g_seekWidgetByName(self._root,"Panel_goods_1")

    if self._args.top == 1 then
        self:showrank()
    elseif self._args.top == 2 then
        NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_FINAL_RANK_REQ)
    end
end

function UISupremeFinalReward:onMessage(msgId, reader)
    if msgId == msg_pb.MSGID_TOPCOMPETITION_FINAL_RANK_RESP and reader.returncode == 0 then
        self:showrank()
    end
end

function UISupremeFinalReward:showrank()
    self.data = {}
    for i,v in ipairs(g_tabSrc("TAB_StageFinReward")) do
        if v.Type == 1 then
            table.insert(self.data, v)
        end
    end
    self:stopAllActions()
    self.ListView_first:removeAllChildren()
    g_createListViewItem(self,self.ListView_first,1,self.data,self.Panel_get_item,handler(self,self.updateItem),#self.data)

    local myranknum = 0
    if self._args.top == 1 then
        myranknum = TopCompetitionCache._myrank
    elseif self._args.top == 2 then
        for i,v in ipairs(TopCompetitionCache.final.ranks) do
            if v.playerid == g_player.id then
                myranknum = i
                break
            end
        end
    end

    local myrank = nil
    for i,v in ipairs(self.data) do
        if myranknum > 0 and myranknum <= v.u_Range[2] then
            myrank = v
            break
        end
    end
    self.nodes.ListView_mine_reward:removeAllChildren()
    if self._args.top == 1 then
        self.nodes.Text_mine_num:setString(string.format(g_getStrById(3047), ''))
    else
        self.nodes.Text_mine_num:setString(string.format(g_getStrById(3132), ''))
    end
    if myrank then
        self.nodes.Text_num_1:setString(myranknum)
        for i,v in ipairs(myrank.u_Reward) do
            local cell = self.Panel_goods_1:clone()
            local netData = {}
            netData.configid = v[1]
            netData.count = v[2]
            -- cell:setScaleX(-1)
            local nitem = G_ItemAll:icon({configid = v[1],netData = netData})
            cell:addChild(nitem)
            g_showItemTips(cell,{configid = v[1]})
            self.nodes.ListView_mine_reward:pushBackCustomItem(cell)
        end
    else
        self.nodes.Text_num_1:setString(g_getStrById(624))
    end
end


function UISupremeFinalReward:updateItem(item)
    local data = item.data
    local Image_reward_rank = g_seekWidgetByName(item,"Image_rank")
    local Text_reward_rank = g_seekWidgetByName(item,"Text_num")
    local ListView_reward = g_seekWidgetByName(item,"ListView_reward")
    -- ListView_reward:setScaleX(-1)
    if data.u_Range[1]  <=3 then
        Image_reward_rank:show()
        Text_reward_rank:hide()
        Image_reward_rank:loadTexture(self.RankNum[ data.u_Range[1] ],1)
    else
        Image_reward_rank:hide()
        Text_reward_rank:show()
        Text_reward_rank:setString(data.u_Range[1].."-"..data.u_Range[2])
    end
    for i,v in ipairs(data.u_Reward) do
        local cell = self.Panel_goods_1:clone()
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

return UISupremeFinalReward