local UIEquipSmelReward = class("UIEquipSmelReward",UIBase)

function UIEquipSmelReward:onInit()
    self.csbPath = "res/ccs/UIEquipSmelReward.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_4.png",self)
    g_seekWidgetByName(self._root,"Text_tips")
    self.Panel_rune = g_seekWidgetByName(self._root,"Panel_rune")
    self.Button_Sure = g_seekWidgetByName(self._root,"Button_Sure",handler(self,self.sure))
    local nitem = G_ItemAll:icon({configid = 1401104})
    g_showItemTips(self.Panel_rune,{configid = 1401104})
    self.Panel_rune:addChild(nitem)
    if g_player.smelt/g_tab("TAB_GlobleValue",10022,"Value") < 1 then
        self.Button_Sure:setBright(false)
        self.Button_Sure:setEnabled(false)
    end
    self:addReddot(self.__cname, self.nodes.Button_Sure, -10, -6, PlayerCache.reddotEquipMelting, 1)
    self:showReddot()
end

function UIEquipSmelReward:sure()
    NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_SMELT_REQ)
end

function UIEquipSmelReward:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_ITEM_SMELT_RESP then
        printLog(reader)
        if reader.returncode == 0 then
            local award = {}
            for i,v in ipairs(reader.award) do
                local data = {}
                data.configid = v.configid
                data.count = v.count
                table.insert( award,  data)
            end
            g_manager:find("UIEquip"):setNum()
            -- g_openDlgWithName("UIReward",nil,award)
            g_award(reader)
            self:close()
        end
    end
end

return UIEquipSmelReward
