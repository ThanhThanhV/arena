local UIRechargeTitle = class("UIRechargeTitle",ActBase)

function UIRechargeTitle:onInit()
    self.csbPath = 'res/ccs/UIRechargeTitle.csb'
    self.needPlayUIAction = false
    self:createNode()
    if g_is_ios_check then
        self.needRealease = nil
    end
    if GAME_NAME == "xiyou" then
        self.needHideTop = true
        self.Text_coins_num_1 = g_seekWidgetByName(self._root,"Text_coins_num_1")
        self.Text_coins_num_1:setString(g_getBigNumString(g_player.diamond))
        -- self.Button_coins_add_1 = g_seekWidgetByName(self._root,"Button_coins_add_1",handler(self,self.Recharge))
    end
    g_sdk_uploadDatasByServer("click_store")
    g_seekWidgetByName(self._root,"Button_back",handler(self,self.closeUI))
    -- self.Text_diamond = g_seekWidgetByName(self._root,"Text_diamond") 
    self.btns = {
        self.nodes.Button_recharge,self.nodes.Button_vip,self.nodes.Button_daily,self.nodes.Button_shop
    }
    if g_is_ios_check then
        self.nodes.Button_vip:hide()
        self.nodes.Button_daily:hide()
        self.nodes.Button_shop:hide()
        self.selectPage = 1
    else
        self.selectPage = self._args.selectPage or 4
    end
    print("========",self.selectPage)
    self.isFrist = true
    -- UIBase:addTouchEventListenerWithType(self.nodes.Button_vip,handler(self,self.changeType),nil,1.0)
    -- UIBase:addTouchEventListenerWithType(self.nodes.Button_daily,handler(self,self.changeType),nil,1.0)
    UIBase:addTouchEventListenerWithType(self.nodes.Button_daily_shop,handler(self,self.openShop),nil,1.0)
    self.panels = {
        self.nodes.Panel_page_charge,self.nodes.Panel_page_vip,self.nodes.Panel_page_daily,self.nodes.Panel_page_shop
    }
    self.CheckBox_noshow = g_seekWidgetByName(self._root,"CheckBox_noshow",handler(self,self.showVip))

    self.CheckBox_noshow:setSelected(g_player.showvip == 0)

    self.Button_gift_1 = g_seekWidgetByName(self._root,"Button_gift_1",handler(self,self.changeGift),nil,1.0)
    self.Button_gift_1.index = 1
    self.Button_gift_2 = g_seekWidgetByName(self._root,"Button_gift_2",handler(self,self.changeGift),nil,1.0)
    self.Button_gift_2.index = 2
    self.btnGifts = {
        self.Button_gift_1,self.Button_gift_2
    }
    for i,v in ipairs(self.btns) do
        UIBase:addTouchEventListenerWithType(v,handler(self,self.changeType),nil,1.0)
        v.index = i
    end
    self:addReddot(self.__cname, self.nodes.Button_shop, -15, -32, RechargeCache.reddotPrivilegeGift, 1)
    self:showReddot()
    self:changeType({index = self.selectPage})
    self.needcomparetime = true
    self.comparedata = {}
    for i,v in ipairs(RechargeCache.giftlist) do
        if v.rechargetype == 4 then
            self.comparedata[v.giftid] = v.surplustime
        end
    end
    NetWorkManager.sendMsg(msg_pb.MSGID_RECHARGE_GETRECHARGELIST_REQ) 
    -- self.nodes.Panel_light_effect
    local gameEffect = GameEffect.createEffect(self,4,226,nil,nil,false,true)
    gameEffect:setPosition(self.nodes.Panel_light_effect:getContentSize().width/2, self.nodes.Panel_light_effect:getContentSize().height/2)
    gameEffect:addTo(self.nodes.Panel_light_effect)
    gameEffect:setAnimation(0,'animation',true)
    print("===self.selectPage=====",self.selectPage)
    -- self:changeType({index = self.selectPage })
end


function UIRechargeTitle:midnightRefresh()
    self:remReddot(self.Button_pice_free)
    self:remReddot(self.nodes.Button_daily)
    self:remReddot(self.nodes.Button_vip)
    self:addReddot(self.__cname, self.Button_pice_free, -20, -20, handler(self,self.dailyReddot), 1)
    self:addReddot(self.__cname, self.nodes.Button_daily, -15, -32, handler(self,self.dailyReddot), 1)
    self:addReddot(self.__cname, self.nodes.Button_vip, -15, -32, ActivityCache.vipDayReddot, 3)
    self:weekRedDot()
    self:showReddot()
end

function UIRechargeTitle:showVip()
    local reader = player_pb.MSG_PLAYER_SHOW_VIP_REQ()
    reader.show = g_player.showvip == 0 and 1 or 0 
    NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_SHOW_VIP_REQ,reader)
end

function UIRechargeTitle:openShop( ... )
    g_openDlgWithName("UIRechargeTitleShop",DlgManager._ui,{self.shopData,self.weekGiftGmid},9999)
end

function UIRechargeTitle:changeType(sender)
    if self.isFrist then
    else
        if sender.index == self.selectPage then
            return 
        end
    end
    self.selectPage = sender.index
    self.isFrist = false
    for i,v in ipairs(self.panels) do
        v:hide()
        if i == self.selectPage then
            v:show()
        end
    end
    self:weekRedDot()
    if self.selectPage == 1 then
        self:rechargePage()
    elseif self.selectPage == 2 then
        self.vipSelectItem = nil
        self:vipPrivilege()
        self.needPlayUIAction = true
        self:playWindowsActions()
    elseif self.selectPage == 3 then
        self:weekGift()

    elseif self.selectPage == 4 then
        self:setReddotLive(self.nodes.Button_shop)
        self:privilegeGift()
        self:showReddot()
    end
    self:updateBtnsStats()
end

function UIRechargeTitle:updateBtnsStats()
    for i,v in ipairs(self.btns) do
        if i == self.selectPage then
            v:setBright(false)
        else
            v:setBright(true)    
        end
    end
end

function UIRechargeTitle:rechargePage()
    local vipLv = g_getPlayerVipLevel()
    if vipLv >= #g_tabSrc("TAB_VipPrivilege") - 1  then
        
    end

    self.nodes.Text_mond:setString(g_checkShowSvip((math.min(vipLv+1,#g_tabSrc("TAB_VipPrivilege") ))))
    self.nodes.Text_dia:setString((g_tab("TAB_VipPrivilege",math.min(vipLv+2,#g_tabSrc("TAB_VipPrivilege") ) ,"VipExp") - g_player.vipexp))
    self.nodes.LoadingBar_charge:setPercent(g_player.vipexp/g_tab("TAB_VipPrivilege",math.min(vipLv+2,#g_tabSrc("TAB_VipPrivilege") ) ,"VipExp") *100)
    self.nodes.Text_charge_num:setString(g_player.vipexp.."/"..g_tab("TAB_VipPrivilege",math.min(vipLv+2,#g_tabSrc("TAB_VipPrivilege") ) ,"VipExp"))
    self.nodes.BitmapFontLabel_charge:setString(vipLv)
    if vipLv-g_tab("TAB_GlobleValue",10393,"Value") > 0 then
        self.nodes.BitmapFontLabel_charge:setString(vipLv-g_tab("TAB_GlobleValue",10393,"Value"))
        self.nodes.Image_charge_badge:loadTexture("ui_rechargetitle_45.png",1)
    end
    self.nodes.Text_coin:setString(g_tab("TAB_VipPrivilege",math.min(vipLv+2,#g_tabSrc("TAB_VipPrivilege") ),"s_title"))

    self.nodes.Text_dia:setPositionX(self.nodes.Text_charge_again:getPositionX()+self.nodes.Text_charge_again:getContentSize().width/2+self.nodes.Text_dia:getContentSize().width/2 + 4)
    self.nodes.Text_charge_jewel:setPositionX(self.nodes.Text_dia:getPositionX() +self.nodes.Text_charge_jewel:getContentSize().width/2+self.nodes.Text_dia:getContentSize().width/2 + 4 )
    if GAME_NAME == "xiyou" then
    else
        self.nodes.Text_charge_become:setPositionX(self.nodes.Text_charge_jewel:getPositionX() +self.nodes.Text_charge_jewel:getContentSize().width/2+self.nodes.Text_charge_become:getContentSize().width/2 + 4 )
        self.nodes.Text_mond:setPositionX(self.nodes.Text_charge_become:getPositionX() +self.nodes.Text_charge_become:getContentSize().width/2+ 4 )
    end
    if g_tab("TAB_VipPrivilege",math.min(vipLv+2,#g_tabSrc("TAB_VipPrivilege") ) ,"VipExp") - g_player.vipexp <0 then
        self.nodes.Text_dia:hide()
        self.nodes.Text_charge_jewel:hide()
        self.nodes.Text_charge_become:hide()
        self.nodes.Text_mond:hide()
        self.nodes.Text_charge_get:hide()
        self.nodes.Text_coin:hide()
        self.nodes.Text_charge_again:hide()
    end

    local num = 3
    local layout = nil
    local boder = 0
    self.nodes.ListView_charge:removeAllChildren()
    local itemWidth = self.nodes.Panel_buy_charge:getContentSize().width
    local itemHeight = self.nodes.Panel_buy_charge:getContentSize().height
    local listViewWidth = self.nodes.ListView_charge:getContentSize().width
    local data = {}
    for i,v in ipairs(RechargeCache.rechargelist) do
        if v.rechargetype == 0 then
            table.insert( data,v )
        end    
    end
    table.sort( data, function ( a,b )
        return a.price < b.price
    end )
    -- dump(data)
    for i,v in ipairs(data) do
        local item = self.nodes.Panel_buy_charge:clone()
        item.data = v
        if boder == 0 then
            boder = (listViewWidth - num*itemWidth) / (num )
        end

        if i % num  == 1 then
            layout = ccui.Layout:create()
            layout:setContentSize(listViewWidth,itemHeight)
        end

        local index = i%num
        if i % num == 0 then
            index = num
        end

        local addX = (itemWidth - item:getContentSize().width)/2 - 1
        local addY = (itemHeight - item:getContentSize().height)/2 + 1
        item:setPosition((index-1)*(itemWidth+ boder )+ addX,addY)
        
        local Text_buy = g_seekWidgetByName(item,"Text_buy")
        local Text_give = g_seekWidgetByName(item,"Text_give")
        local BitmapFontLabel_num = g_seekWidgetByName(item,"BitmapFontLabel_num")
        local Text_race = g_seekWidgetByName(item,"Text_race")
        local Image_foot = g_seekWidgetByName(item,"Image_foot")
        local Text_first = g_seekWidgetByName(item,"Text_first")
        local Image_plates = g_seekWidgetByName(item,"Image_plates")
        local Image_sack = g_seekWidgetByName(item,"Image_sack")

		g_loadTextureByCode(Image_sack,"res/icon/UIRecharge/recharge_"..v.icon..".png",self)
        Text_race:setString(g_getChannelPaypriceByPaydata(v) )
        if v.isdouble == 1 then
        else
            Image_plates:hide()
            v.describe = ""
        end
        if v.describe == "" then
            Image_foot:hide()
        else
            Text_first:setString(v.describe)    
        end
        Text_buy:setString(v.diamond)
        BitmapFontLabel_num:setString(v.diamond)
        layout:addChild(item)
        
        if not layout:getParent() then
            self.nodes.ListView_charge:pushBackCustomItem(layout)
        end

        if GAME_NAME == "xiyou" then
            local Button_race = g_seekWidgetByName(item,"Button_race",handler(self,self.goPay))
            Button_race.data = v
        else
            UIBase:addTouchEventListenerWithType(item,handler(self,self.goPay))
        end

        
    
    end
end

function UIRechargeTitle:vipPrivilege()
    local vipLv = g_getPlayerVipLevel()
    -- if vipLv >= #g_tabSrc("TAB_VipPrivilege")  then
        
    -- end
    self.nodes.Text_mond_vip:setString(g_checkShowSvip((math.min(vipLv+1,#g_tabSrc("TAB_VipPrivilege") ))))
    self.nodes.Text_diamond:setString((g_tab("TAB_VipPrivilege",math.min(vipLv+2,#g_tabSrc("TAB_VipPrivilege") ) ,"VipExp") - g_player.vipexp))
    self.nodes.LoadingBar_vip:setPercent(g_player.vipexp/g_tab("TAB_VipPrivilege",math.min(vipLv+2,#g_tabSrc("TAB_VipPrivilege") ) ,"VipExp") *100)
    self.nodes.Text_num_vip:setString(g_player.vipexp.."/"..g_tab("TAB_VipPrivilege",math.min(vipLv+2,#g_tabSrc("TAB_VipPrivilege") ) ,"VipExp"))
    self.nodes.BitmapFontLabel_vip:setString(vipLv)
    if vipLv-g_tab("TAB_GlobleValue",10393,"Value") > 0 then
        self.nodes.BitmapFontLabel_vip:setString(vipLv-g_tab("TAB_GlobleValue",10393,"Value"))
        self.nodes.Text_vip:setString("SVIP")
        -- g_loadTextureByCode(self.nodes.Image_badge_vip,"")
        self.nodes.Image_badge_vip:loadTexture("ui_rechargetitle_45.png",1)
        
    end        
    self.nodes.Text_fivestar:setString(g_tab("TAB_VipPrivilege",math.min(#g_tabSrc("TAB_VipPrivilege"),vipLv+2),"s_title"))
    
    self.nodes.Text_diamond:setPositionX(self.nodes.Text_again_vip:getPositionX()+self.nodes.Text_again_vip:getContentSize().width/2+self.nodes.Text_diamond:getContentSize().width/2 + 4)
    self.nodes.Text_jewel_vip:setPositionX(self.nodes.Text_diamond:getPositionX() +self.nodes.Text_jewel_vip:getContentSize().width/2+self.nodes.Text_diamond:getContentSize().width/2 + 4 )
    if GAME_NAME == "xiyou" then
        self.nodes.Text_mond_vip:setString(string.format(g_getStrById(507),math.min(vipLv+1,#g_tabSrc("TAB_VipPrivilege"))))
    else
        self.nodes.Text_become_vip:setPositionX(self.nodes.Text_jewel_vip:getPositionX() +self.nodes.Text_jewel_vip:getContentSize().width/2+self.nodes.Text_become_vip:getContentSize().width/2 + 4 )
        self.nodes.Text_mond_vip:setPositionX(self.nodes.Text_become_vip:getPositionX() +self.nodes.Text_become_vip:getContentSize().width/2+ 4 )
    end
    if (g_tab("TAB_VipPrivilege",math.min(vipLv+2,#g_tabSrc("TAB_VipPrivilege") ) ,"VipExp") - g_player.vipexp) <0 then
        self.nodes.Text_diamond:hide()
        self.nodes.Text_jewel_vip:hide()
        self.nodes.Text_become_vip:hide()
        self.nodes.Text_mond_vip:hide()
        self.nodes.Text_get_vip:hide()
        self.nodes.Text_fivestar:hide()
        self.nodes.Text_again_vip:hide()
    end
    self.nodes.ListView_activity:removeAllChildren()
    for i,v in ipairs(g_tabSrc("TAB_VipPrivilege")) do
        local item = self.nodes.Panel_vip:clone()
        local Text_lv = g_seekWidgetByName(item,"Text_lv")
        local Text_reword = g_seekWidgetByName(item,"Text_reword")
        local Button_vip_page = g_seekWidgetByName(item,"Button_vip_page")

        Text_lv:setString(g_checkShowSvip(v.Vip))
        Text_reword:setString(v.s_title)
        item.data = v
        Button_vip_page.data = v
        local vip = math.max(10,vipLv + 1)
        if vip == g_getPlayerVipLevel()+1 then
            self.vipSelectItem = item
        end
        if vip >= v.Vip then
            self.nodes.ListView_activity:pushBackCustomItem(item)
        end
        UIBase:addTouchEventListenerWithType(Button_vip_page,handler(self,self.vipGift))
    end
    self:vipGift(self.nodes.ListView_activity:getItems()[g_getPlayerVipLevel()+1])
    self.nodes.ListView_activity:jumpToItem(g_getPlayerVipLevel()+1, cc.p(0.5,0.5), cc.p(0,0))
    if g_getPlayerVipLevel() == 0 then
        self.CheckBox_noshow:hide()
    else
        self.CheckBox_noshow:show()
    end
    
end

function UIRechargeTitle:vipRedDot( ... )
    local vipgiftlist = self:getGiftList(g_getPlayerVipLevel())
    if g_player.vipcardlow ~= 0 and os.time() <= g_player.vipcardlow and vipgiftlist.status == 0  then
        return true
    end
    if self:vipGiftIsBuy() then
        return true
    end

    for i,v in ipairs(RechargeCache.giftlist) do
        if v.rechargetype == 4 and v.costtype == 2 then
            if g_player.vipLv >= v.viplv and v.buycount > 0 then
                return true
            end
        end
    end

    return false
end

function UIRechargeTitle:vipGiftIsBuy()
    for i,v in ipairs(g_tabSrc("TAB_VipPrivilege")) do
        if g_getPlayerVipLevel() >= v.Vip and self:getWeekgiftlist(v.Vip).status == 0 then
            return true
        end
    end
    return false
end

function UIRechargeTitle:vipGift(sender)
    
    for i,v in ipairs(self.nodes.ListView_activity:getItems()) do
        g_seekWidgetByName(v,"Text_lv"):setColor(cc.c3b(156,155,162))
        g_seekWidgetByName(v,"Text_reword"):setColor(cc.c3b(156,155,162))
        if GAME_NAME == "xiyou" then
            g_seekWidgetByName(v,"Text_lv"):setColor(cc.c3b(107,76,45))
            g_seekWidgetByName(v,"Text_reword"):setColor(cc.c3b(107,76,45))
        end
        if string.find(FAXINGNAME,"obt") then
            g_seekWidgetByName(v,"Text_lv"):setString(g_checkShowSvip(v.data.Vip))
        else
            g_seekWidgetByName(v,"Text_lv"):setString(g_checkShowSvip(v.data.Vip))
        end
        g_seekWidgetByName(v,"Text_reword"):setString(v.data.s_title)
    end

    local vipLevel = sender.data
    self.nodes.ListView_vip:removeAllItems()
    self.nodes.ListView_gift:removeAllItems()
    self.nodes.Button_buy:show()
    self.nodes.Image_sell_vip:hide()
    self.nodes.Text_original:show()
    self.nodes.Image_red_vip:show()

    if self.vipSelectItem then
        g_seekWidgetByName(self.vipSelectItem,"Button_vip_page"):setBright(true)
    end
    g_seekWidgetByName(sender,"Button_vip_page"):setBright(false)
    g_seekWidgetByName(sender,"Text_lv"):setColor(cc.c3b(100,49,0))
    g_seekWidgetByName(sender,"Text_reword"):setColor(cc.c3b(100,49,0))
    if GAME_NAME == "xiyou" then
        g_seekWidgetByName(sender,"Text_lv"):setColor(cc.c3b(94,40,30))
        g_seekWidgetByName(sender,"Text_reword"):setColor(cc.c3b(94,40,30))
    end
    if string.find(FAXINGNAME,"obt") then
        g_seekWidgetByName(sender,"Text_lv"):setString(g_checkShowSvip(sender.data.Vip))
    else
        g_seekWidgetByName(sender,"Text_lv"):setString(g_checkShowSvip(sender.data.Vip))
    end
    g_seekWidgetByName(sender,"Text_reword"):setString(sender.data.s_title)
    -- g_seekWidgetByName(self.nodes.Panel_page_vip,"Image_sell"):hide()
    self.vipSelectItem = sender
    local vipgiftlist  = self:getGiftList(vipLevel.Vip)
    local weekgiftlist = self:getWeekgiftlist(vipLevel.Vip)
    -- dump(vipLevel.Vip)
    for i,v in ipairs(vipgiftlist.award) do
        local item = self.nodes.Panel_item:clone()
        local nitem 
        if vipLevel.Vip == 0 then
            nitem= G_ItemAll:icon({configid = v.configid})
        else
            nitem= G_ItemAll:icon({configid = v.configid,netData = v})
        end
        
        item:addChild(nitem)
        g_showItemTips(item,{configid = v.configid})
        self.nodes.ListView_vip:pushBackCustomItem(item)
    end
    if weekgiftlist then
        local layout = nil
        local num = 4
        local boder = 0 
        local rewardDataNum = #weekgiftlist.award
        local margin = self.nodes.ListView_gift:getItemsMargin()
        local allMargin = (rewardDataNum - 1)*margin
        boder = (self.nodes.ListView_gift:getContentSize().width - allMargin - self.nodes.Panel_item:getContentSize().width*rewardDataNum)/2

        for i,v in ipairs(weekgiftlist.award) do
            local item = self.nodes.Panel_item:clone()
            local nitem = G_ItemAll:icon({configid = v.configid,netData = v})
            item:addChild(nitem)
            g_showItemTips(item,{configid = v.configid})
            print("======++++++")
            -- self.nodes.ListView_gift:pushBackCustomItem(item)
            if not layout then
				layout = ccui.Layout:create()
				layout:setContentSize(self.nodes.ListView_gift:getContentSize().width,self.nodes.Panel_item:getContentSize().height)
                self.nodes.ListView_gift:addChild(layout)
			end
			local x = (i-1)*(item:getContentSize().width + margin +20) + boder
            item:setPosition(cc.p(x,0))
			layout:addChild(item)
        end
    
    end
    self.nodes.Text_draw:setString(g_getStrById(126))
    self.nodes.Text_privilege:setString(string.format(g_getStrById(1850),g_checkShowSvip(vipLevel.Vip) ))
    -- self.nodes.Text_tip:
    if self.Text_tip then
        self.Text_tip:removeFromParent()
        self.Text_tip = nil
    end
    -- self.Text_tip = g_createRichLabelByCopy(self.nodes.Text_tip,string.format(g_getStrById(1814),vipLevel.VipExp,8002))

    if not self.Text_tip_info_content then
        self.Text_tip_info_content ,self.Text_tip_calWidth = g_createRichLabelByCopy(self.nodes.Text_tip, string.format(g_getStrById(1814),vipLevel.VipExp,8002))
        self.Text_tip_width = math.min(self.nodes.Text_tip:getContentSize().width,self.Text_tip_calWidth + 20)
        self.Text_tip_info_content:setContentSize(self.Text_tip_width,0)
        self.Text_tip_info_content:ignoreContentAdaptWithSize(false)
        self.Text_tip_info_content:formatText()
    end
    self.Text_tip_info_content:setString(string.format(g_getStrById(1814),vipLevel.VipExp,8002))

    UIBase:addTouchEventListenerWithType(self.nodes.Button_buy,handler(self,self.buyGift))

    UIBase:addTouchEventListenerWithType(self.nodes.Button_race,handler(self,self.matchCard))

    self.nodes.Button_race.viplv = vipLevel
    self.nodes.Button_race.data = vipgiftlist
    -- self.nodes.Text_wait:hide()
    -- self.nodes.Text_reword:hide()
    -- self:remReddot(self.nodes.Button_race)
    if g_player.vipcardlow ~= 0 and g_server_time <= g_player.vipcardlow then
        dump(vipgiftlist)
        if vipgiftlist.status == 0 then
            self.nodes.Text_draw:setString(g_getStrById(126))
            self:addReddot(self.__cname, self.nodes.Button_race, -10, -5, handler(self,self.dailyReddot), 1)
            g_disGray(self.nodes.Button_race)
            self.nodes.Button_race:setEnabled(true)
        else
            -- g_gray(self.nodes.Button_race)
            self:remReddot(self.nodes.Button_race)
            self.nodes.Button_race:setBright(false)
            -- self.nodes.Button_race:setEnabled(false)
            self.nodes.Text_draw:setString(g_getStrById(846))
        end
    else
        self:remReddot(self.nodes.Button_race)
        self.nodes.Text_draw:setString(g_getStrById(1851))
        g_disGray(self.nodes.Button_race)
        self.nodes.Button_race:setEnabled(true)
    end    
    self.nodes.Image_mond_vip:hide()
    if self.original then
        self.original:removeFromParent()
        self.original = nil
    end
    if g_getPlayerVipLevel() >= vipLevel.Vip then
        if weekgiftlist.status == 0 then
            self.nodes.Image_sell_vip:hide()
            self.nodes.Image_red_vip:show()
            self.nodes.Image_mond_vip:show()
            self.nodes.Text_original:show()
            g_disGray(self.nodes.Button_buy)
            self.nodes.Button_buy:setEnabled(true)
            self.nodes.Button_buy:show()
            self:remReddot(self.nodes.Button_buy)
            -- self:addReddot(self.__cname, self.nodes.Button_buy, -10, -10, handler(self,self.dailyReddot), 1)
            self:showReddot()
            if string.find(FAXINGNAME,"obt") then
                 self.nodes.Text_emption:setString(vipLevel.u_WeekGiftsCost[2])
            else
                self.nodes.Text_emption:setString(vipLevel.u_WeekGiftsCost[2]..g_getStrById(267))
            end
            self.nodes.Text_original:show()
            -- self.nodes.Text_original:setString(string.format(g_getStrById(1682), vipLevel.u_WeekGiftsCost[3]))
            self.original = g_createRichLabelByCopy(self.nodes.Text_original,string.format(string.format(g_getStrById(1970), vipLevel.u_WeekGiftsCost[3],8001)))
        else
            self:remReddot(self.nodes.Button_buy)
            self.nodes.Image_sell_vip:show()
            print("=+++++++++++++++++++++++=")
            self.nodes.Image_red_vip:hide()
            self.nodes.Image_mond_vip:hide()
            self.nodes.Text_original:hide()
            g_disGray(self.nodes.Button_buy)
            self.nodes.Button_buy:setEnabled(true)
            self.nodes.Button_buy:hide()
            self.nodes.Text_original:hide()
        end
    else
        self:remReddot(self.nodes.Button_buy)
        self.nodes.Image_sell_vip:hide()
        self.nodes.Image_red_vip:show()
        self.nodes.Image_mond_vip:show()
        self.nodes.Text_original:show()
        -- g_gray(self.nodes.Button_buy)
        g_disGray(self.nodes.Button_buy)
        self.nodes.Button_buy:setEnabled(true)
        self.nodes.Button_buy:show()
        -- self.nodes.Text_original:setString(string.format(g_getStrById(1682), vipLevel.u_WeekGiftsCost[3]))
        -- self.original = g_createRichLabelByCopy(self.nodes.Text_original,string.format(string.format(g_getStrById(1682), vipLevel.u_WeekGiftsCost[3],8001)))
        if string.find(FAXINGNAME,"obt") then
             self.nodes.Text_emption:setString(vipLevel.u_WeekGiftsCost[2])
        else
            self.nodes.Text_emption:setString(vipLevel.u_WeekGiftsCost[2]..g_getStrById(267))
        end
        -- self.nodes.Text_original:setString(string.format(g_getStrById(1682), vipLevel.u_WeekGiftsCost[3]))
        self.original = g_createRichLabelByCopy(self.nodes.Text_original,string.format(string.format(g_getStrById(1970), vipLevel.u_WeekGiftsCost[3],8001)))

    end
    self.nodes.Button_buy.data = weekgiftlist
    self.nodes.Button_buy.vipData = vipLevel

   

    self.nodes.ListView_list:removeAllItems()
    -- dump(self:getSpecialRules(vipLevel.Vip))
    for i,v in ipairs(self:getSpecialRules(vipLevel.Vip)) do
        -- dump(v)
		local item = self.nodes.Panel_lis:clone()
		local Image_new = g_seekWidgetByName(item, "Image_new")
		local Image_up = g_seekWidgetByName(item, "Image_up")
		local Text_describe = g_replaceRichText(g_seekWidgetByName(item, "Text_privilege_list"))
		Text_describe:setString(v[1])
		Text_describe:formatText()
        local width = Text_describe:getContentSize().width + 20
                width = self.nodes.ListView_list:getContentSize().width
                Text_describe:setContentSize(width,0)
                Text_describe:ignoreContentAdaptWithSize(false)
                Text_describe:formatText()
                item:setContentSize(width, Text_describe:getContentSize().height + 10)
		self.nodes.ListView_list:pushBackCustomItem(item)
		if v[2] then
			Image_new:setVisible(true)
			-- Image_new:setPositionX(Text_describe:getPositionX()+Text_describe:getContentSize().width+50)
		else
			Image_new:setVisible(false)
		end

		if v[3] then
			Image_up:setVisible(true)
			-- Image_up:setPositionX(Text_describe:getPositionX()+Text_describe:getContentSize().width+20)
		else
			Image_up:setVisible(false)
		end
    end
    -- dump(weekgiftlist)
    if not next(weekgiftlist.award) then
        print("================================")
        self.nodes.Button_buy:hide()
        self.nodes.Image_sell_vip:hide()
        self.nodes.Text_original:hide()
        self.nodes.Image_red_vip:hide()
    end
end

function UIRechargeTitle:buyGift(sender)
    if sender.data.vipid > g_getPlayerVipLevel() then
        g_openTips(string.format( g_getStrById(1685), g_checkShowSvip(sender.data.vipid) ))
        return 
    end

    local cost = sender.vipData.u_WeekGiftsCost[2]
    if ItemCache.getItemCount(sender.vipData.u_WeekGiftsCost[1]) < cost then
        g_showItemNotEnough(sender.vipData.u_WeekGiftsCost[1])
        return
    end
    if  sender.data.status == 0 then
        local reader = recharge_pb.MSG_RECHARGE_GETVIPGIFT_REQ()
        reader.gifttype = 1
        reader.vipid = sender.data.vipid
        NetWorkManager.sendMsg(msg_pb.MSGID_RECHARGE_GETVIPGIFT_REQ, reader)
    end
end

function UIRechargeTitle:matchCard(sender)
    if g_player.vipcardlow ~= 0 and os.time() <= g_player.vipcardlow then
        if sender.data.vipid > g_getPlayerVipLevel() then
            g_showTipsById(2099)
            return 
        end
        dump(sender.data)
        if sender.data.status >0 then
            g_showTipsById(2100)
            return 
        end
        local reader = recharge_pb.MSG_RECHARGE_GETVIPGIFT_REQ()
        reader.gifttype = 0
        reader.vipid = sender.viplv.Vip
        NetWorkManager.sendMsg(msg_pb.MSGID_RECHARGE_GETVIPGIFT_REQ,reader)
    else
    --    g_openDlgWithName("")
        -- g_openDlgWithName("UIWelfareTitle", DlgManager._view, {outside = 1, activityid = 1009}, 9999)
        -- g_closeDlgWithName(self.aviewbase.__cname)
        self:close()
        local lvopen = ActivityCache.getActivityDesp(1009, 2).LvOpen
        if g_player.lv < lvopen then
            g_showTipsById(2179,lvopen)
            return
        end
        g_closeActivityView()
        g_openDlgWithName("UIWelfareTitle", DlgManager._ui, {guide = true, activityid = 1009, picture = 2}, 9999)
    end    
end

function UIRechargeTitle:closeUI()
    -- dump(self._args.aviewbase)
    local _args = self._args
    self:close()
    if _args.aviewbase then
        g_openDlgWithName(_args.aviewbase.__cname, DlgManager._ui, {outside = _args.aviewbase.__outside, gmid = _args.aviewbase.__gmid}, 9999)
    end
end

function UIRechargeTitle:getSpecialRules(vip)
	local list = {}
	for i,v in ipairs(g_tabSrc("TAB_Vip")) do
		if v.Type == 1 and v.param == vip and v.s_Description ~= "" then
			table.insert(list, {v.s_Description, v.New == 1, v.ValueUp == 1,v.Top,i})
		end
	end
    table.sort( list, function ( a,b )
        if a[4] ~= b[4] then
            return a[4] >b[4]
        end
        if a[5] ~= b[5] then
            return a[5] <b[5]
        end
    end )
	return list
end

function UIRechargeTitle:getGiftList(vip)
	for i,v in ipairs(vipCache.info.vipgiftlist) do
		if v.vipid == vip then
			return v
		end
	end
end
function UIRechargeTitle:getWeekgiftlist(vip)
    for i,v in ipairs(vipCache.info.weekgiftlist) do
		if v.vipid == vip then
			return v
		end
	end
end
function UIRechargeTitle:sortListView( data )
	dump(data)
	local finishData = {}
	local unFinishData = {}
	
	for i,v in ipairs(data) do
		if v.status>0 then
			table.insert(finishData, v)
		else
			table.insert(unFinishData, v)
		end
	end

	local newData = {}
	for i,v in ipairs(unFinishData) do
		table.insert(newData, v)
	end
	for i,v in ipairs(finishData) do
		table.insert(newData, v)
	end
	return newData
end

function UIRechargeTitle:weekRedDot( ... )
    if g_is_ios_check then
        return 
    end
    local data = {}
    for i,v in pairs(ActivityCache.datacaches) do
        if v.sinfo then
            if v.sinfo.activityid == 1026 and v.sinfo.picture == 1 then
                data = v
                break
            end
        else
            if v.activityid == 1026 and v.picture == 1 then
                data = v
                break
            end
        end
    end

    local dayData = {}
    for i,v in ipairs(data.rule) do
        if v.ruletype == 1035 then
           
        elseif  v.ruletype == 1002  then
            -- dayData = v
            table.insert( dayData,v )
        elseif v.ruletype ==  1023 then 
            
        end 
    end
    local isShowRedDot = false
    for i,v in ipairs(dayData) do
        if v.rewardstatus > 0 then
        else
            isShowRedDot = true
            -- return 
            break
        end
    end
    if not isShowRedDot then
        -- g_gray(self.nodes.Button_daily_gift)
        -- self.nodes.Button_daily_gift:setEnabled(false)
        -- self:remReddot(self.nodes.Button_daily_gift)
        self:remReddot(self.nodes.Button_daily)
    else
        -- self:remReddot(self.nodes.Button_daily_gift)
        -- self:remReddot(self.nodes.Button_daily)
        -- self:addReddot(self.__cname, self.nodes.Button_daily_gift, -20, -20, handler(self,self.dailyReddot), 1)
        -- self:addReddot(self.__cname, self.nodes.Button_daily, -15, -32, handler(self,self.dailyReddot), 1)
        -- if not self.nodes.Button_daily_gift.imagePush then
        --     self:addReddot(self.__cname, self.nodes.Button_daily_gift, -20, -20, handler(self,self.dailyReddot), 1)
        -- end
        if not self.nodes.Button_daily.imagePush then
            self:addReddot(self.__cname, self.nodes.Button_daily, -15, -32, handler(self,self.dailyReddot), 1)
        end
        self:showReddot()
    end
    -- self:remReddot(self.nodes.Button_vip)
    if not self.nodes.Button_vip.imagePush then
        self:addReddot(self.__cname, self.nodes.Button_vip, -15, -32, ActivityCache.vipDayReddot, 3)
    end

end

function UIRechargeTitle:weekGift()
    
    self.nodes.ListView_daily:removeAllItems()
    -- UIBase:addTouchEventListenerWithType(self.nodes.Button_daily_gift,handler(self,self.getDayilAwary))
    UIBase:addTouchEventListenerWithType(self.nodes.Button_one,handler(self,self.goPay))
    local data = {}
    for i,v in pairs(ActivityCache.datacaches) do
        if v.sinfo then
            if v.sinfo.activityid == 1026 and v.sinfo.picture == 1 then
                data = v
                break
            end
        else
            if v.activityid == 1026 and v.picture == 1 then
                data = v
                break
            end
        end
    end
    -- printLog(data)
    self.weekGiftGmid = data.gmid
    local giftData = {}
    local dayData = {}
    self.shopData = {}
    self.gift = {}
    self.giftDay1 = {}
    self.giftDay2 = {}
    self.giftPage = self.giftPage or 1
    self.giftFirst = true
    -- self.shopData.gmid = data.gmid
    for i,v in ipairs(data.rule) do
        -- print(v.ruletype )
        if v.ruletype == 1035 then
            local data = {}
            data.describe = v.describe
            data.rewardstatus = v.rewardstatus
            data.index = v.index
            data.progress = v.progress
            data.award = {}
            for i_,v_ in ipairs(v.award) do
                local award = {}
                award.count = v_.count
                award.rewardtype = v_.rewardtype
                award.configid = v_.configid
                table.insert( data.award,award )
            end
            data.shopData = RechargeCache.getRechargeDataByChargeid(v.condition[2])
            data.price = data.shopData.price
            for i_,v_ in ipairs(v.condition) do
                -- if v_ ~= 0 and v_ ~= 1  then
                --     for k,p in ipairs(RechargeCache.rechargelist) do
                --         if p.activityid == v_ then
                --             data.price = p.price
                --             data.shopData = p
                --             break
                --         end
                --     end
                -- end
                
                if i_ == 3  then
                    data.vip = v_
                    print(data.vip,"==============")
                end
                if i_ == 5 then
                    data.limit = v_
                end
                
            end
            data.condition = v.condition[4]
            table.insert( giftData,data )
        elseif  v.ruletype == 1002  then
            if v.condition[4] == 1 then
                self.giftDay1 = v
            elseif v.condition[4] == 2 then  
                self.giftDay2 = v  
            end
            
        elseif v.ruletype ==  1023 then 
            local data = {}
            local data = {}
            data.describe = v.describe
            data.rewardstatus = v.rewardstatus
            data.index = v.index
            data.progress = v.progress
            data.award = {}
            for i_,v_ in ipairs(v.award) do
                local award = {}
                award.count = v_.count
                award.rewardtype = v_.rewardtype
                award.configid = v_.configid
                table.insert( data.award,award )
            end
            data.condition = {}
            data.cost = {}
            for i_,v_ in ipairs(v.cost) do
               local cost = {}
               cost.configid = v_.configid
               cost.count = v_.count
               cost.rewardtype = v_.rewardtype
               table.insert( data.cost, cost )
            end
            for i_,v_ in ipairs(v.condition) do
                table.insert(  data.condition, v_ )
            end
            table.insert( self.shopData,data )
        end 
    end
    -- printLog(giftData)
    for i,v in ipairs(giftData) do
        if v.condition == 1 then
            self.gift[1] = self.gift[1] or {}
            table.insert( self.gift[1], v )
        elseif v.condition == 2 then
            self.gift[2] = self.gift[2] or {}
            table.insert( self.gift[2], v )
        end
    end
    if self.giftDay1.rewardstatus > 0 then
    else
        self:addReddot(self.__cname, self.nodes.Button_gift_1, -20, -20, handler(self,self.dailyReddot), 1)
    end
    if self.giftDay2.rewardstatus > 0 then
    else
        self:addReddot(self.__cname, self.nodes.Button_gift_2, -20, -20, handler(self,self.dailyReddot), 1)
    end
    
    self:changeGift({index = self.giftPage})   
end

function UIRechargeTitle:updateGiftBtnsStats()
    for i,v in ipairs(self.btnGifts) do
        if i == self.giftPage then
            v:setBright(false)
            g_seekWidgetByName(v,"Text_gift"):setColor(cc.c3b(113,49,11 ))
        else
            v:setBright(true)    
            g_seekWidgetByName(v,"Text_gift"):setColor(cc.c3b(242,226,176 ))
        end
    end
end

function UIRechargeTitle:changeGift(sender)
    if self.giftFirst then
    else
        if sender.index == self.giftPage then
            return 
        end
    end
    local dayData = {}
    if sender.index == 1 then
        dayData = self.giftDay1
    else
        dayData = self.giftDay2
    end

    
    -- self.nodes.Button_daily_gift.data = dayData
    self.giftPage = sender.index
    self:updateGiftBtnsStats()
    self.giftFirst = false
    self.nodes.ListView_daily:removeAllItems()
    local giftData = self.gift[sender.index]
    local allPrice = 0
    local isCanOneKey = true
    printLog(dayData)
    local itemfree = self.nodes.Panel_buy_daily:clone()
    g_seekWidgetByName(itemfree,"Text_name"):setString(dayData.describe)
    for i,v in ipairs(dayData.award) do
        local nitem = G_ItemAll:icon({configid = v.configid,netData = v})
        local panel_item  = self.nodes.Panel_item:clone()
        local ListView_list_daily = g_seekWidgetByName(itemfree,"ListView_list_daily")
       
        panel_item:addChild(nitem)
        g_showItemTips(panel_item,{configid = v.configid})
        if v.configid == 8002 then
            nitem:showDouble()
        end
        ListView_list_daily:pushBackCustomItem(panel_item)
    end
    local Image_buy_free = g_seekWidgetByName(itemfree,"Image_buy")
    Image_buy_free:loadTexture("ui_rechargetitle_36.png",1)
    local Button_pice_free = g_seekWidgetByName(itemfree,"Button_pice")
    local Text_rice_free = g_seekWidgetByName(itemfree,"Text_rice")
    local Image_sell_free = g_seekWidgetByName(itemfree,"Image_sell")
    local Text_limit_free = g_seekWidgetByName(itemfree,"Text_limit")
    if dayData.rewardstatus == 0 then
        g_disGray(Button_pice_free)
        Image_sell_free:hide()
        Text_rice_free:setString(g_getStrById(2813))
        Button_pice_free.data = dayData
        Text_limit_free:setString(string.format(g_getStrById(270),"1"))
        UIBase:addTouchEventListenerWithType(Button_pice_free,handler(self,self.getDayilAwary)) 

    else
        Text_limit_free:setString(string.format(g_getStrById(270),"0"))
        g_gray(Button_pice_free)
        Text_rice_free:setString(g_getStrById(1987))
        Button_pice_free:setEnabled(false)
        Image_sell_free:hide()
    end

    g_disGray(Button_pice_free)
    if dayData.rewardstatus > 0 then
        self:remReddot(Button_pice_free)
        g_gray(Button_pice_free)
    else
        if not Button_pice_free.imagePush then
            self:addReddot(self.__cname, Button_pice_free, -20, -20, handler(self,self.dailyReddot), 1)
        end
        if not self.nodes.Button_daily.imagePush then
        end
        self:showReddot()
    end
    self.Button_pice_free = Button_pice_free
    
    self.nodes.ListView_daily:pushBackCustomItem(itemfree)
    local plist = {}
    for i,v in ipairs(giftData) do
        if i ~= #giftData then
            local item = self.nodes.Panel_buy_daily:clone()
            local Text_name = g_seekWidgetByName(item,"Text_name")
            local Text_describe = g_seekWidgetByName(item,"Text_describe")
            local ListView_list_daily = g_seekWidgetByName(item,"ListView_list_daily")
            local Text_limit = g_seekWidgetByName(item,"Text_limit")
            local Button_pice = g_seekWidgetByName(item,"Button_pice")
            local Text_rice = g_seekWidgetByName(item,"Text_rice")
            local Image_sign = g_seekWidgetByName(item,"Image_sign")
            local Image_sell = g_seekWidgetByName(item,"Image_sell"):hide()
            if v.limit == 0 or not v.limit then
                Text_limit:hide()
                Image_sign:hide()
                Text_rice:setString(g_getChannelPaypriceByPaydata(v.shopData) )
            else
                Text_limit:setString(string.format(g_getStrById(270),v.limit - v.progress))  
                if v.limit <= v.progress or g_getPlayerVipLevel() < v.vip then
                    g_gray(Button_pice)
                    Button_pice:setEnabled(false)
                    isCanOneKey = false
                    if v.limit == v.progress then
                        Text_rice:setString(g_getStrById(1987))
                    else
                        Text_rice:setString(g_getChannelPaypriceByPaydata(v.shopData) )
                    end
                else
                    UIBase:addTouchEventListenerWithType(Button_pice,handler(self,self.goPay))    
                    Text_rice:setString(g_getChannelPaypriceByPaydata(v.shopData) )
                end      
            end
            local Image_name_bg = g_seekWidgetByName(item,"Image_name_bg")
            g_loadTextureByCode(Image_name_bg,"res/icon/UIActivity/activity_vip_"..math.min(4,i)..".png",self)
            Text_name:setString(v.describe)
            -- Text_name:setString(v.shopData.describe)
            local Text_describe = g_replaceRichText(Text_describe)
            Text_describe:setString(v.shopData.describe)
            Text_describe:formatText()
            for i,v in ipairs(v.award) do
                local nitem = G_ItemAll:icon({configid = v.configid,netData = v})
                local panel_item  = self.nodes.Panel_item:clone()
                panel_item:addChild(nitem)
                g_showItemTips(panel_item,{configid = v.configid})
                if v.configid == 8002 then
                    nitem:showDouble()
                end
                ListView_list_daily:pushBackCustomItem(panel_item)
            end
            -- Text_rice:setString(v.price)
            
            allPrice = allPrice + v.price
            table.insert(plist, v.shopData)
            Button_pice.data = v.shopData
            self.nodes.ListView_daily:pushBackCustomItem(item)
        end
    end
    local oneData = giftData[#giftData]
    -- self.nodes.Text_key:hide()
    if FAXINGNAME == 'moya' then
        if g_moya_pay_commodity then
            local totolprice = 0
            local curtype
            for i,v in ipairs(plist) do
                for m,n in ipairs(g_moya_pay_commodity) do
                    if n[1] == v.commodityid then
                        totolprice = totolprice + tonumber(string.sub(n[2], string.find(n[2], '%d'), string.len(n[2])))
                        if not curtype then
                            curtype = string.sub(n[2], 1, string.find(n[2], '%d') - 1)
                        end
                    end
                end
            end
            self.nodes.Text_aigo:setString(string.format(g_getStrById(268)..curtype..'%s',totolprice))
        else
            self.nodes.Text_aigo:setString(string.format(g_getStrById(268)..g_getCoinCharacterByCoin(oneData.shopData)..'%s',allPrice))
        end
    else
        self.nodes.Text_aigo:setString(string.format(g_getStrById(268)..g_getCoinCharacterByCoin(oneData.shopData)..'%s',allPrice))
    end
    self.nodes.Text_key:setString(g_getChannelPaypriceByPaydata(oneData.shopData))
    -- self.nodes.Text_now:setString(string.format( g_getStrById(1849),oneData.price ))
    if not self.Text_chat_info_content then
        self.Text_chat_info_content ,self.calWidth = g_createRichLabelByCopy(self.nodes.Text_now, g_getStrById(3119),OUTLINE_FLAG)
        self.width = math.min(self.nodes.Text_now:getContentSize().width,self.calWidth + 20)
        self.Text_chat_info_content:setContentSize(self.width,0)
        self.Text_chat_info_content:ignoreContentAdaptWithSize(false)
        self.Text_chat_info_content:formatText()
    end

    
    self.nodes.Button_one.data = oneData.shopData
    self.nodes.Button_one.vip = oneData.vip
    if not isCanOneKey or oneData.limit <= oneData.progress  then
        g_gray(self.nodes.Button_one)
    else
        g_disGray(self.nodes.Button_one)
        -- self.nodes.Button_one:setEnabled(false)
    end 
end


function UIRechargeTitle:dailyReddot()
    return true
end

function UIRechargeTitle:getDayilAwary(sender)
    if self.giftPage == 1 then
        self:remReddot(self.Button_gift_1)
    elseif    self.giftPage == 2 then
        self:remReddot(self.Button_gift_2)
    end
    local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
    reader.gmid = self.weekGiftGmid
    reader.index = sender.data.index
    reader.count = 1
    NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
end

function UIRechargeTitle:privilegeGift()
    local data = RechargeCache.giftlist
    local tqData = {}
    for i,v in ipairs(data) do
        if v.rechargetype == 4 then
            local sort = 0
            for k,m in ipairs(g_tabSrc("TAB_ActivityChargegift")) do
                if v.giftid == m.giftid then
                    sort = m.Sort
                end
                if v.giftid == 22007 and v.surplustime <= 0 and g_player.lv < g_tab("TAB_GlobleValue",10303,"Value") then
                    sort = 0
                end
            end
            v.sort = sort
            if sort > 0 then
                table.insert(tqData,v)
            end
        end
    end
    if not string.find(FAXINGNAME,"moya") then
        self.needcomparetime = nil
    end
    if self.needcomparetime and self.comparedata then
        local surplustimestutas = false
        self.needcomparetime = nil
        for i,v in ipairs(tqData) do
            if self.comparedata[v.giftid] ~= v.surplustime then
                surplustimestutas = true
            end
        end
        if surplustimestutas then
        else
            return
        end
    end

    dump(tqData)
    table.sort( tqData,function (a,b)
        return a.sort < b.sort
    end)
    print(debug.traceback())
    self.nodes.ListView_shop:removeAllItems()
    if g_is_ios_check then
        local args = {
            parentUI = self, -- 父节点
            listView = self.nodes.ListView_shop, -- 列表
            num = 2, --每行多少列
            datas = tqData, --所有数据
            item = self.nodes.Panel_buy_shop, -- 需要多次创建的控件
            updateFunc = handler(self,self.updateList), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
            maxNum = #tqData, --最大数据  应该跟datas 长度 一样
            itemAction = nil, -- 控件效果 有默认的
            parentLayer = nil, -- 默认参数 可以不传
            boder = nil, -- 默认参数 可以不传 会自动计算
            index = nil, -- 默认参数 可以不传 默认从1 开始
            haveAction = nil, -- 是否要动画
            showNum = 9 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
        }
        self.nodes.ListView_shop:stopAllActions()
        g_createListViewItemNew(args)
    else
        local args = {
            parentUI = self, -- 父节点
            listView = self.nodes.ListView_shop, -- 列表
            num = 2, --每行多少列
            datas = tqData, --所有数据
            item = self.nodes.Panel_buy_shop, -- 需要多次创建的控件
            updateFunc = handler(self,self.updateList), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
            maxNum = #tqData, --最大数据  应该跟datas 长度 一样
            itemAction = nil, -- 控件效果 有默认的
            parentLayer = nil, -- 默认参数 可以不传
            boder = nil, -- 默认参数 可以不传 会自动计算
            index = nil, -- 默认参数 可以不传 默认从1 开始
            haveAction = nil, -- 是否要动画
            showNum = 9 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
        }
        self.nodes.ListView_shop:stopAllActions()
        g_createListViewItemNew(args)    
    end


   

    -- for i,v in ipairs(data) do
    --     if v.rechargetype == 4 then
    --         dump(v)
           
           
    --     end
    -- end
end

function UIRechargeTitle:getgiftdescribe(gift)
    for i,v in ipairs(g_tabSrc('TAB_ActivityChargegift')) do
        if gift.giftid == v.giftid then
            return v.s_describe
        end
    end
    return gift.describe
end

function UIRechargeTitle:updateList(item)
      local item = item
         local v = item.data
            local des = g_seekWidgetByName(item,"Text_describe_shop")
            local ListView_list_shop = g_seekWidgetByName(item,"ListView_list_shop")
            local Text_name_shop = g_seekWidgetByName(item,"Text_name_shop")
            local Image_box_shop = g_seekWidgetByName(item,"Image_box_shop")
            local Button_pice = g_seekWidgetByName(item,"Button_pice")
            local Text_rice = g_seekWidgetByName(item,"Text_rice")
            local Image_sign = g_seekWidgetByName(item,"Image_sign")
            local Image_sellover = g_seekWidgetByName(item,"Image_sellover")
            local btn = g_seekWidgetByName(item,"Button_coin_demon"):hide()
            local Image_coin_demon = g_seekWidgetByName(item,"Image_coin_demon")
            local Text_coin_demon = g_seekWidgetByName(item,"Text_coin_demon")
            local Text_havedays = g_seekWidgetByName(item,"Text_havedays"):hide()
            local Image_buy_shop = g_seekWidgetByName(item,"Image_buy_shop")
            UIBase:addTouchEventListenerWithType(Button_pice,handler(self,self.goBuyGift))
            UIBase:addTouchEventListenerWithType(btn,handler(self,self.goBuyGift))
            Image_sellover:hide()
            des:setString(self:getgiftdescribe(v))
            local giftidpic
            for j,k in ipairs(g_tabSrc('TAB_ActivityChargegift')) do
                if k.giftid == v.giftid then
                    giftidpic = v.icon
                end
            end
            if g_is_ios_check then
                -- Text_name_shop:setString(v.title)
                g_loadTextureByCode(Text_name_shop,"res/icon/UIRechargeTitle/rechargetitle_"..(22000 + giftidpic)..".png",self)
            else
                g_loadTextureByCode(Text_name_shop,"res/icon/UIRechargeTitle/rechargetitle_"..(22000 + giftidpic)..".png",self)
            end
            g_loadTextureByCode(Image_sign,"res/icon/UIRechargeTitle/rechargetitle_limit_"..v.icon..".png",self)
            if GAME_NAME == "xiyou" then
                local Image_box_name = g_seekWidgetByName(item,"Image_box_name")
                g_loadTextureByCode(Image_box_name,"res/icon/UIActivity/activity_boxtitle_"..v.icon..".png")
                
            end

            if v.buycount >= v.buymax or v.viplv > g_getPlayerVipLevel() then
                if v.buycount >= v.buymax then
                    if v.surplustime > 0 then
                        Button_pice:hide()
                        Text_havedays:show()
                        Text_havedays:removeAllChildren()
                        Text_havedays:setFontSize(30)
                        if math.floor((v.surplustime - g_server_time)/ 86400) >0 then

                            -- Text_rice:setString(string.format(g_getStrById(1988), math.floor((v.surplustime - g_server_time) / 86400)))  
                            local Text_chat_info_content , calWidth =    g_createRichLabelByCopy(Text_havedays,string.format(string.format(g_getStrById(1988), math.floor((v.surplustime - g_server_time) / 86400))))
                        else
                            -- Text_rice:setString(g_getStrById(2079))   
                            Text_havedays:setFontSize(20)

                            local Text_chat_info_content , calWidth = g_createRichLabelByCopy(Text_havedays,g_getStrById(2079))
                            -- Text_chat_info_content:setFontSize(30)
                        end
                        g_gray(Button_pice)
                    else
                        if v.costtype == 2 then
                            g_loadTextureByCode(Image_buy_shop,"res/icon/UIRechargeTitle/rechargetitle_bg_2.png",self)
                        else
                            g_loadTextureByCode(Image_buy_shop,"res/icon/UIRechargeTitle/rechargetitle_bg_1.png",self)
                        end
                        g_loadTextureByCode(Text_name_shop,"res/icon/UIRechargeTitle/rechargetitle_else_"..v.giftid..".png",self)
                        -- Text_rice:setString(g_getStrById(1990))  
                        -- Text_rice:setString(g_getStrById(959))  
                        Text_havedays:hide()
                        Image_sellover:show()
                        Button_pice:hide()
                        g_gray(Button_pice)
                    end
                else
                    if v.costtype == 1 then
                        Text_rice:setString(g_getChannelPaypriceByPaydata(v) )
                    elseif v.costtype == 2 then
                        -- g_createRichLabelByCopy(Text_rice, string.format('%s#I(T0)res/icon/ItemSmall/itemsmall_%s.png', v.costnum, 8002))
                        btn:show()
                        Button_pice:hide()
                        g_loadTextureByCode(Image_coin_demon,"res/icon/Item/item_".. 8002 .. ".png",self)
                        
                        if g_is_ios_check then
                            -- Text_name_shop:setString(v.title)
                            g_loadTextureByCode(Image_buy_shop,"res/icon/UIRechargeTitle/rechargetitle_bg_2.png",self)
                            g_loadTextureByCode(Text_name_shop,"res/icon/UIRechargeTitle/rechargetitle_else_"..v.giftid..".png",self)
                        else
                            g_loadTextureByCode(Image_buy_shop,"res/icon/UIRechargeTitle/rechargetitle_bg_2.png",self)
                            g_loadTextureByCode(Text_name_shop,"res/icon/UIRechargeTitle/rechargetitle_else_"..v.giftid..".png",self)
                        end
                        
                        Text_coin_demon:setString(v.costnum)
                    elseif v.costtype == 3 then
                        btn:show()
                        Button_pice:hide()
                        -- g_loadTextureByCode(Image_coin_demon,"res/icon/Item/item_".. 8001 .. ".png",self)
                        if g_is_ios_check then
                            g_createRichLabelByCopy(Text_rice, string.format('%s#I(T0)res/icon/ItemSmall/itemsmall_%s.png', v.costnum, 8001))
                        else
                            g_loadTextureByCode(Image_coin_demon,"res/icon/Item/item_".. 8001 .. ".png",self)
                            Text_coin_demon:setString(v.costnum)
                        end
                        -- g_createRichLabelByCopy(Text_rice, string.format('%s#I(T0)res/icon/ItemSmall/itemsmall_%s.png', v.costnum, 8001))
                    end
                    g_gray(Button_pice)
                end
            else
                if v.costtype == 1 then
                    Text_rice:setString(g_getChannelPaypriceByPaydata(v) )
                elseif v.costtype == 2 then
                    -- g_createRichLabelByCopy(Text_rice, string.format('%s#I(T0)res/icon/ItemSmall/itemsmall_%s.png', v.costnum, 8002))
                    btn:show()
                    Button_pice:hide()
                    g_loadTextureByCode(Image_coin_demon,"res/icon/Item/item_".. 8002 .. ".png",self)
                    if g_is_ios_check then
                        -- Text_name_shop:setString(v.title)
                        g_loadTextureByCode(Text_name_shop,"res/icon/UIRechargeTitle/rechargetitle_else_"..v.giftid..".png",self)
                        g_loadTextureByCode(Image_buy_shop,"res/icon/UIRechargeTitle/rechargetitle_bg_2.png",self)
                    else
                        g_loadTextureByCode(Text_name_shop,"res/icon/UIRechargeTitle/rechargetitle_else_"..v.giftid..".png",self)
                        g_loadTextureByCode(Image_buy_shop,"res/icon/UIRechargeTitle/rechargetitle_bg_2.png",self)
                        
                    end
                    
                    self:remReddot(btn)
                    if ItemCache.getItemCount(8002) >= v.costnum then
                        self:addReddot(self.__cname, btn, -8, -8, nil, 1,nil,nil,1)
                    end
                    -- self:showReddot()
                    Text_coin_demon:setString(v.costnum)
                elseif v.costtype == 3 then
                    if g_is_ios_check then
                        g_createRichLabelByCopy(Text_rice, string.format('%s#I(T0)res/icon/ItemSmall/itemsmall_%s.png', v.costnum, 8001))
                    else
                        g_loadTextureByCode(Image_coin_demon,"res/icon/Item/item_".. 8001 .. ".png",self)
                        Text_coin_demon:setString(v.costnum)
                    end
                    -- 
                    btn:show()
                    Button_pice:hide()
                    
                end
            end
            Button_pice.data = v
            btn.data = v
            for i_,v_ in ipairs(v.award) do
                local data = {}
                data.configid = v_.objid
                data.count = v_.num
                local nitem = G_ItemAll:icon({configid = data.configid,netData = data})
                local item = self.nodes.Panel_item:clone()
                item:addChild(nitem)
                g_showItemTips(item,{configid = data.configid})
                ListView_list_shop:pushBackCustomItem(item)

            end
           
            -- g_loadTextureByCode(Image_box_shop,"res/icon/UIActivity/activity_box_"..v.icon..".png",self)

           
            -- self.nodes.ListView_shop:pushBackCustomItem(item)

end

function UIRechargeTitle:goBuyGift(sender)
    if sender.data.costtype == 1 then
        local info = sender.data
        local args = {
                recharId = sender.data.product, --商品id
                productName =sender.data.title, --商品名
                productDes =sender.data.describe, --商品描述
                price = sender.data.costnum, -- 价格
                currency =info.currency, --币种 cyn  usd
                rechargeproduct = info.rechargeproduct,
                commodityid     = info.commodityid,
            }
        g_payFunc(args)
    else
        -- dump(sender.data)
        if ItemCache.getItemCount(8002) < sender.data.costnum then
            g_showItemNotEnough(8002)
            return 
        end
        local reader = recharge_pb.MSG_RECHARGE_BUY_REQ()
		reader.giftid = sender.data.giftid
		NetWorkManager.sendMsg(msg_pb.MSGID_RECHARGE_BUY_REQ, reader)
    end
end

function UIRechargeTitle:goPay(sender)
    if sender.vip and g_getPlayerVipLevel() <sender.vip then
        g_openTips(string.format( g_getStrById(1685), g_checkShowSvip( sender.vip)))
        return 
    end
    local info = sender.data
    local args = {
            recharId = info.product, --商品id
            productName =info.title, --商品名
            productDes =info.describe, --商品描述
            price = info.price, -- 价格
            currency =info.currency, --币种 cyn  usd
            rechargeproduct = info.rechargeproduct,
            commodityid     = info.commodityid,
        }
    g_payFunc(args)
end

function UIRechargeTitle:onMessage(msgid, reader)
    if msgid == msg_pb.MSGID_RECHARGE_GETRECHARGELIST_RESP then
        self.isFrist = true
        print("========",self.selectPage)
        self:changeType({index = self.selectPage})
     elseif  msgid == msg_pb.MSGID_ACTIVITY_NOTICECNANGE_RESP then
        -- self:close()
        if self.selectPage == 1 then
            for i,v in ipairs(reader.changelist) do
                if v.activityid == 1026 then
                    NetWorkManager.sendMsg(msg_pb.MSGID_RECHARGE_GETRECHARGELIST_REQ)
                end
            end
        end
    elseif msgid == msg_pb.MSGID_RECHARGE_GETVIPGIFT_RESP then--购买
        if reader.returncode == 0 then
            g_award(reader)
            if reader.gifttype == 0 then
                for i,v in ipairs(vipCache.info.vipgiftlist) do
                    v.status = 1
                end
            end
            if self.vipSelectItem then
                self:vipGift(self.vipSelectItem)
            end
        end    
    elseif msgid == msg_pb.MSGID_RECHARGE_BUY_RESP then
        if reader.returncode == 0 then
            NetWorkManager.sendMsg(msg_pb.MSGID_RECHARGE_GETRECHARGELIST_REQ)
            self.isFrist = true
            self:changeType({index = self.selectPage})
        end
	elseif msgid == msg_pb.MSGID_ACTIVITY_GETDATA_RESP and reader.returncode == 0 then  		--活动领奖
        if reader.returncode == 0 then
            if self.selectPage == 3 then
                -- NetWorkManager.sendMsg(msg_pb.MSGID_RECHARGE_GETRECHARGELIST_REQ)
                for i,v in ipairs(reader.list) do
                    if v.activityid == 1026 then
                        self.isFrist = true
                        self:changeType({index = self.selectPage})
                    end
                end
               
            end
           
        end
    elseif msgid == msg_pb.MSGID_PLAYER_UPDATE_RESP then
        if GAME_NAME == "xiyou" then
            self.Text_coins_num_1:setString(g_getBigNumString(g_player.diamond))
        end
	end
end
return UIRechargeTitle