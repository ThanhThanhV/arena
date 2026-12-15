local UIFastFighting = class("UIFastFighting",UIBase)

function UIFastFighting:onInit(  )
    self.csbPath = "res/ccs/UIFastFighting.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))

    g_loadTextureByCode(self.nodes.Image_8,"res/icon/UITitle/title_9.png",self)
    self.Button_question = g_seekWidgetByName(self._root,"Button_question",handler(self,self.openRule))

    self.Text_des1 = g_seekWidgetByName(self._root,"Text_des1")
    self.Text_card_des = g_seekWidgetByName(self._root,"Text_card_des")
    self.Text_activate = g_seekWidgetByName(self._root,"Text_activate"):hide()
    self.Text_not_active = g_seekWidgetByName(self._root,"Text_not_active")
    self.Text_vip_activated = g_seekWidgetByName(self._root,"Text_vip_activated",handler(self,self.activatVip))
    self.Button_question = g_seekWidgetByName(self._root,"Button_question",handler(self,self.openHelp))

    self.ListView_goods = g_seekWidgetByName(self._root,"ListView_goods")
    self.Button_fast_fight = g_seekWidgetByName(self._root,"Button_fast_fight",handler(self,self.fastFight))
    self.Text_fast_fight = g_seekWidgetByName(self.Button_fast_fight,"Text_fast_fight")
    self.Text_fast_fight_0 = g_seekWidgetByName(self.Button_fast_fight,"Text_fast_fight_0")
    self.Text_today_fight_num = g_seekWidgetByName(self._root,"Text_today_fight_num")
    self.Panel_money = g_seekWidgetByName(self._root,"Panel_money")
    self.Image_money = g_seekWidgetByName(self._root,"Image_money")
    self.Text_cost_num = g_seekWidgetByName(self._root,"Text_cost_num")
    self.Text_today_fight_free = g_seekWidgetByName(self._root,"Text_today_fight_free")
    self.Panel_goods = g_seekWidgetByName(self._root,"Panel_goods")
    self.vipData = g_tab("TAB_Vip",1)
    self.times = g_tab("TAB_PurchaseTimes",2)
    self.box = {}
    self.freeTimes = g_player.fast_free_count
    self.times = g_player.fast_count
    self:DrawUI()
    self:DrawList()
    self:addReddot(self.__cname, self.nodes.Button_fast_fight, -10, -6, PlayerCache.reddotFastfree, 1)
    self:showReddot()
end

function UIFastFighting:closeUI( ... )
    self:close()
    if g_manager:find("UIWeakGuide") then
        g_checkWeakGuideOver()
    end
end

function UIFastFighting:fastCount(subType,_type)
    for i,v in ipairs(g_tabSrc("TAB_Vip")) do
        if v.Type == _type and subType == v.VIPType  then
            return v.u_Configure[1]
        end
    end
end
function UIFastFighting:openHelp( ... )
    g_openDlgWithName("UIRule",nil,{11})
end

function UIFastFighting:DrawUI()
    -- self.Text_des1:setString(g_getStrById(142))
    -- self.Text_card_des:setString(string.format(g_getStrById(143),self.vipData.s_Description))
    if not self.copy_Text_des1 then
        self.copy_Text_des1 = g_createRichLabelByCopy(self.Text_des1,g_getStrById(142))
    end
    --富文本换行
    dump(RechargeCache.fastSpace)
    dump(g_player.fast_count)
    dump(g_getVipCount(10011))
    
   
    if RechargeCache.fastSpace then
        if g_player.fast_free_count >= self:fastCount(10011,2) +g_getVipCount(10011)  then
            self.Text_today_fight_free:hide()
            self.Panel_money:show()
            self.Text_cost_num:setString(g_player.fast_cost)
            self.Text_fast_fight_0:show()
            self.Text_fast_fight_0:setString(g_getStrById(102))
            self.Text_fast_fight:hide()
        else
            self.Text_today_fight_free:show() 
            self.Panel_money:hide()
            self.Text_fast_fight_0:hide()
            self.Text_fast_fight:show()
            self.Text_fast_fight:setString(g_getStrById(3123))
        end
        if g_player.fast_count == 0 then
            self.Text_fast_fight:show()
            self.Text_fast_fight:setString(g_getStrById(2178))
            self.Text_fast_fight_0:hide()
            self.Panel_money:hide()
        end
        if self.Text_chat_info_content then
            self.Text_chat_info_content:removeFromParent()
        end
        self.Text_chat_info_content , self.calWidth = g_createRichLabelByCopy(self.Text_card_des,string.format(g_getStrById(143),self:fastCount(10011,2) +g_getVipCount(10011), self:fastCount(10012,2) +g_getVipCount(10012)))
        local width = math.min(self.Text_card_des:getContentSize().width,self.calWidth + 20)
        self.Text_chat_info_content:setContentSize(width,0)
        self.Text_chat_info_content:ignoreContentAdaptWithSize(false)
        self.Text_chat_info_content:formatText()
    else
        if g_player.fast_free_count >= g_getVipCount(10011) then
            self.Text_today_fight_free:hide()
            self.Panel_money:show()
            self.Text_cost_num:setString(g_player.fast_cost)
            self.Text_fast_fight_0:show()
            self.Text_fast_fight:hide()
            self.Text_fast_fight_0:setString(g_getStrById(102))
        else
            self.Text_today_fight_free:show() 
            self.Panel_money:hide()
             self.Text_fast_fight_0:hide()
            self.Text_fast_fight:show()
            self.Text_fast_fight:setString(g_getStrById(3123))
        end
        if g_player.fast_count == 0 then
            self.Text_fast_fight:show()
            self.Text_fast_fight:setString(g_getStrById(2177))
             self.Text_fast_fight_0:hide()
            self.Panel_money:hide()
        end
        if self.Text_chat_info_content then
            self.Text_chat_info_content:removeFromParent()
        end
        self.Text_chat_info_content , self.calWidth = g_createRichLabelByCopy(self.Text_card_des,string.format(g_getStrById(143),g_getVipCount(10011), self:fastCount(10012,1)))
        
        local width = math.min(self.Text_card_des:getContentSize().width,self.calWidth + 20)
        self.Text_chat_info_content:setContentSize(width,0)
        self.Text_chat_info_content:ignoreContentAdaptWithSize(false)
        self.Text_chat_info_content:formatText()
    end
    

    

    self.Text_not_active:show()
    if RechargeCache.fastSpace then
        self.Text_activate:show()
        self.Text_not_active:hide()
    end
    g_loadTextureByCode(self.Image_money,"res/icon/Item/item_".."8002"..".png")
    
    if g_player.fast_free_count == 0 then
        self.Text_today_fight_num:setString(g_player.fast_count)
    else
        self.Text_today_fight_num:setString(  g_player.fast_count)
    end
    if tonumber(self.Text_today_fight_num:getString()) <=0 and RechargeCache.fastSpace then
        self.Text_today_fight_num:setString(0)
        self.Button_fast_fight:setBright(false)
        self.Button_fast_fight:setEnabled(false)
    end
    self.Text_vip_activated:show()
    
end

function UIFastFighting:activatVip()
    -- g_showTipsById(161)
    if g_player.lv < g_tab("TAB_GlobleValue",10142,"Value") then
		-- g_showListTips()
		g_openTips(string.format( g_getStrById(1865),g_tab("TAB_GlobleValue",10142,"Value") ))
		return 
	end
    self:closeUI()
    if GAME_NAME == "xiyou" then
        g_openDlgWithName("UIFastFightingPrivilege",DlgManager._ui)
    else
	   g_openDlgWithName("UIRechargeTitle",DlgManager._ui,{selectPage = 4},9999)
    end
end

function UIFastFighting:DrawList()
    self.ListView_goods:removeAllChildren()
    self.levelData = g_tab("TAB_Level",g_player.levelid)
    local data = self.levelData.u_ShowDrop
    if #data == 0 then
        local id = g_player.levelid
        for i=1,g_player.levelid do
            id = id - 1
            if id <=0 then
                id = 0
            end
            if #g_tab("TAB_Level",id,"u_ShowDrop")~=0 then
                data = g_tab("TAB_Level",id,"u_ShowDrop")
                self.fastData =  g_tab("TAB_Level",id)
                break
            end
        end
    end
    dump(data)
    g_createListViewItem(self,self.ListView_goods,5,data,self.Panel_goods,handler(self,self.updateItem),#data,nil,nil,nil,nil)

end

function UIFastFighting:updateItem(item)
    local data ={}
    data.configid = item.data
    data.count = 0
    -- dump(data)
    local nitem = G_ItemAll:icon({configid = data.configid,netData = data})
    g_seekWidgetByName(nitem,"Text_num"):hide()
    g_showItemTips(item,{configid = data.configid,netData = data})
    nitem:setPositionY(0)
    item:addChild(nitem)
end

function UIFastFighting:onMessage(msgId, reader)
    -- printLog(reader)
    if msgId == msg_pb.MSGID_CHAPTER_FAST_RESP then
        self:showReddot(0)
        if reader.returncode == 0 then
            self.box = {}
            for i,v in ipairs(reader.award) do
                if v.configid then
                    self.box[i] = {}
                    self.box[i].configid = v.configid
                    self.box[i].count = v.count
                end
            end
            g_openDlgWithName("UIHangUp",nil,{self.box,nil,1})
            -- self:close()
            print(g_player.fast_free_count,g_player.fast_count)
            self:DrawUI()
            -- if g_player.fast_free_count == 0 then
            --     self.Text_today_fight_num:setString(g_player.fast_count)
            -- else
            --     self.Text_today_fight_num:setString(  g_player.fast_count)
            -- end
            -- if RechargeCache.fastSpace then
            --     if g_player.fast_free_count >= self:fastCount(10011,2)+g_getVipCount(10011) then
            --         self.Text_today_fight_free:hide()
            --         self.Panel_money:show()
            --         self.Text_cost_num:setString(g_player.fast_cost)
            --     else
            --         self.Text_today_fight_free:show() 
            --         self.Panel_money:hide()
            --     end
            --     if g_player.fast_count == 0  then
            --         g_gray(self.Button_fast_fight)
            --         self.Panel_money:hide()
            --         self.Text_fast_fight:setString(g_getStrById(2178))
            --     end
            -- else
            --     if g_player.fast_free_count >=g_getVipCount(10011) then
            --         self.Text_today_fight_free:hide()
            --         self.Panel_money:show()
            --         self.Text_cost_num:setString(g_player.fast_cost)
            --     else
            --         self.Text_today_fight_free:show() 
            --         self.Panel_money:hide()
            --     end  
            --     if g_player.fast_count == 0  then
            --         self.Panel_money:hide()
            --         self.Text_fast_fight:setString(g_getStrById(2177))
            --     end
            -- end
            
        else
            -- g_showTipsById(reader.returncode)     
        end
    end    
end

function UIFastFighting:fastFight()
    if g_player.fast_count == 0 then
        if not RechargeCache.fastSpace then
            if GAME_NAME == "xiyou" then
                g_openDlgWithName("UIFastFightingPrivilege",DlgManager._ui)
            else
                g_openDlgWithName("UIRechargeTitle",DlgManager._ui,{selectPage = 4},9999)
            end
            self:close()
        else
            g_openTips(g_getStrById(1731))
        end
        return 
    end

    if g_player.fast_cost > ItemCache.getItemCount(8002) and g_player.fast_free_count >=1 then
        g_showItemNotEnough(8002)
        return 
    end
    dump(self.fastData)
    if self.fastData then
        local drop = g_getRewardByDropId(self.fastData.HangUpReward) 
        dump(drop)
        local data = {}
        for i,v in ipairs(drop) do
            if v.configid == 8003 then
                data = v
                break
            end
        end
        local count = data.netData.count * 120
        if ItemCache.getItemCount(8003) +count > g_tab("TAB_RoleExp",g_player.lv,"RiskValueLimit")  then
            g_openDlgWithName("UISureAgain"):setData(g_getStrById(1839),function ()
                NetWorkManager.sendMsg(msg_pb.MSGID_CHAPTER_FAST_REQ)
            end,nil,2)
        else
            NetWorkManager.sendMsg(msg_pb.MSGID_CHAPTER_FAST_REQ)
        end
    else
        if ItemCache.getItemCount(8003)+200 >g_tab("TAB_RoleExp",g_player.lv,"RiskValueLimit")  then
            g_openDlgWithName("UISureAgain"):setData(g_getStrById(1839),function ()
                NetWorkManager.sendMsg(msg_pb.MSGID_CHAPTER_FAST_REQ)
            end,nil,2)
        else
            NetWorkManager.sendMsg(msg_pb.MSGID_CHAPTER_FAST_REQ)  
        end
    end
    
end

function UIFastFighting:openRule()
    
end

return UIFastFighting