local UIMyHeroFollowerResolve = class("UIMyHeroFollowerResolve", UIBase)

function UIMyHeroFollowerResolve:onInit()
    self.csbPath = "res/ccs/UIMyHeroFollowerResolve.csb"
    self:createNode()
    self.heroData = self._args.heroData
    g_seekWidgetByName(self._root, "Panel_touch", handler(self, self.close))
    self.ListView_1 = g_seekWidgetByName(self._root, "ListView_1")
    self.ListView_3 = g_seekWidgetByName(self._root, "ListView_3")
    self.Text_tips = g_seekWidgetByName(self._root, "Text_tips")
    self.Text_tips = g_createRichLabelByCopy(self.Text_tips, "")

    self.Text_tips:setString(string.format(g_getStrById(4083),
        g_tab("TAB_Hero", self.heroData.configid, "s_Name")))
    self.Text_tips:setContentSize(600, 0)
    self.Text_tips:ignoreContentAdaptWithSize(false)
    -- self.Text_tips:formatText()

    self.cost = g_tab("TAB_Follower", self.heroData.attendant.grade + 1, "u_ReturnCost")
    dump(self.cost)
    self.ListView_3:hide()
    self.Panel_item_show = g_seekWidgetByName(self._root, "Panel_item_show")
    self.Button_sure = g_seekWidgetByName(self._root, "Button_Sure", handler(self, self.sure))
    self.Image_cost_item = g_seekWidgetByName(self.Button_sure, "Image_cost_item"):hide()
    g_loadTextureByCode(self.Image_cost_item, "res/icon/Item/item_" .. self.cost[1][1] .. ".png", self)
    self.Text_sure = g_seekWidgetByName(self.Button_sure, "Text_sure"):hide()
    self.Text_num = g_seekWidgetByName(self.Button_sure, "Text_num"):hide()
    self.Text_num:setString(self.cost[1][2])
    self.Text_sure_again = g_seekWidgetByName(self.Button_sure, "Text_sure_again")
    
    self.Button_Close = g_seekWidgetByName(self._root, "Button_Close", handler(self, self.close))

    self:drawReward()
    self.time = g_server_time + 3
end

function UIMyHeroFollowerResolve:update()
    if self.time > g_server_time then
        g_gray(self.Button_sure)
        self.Text_sure_again:setString(string.format(g_getStrById(4277), self.time - g_server_time))
    else
        g_disGray(self.Button_sure)
        self.Text_sure_again:hide()
        self.Text_num:show()
        self.Image_cost_item:show()
        self.Text_sure:show()
        -- self.Text_sure:setString(g_getStrById(4084))
    end
end

function UIMyHeroFollowerResolve:drawReward()
    local reward = {}
    reward = g_tab("TAB_Follower", self.heroData.attendant.grade + 1, "u_Return")
    for i, v in ipairs(reward) do
        local item = self.Panel_item_show:clone()
        local data = {}
        data.configid = v[1]
        data.count = v[2]
        local nitem = G_ItemAll:icon({ configid = data.configid, netData = data })
        item:addChild(nitem)
        g_showItemTips(item, data)
        self.ListView_1:pushBackCustomItem(item)
    end
end

function UIMyHeroFollowerResolve:sure()

    for i,v in ipairs(self.cost) do
        if v[2]> ItemCache.getItemCount(v[1]) then
            return g_openDlgWithName("UIGetAway", nil, { v[1] })
        end
    end
    local reader = hero_pb.MSG_HERO_ATTENDANT_RECYCLE_REQ()
    reader.hero_id = self.heroData.id
    NetWorkManager.sendMsg(msg_pb.MSGID_HERO_ATTENDANT_RECYCLE_REQ, reader)
end

function UIMyHeroFollowerResolve:onMessage(msgId, reader)
    if msgId == msg_pb.MSGID_HERO_ATTENDANT_RECYCLE_RESP then
        if reader.returncode == 0 then
            dump(reader.returncode)
            if g_manager:find("UIMyHeroFollower") then
                g_manager:find("UIMyHeroFollower"):updateHeroInfo()
            end
            g_award(reader)
            self:close()
        end
    end
end

return UIMyHeroFollowerResolve
