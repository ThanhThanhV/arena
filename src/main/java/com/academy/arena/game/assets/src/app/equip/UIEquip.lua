local UIEquip = class("UIEquip",UIBase)

function UIEquip:onInit()
    self.csbPath = "res/ccs/UIEquip.csb"
    self:createNode()
    if GAME_NAME == "xiyou" then
        g_manager:find("UIMainHome"):hide()

        self.Text_coins_num_1 = g_seekWidgetByName(self._root,"Text_coins_num_1")
        g_setString(self.Text_coins_num_1,g_player.gold)
        self.Button_coins_add_1 = g_seekWidgetByName(self._root,"Button_coins_add_1",handler(self,self.gotoGold))
        self.Image_coins_1 = g_seekWidgetByName(self._root,"Image_coins_1")

    end
    g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
    if #self._args == 0 then
        self.selectPage = 1
    else
        self.selectPage = self._args[1]    
    end
    
    self.selectPageEquip = 1
    self.isFirstIn = true
    self.isEquip = true
    self.num = 1
    self.runeNum = 5
    self.isAuto = false
    self.Panel_equip = g_seekWidgetByName(self._root,"Panel_equip"):hide()
    self.Panel_treasure = g_seekWidgetByName(self._root,"Panel_treasure"):hide()
    self.Panel_item_low = g_seekWidgetByName(self._root,"Panel_item_low")
    self.Panel_item_high = g_seekWidgetByName(self._root,"Panel_item_high")
    self.Button_minus = g_seekWidgetByName(self._root,"Button_minus",handler(self,self.equipMin))
    self.Button_add = g_seekWidgetByName(self._root,"Button_add",handler(self,self.equipAdd))
    self.Text_compos_num = g_seekWidgetByName(self._root,"Text_compos_num")
    self.Text_coin_num = g_seekWidgetByName(self._root,"Text_coin_num")
    self.Image_coin = g_seekWidgetByName(self._root,"Image_coin")
    self.Button_equip_compose = g_seekWidgetByName(self.Panel_equip,"Button_compose",handler(self,self.equipCompose))
    self.Button_equip_onebond = g_seekWidgetByName(self.Panel_equip,"Button_onebond",handler(self,self.onkeyCompose))
    self.Button_account = g_seekWidgetByName(self._root,"Button_account",handler(self,self.openHelp))
    self.nodes.Text_auto:hide()
    self.CheckBox_auto = g_seekWidgetByName(self.nodes.Text_auto,"CheckBox_auto",handler(self,self.selectAuto))
    self.Panel_effect_equip = g_seekWidgetByName(self._root,"Panel_effect_equip")
    self.Panel_effect_rune = g_seekWidgetByName(self._root,"Panel_effect_rune")
    g_seekWidgetByName(self.Panel_equip,"Text_onebond")
    g_seekWidgetByName(self.Panel_equip,"Text_compose")
    if GameUserDefault.getString("UIEquip_CheckBox_auto_"..g_player.id) == "true" then
        self.isAuto = true
    end
    self.CheckBox_auto:setSelected(self.isAuto)
    if (g_player.lv >= g_tab("TAB_TreasureRule", 1, 'OpenLv') and g_player.worldLv >= g_tab("TAB_TreasureRule", 1, 'OpenWorldLv')) or g_player.lv >= g_tab("TAB_TreasureRule", 1, 'OpenLv2') then
        self.nodes.Panel_two:hide()
        self.nodes.Panel_three:show()
        self.Button_equip = g_seekWidgetByName(self.nodes.Panel_three,"Button_equip",handler(self,self.changeType), nil, 1.0)
        self.Button_runes = g_seekWidgetByName(self.nodes.Panel_three,"Button_runes",handler(self,self.changeType), nil, 1.0)
        self.Button_treasure = g_seekWidgetByName(self.nodes.Panel_three,"Button_treasure",handler(self,self.changeType), nil, 1.0)
        self.btns = {
            self.Button_equip,self.Button_runes,self.Button_treasure
        }
        if g_is_ios_check then
            self.Button_runes:hide()
            self.Button_equip:setPositionX(self.Button_equip:getPositionX() + self.Button_runes:getContentSize().width / 2)
            self.Button_treasure:setPositionX(self.Button_treasure:getPositionX() - self.Button_runes:getContentSize().width / 2)
        end
        for i,v in ipairs(self.btns) do
            v.index = i
        end
    else
        self.nodes.Panel_two:show()
        self.nodes.Panel_three:hide()
        self.Button_equip = g_seekWidgetByName(self.nodes.Panel_two,"Button_equip",handler(self,self.changeType), nil, 1.0)
        self.Button_runes = g_seekWidgetByName(self.nodes.Panel_two,"Button_runes",handler(self,self.changeType), nil, 1.0)
        self.btns = {
            self.Button_equip,self.Button_runes
        }
        if g_is_ios_check then
            self.Button_runes:hide()
            self.Button_equip:setPositionX(self.Button_equip:getPositionX() + self.Button_runes:getContentSize().width / 2)
            self.Button_equip:hide()
            self.nodes.Button_go_rune:hide()
        end
        for i,v in ipairs(self.btns) do
            v.index = i
        end
    end

    self.typeBtns = {}
    for i=1,5 do
        local btn = g_seekWidgetByName(self._root,"Button_equip_"..i,handler(self,self.changeEquipType))
        btn.index = i
        table.insert( self.typeBtns,btn )
        g_seekWidgetByName(btn,"Text_btn")
    end

    self.Button_records = g_seekWidgetByName(self._root,"Button_records",handler(self,self.records))
    self.ListView_equip = g_seekWidgetByName(self._root,"ListView_equip")
    self.Panel_equip_item = g_seekWidgetByName(self._root,"Panel_equip_item")
    g_seekWidgetByName(self.Panel_equip_item,"image_select"):hide()

    self:addTouchEventListenerWithType(self.nodes.Button_tre_list, handler(self, self.treTouchHandler))
    self:addTouchEventListenerWithType(self.nodes.Button_add_once, handler(self, self.treTouchHandler))
    self:addTouchEventListenerWithType(self.nodes.Button_make_new , handler(self, self.treTouchHandler))
    self:addTouchEventListenerWithType(self.nodes.Button_make_new , handler(self, self.treTouchHandler))
    self.Button_tips_1 = g_seekWidgetByName(self.Panel_treasure, 'Button_tips_1', handler(self, self.treTouchHandler))
    self.Button_tips_2 = g_seekWidgetByName(self.Panel_treasure, 'Button_tips_2', handler(self, self.treTouchHandler))
    for i=1,3 do
        local Panel_tre = g_seekWidgetByName(self.Panel_treasure, 'Panel_tre_'..i, handler(self, self.treTouchHandler))
        Panel_tre.index = i
    end

    self.Panel_runes = g_seekWidgetByName(self._root,"Panel_runes"):hide()
    self.rune = {}
    self.runeAdd = {}
    for i=1,5 do
        local panel = g_seekWidgetByName(self._root,"Panel_rune_"..i,handler(self,self.addRune))
        panel.index = i
        local btn = g_seekWidgetByName(panel,"Button_add",handler(self,self.addRune))
        btn.index = i
        table.insert( self.runeAdd,btn )
        table.insert( self.rune, panel)
    end
    self.selectRune = {}
    self.Panel_rune_high = g_seekWidgetByName(self._root,"Panel_rune_high")
    self.Panel_success = g_seekWidgetByName(self._root,"Panel_success")
    self.Text_success = g_seekWidgetByName(self._root,"Text_success")
    self.Text_success_des = g_seekWidgetByName(self._root,"Text_success_des")
    self.Text_success_cost_num = g_seekWidgetByName(self._root,"Text_success_cost_num")
    self.Image_success_cost_num = g_seekWidgetByName(self._root,"Image_success_cost_num")
    -- self.Panel_melting_effect = g_seekWidgetByName(self._root,"Panel_melting_effect")
    self.Panel_melting_effect_cut = g_seekWidgetByName(self._root,"Panel_melting_effect_cut")
    self.Panel_melting_effect = g_seekWidgetByName(self._root,"Panel_melting_effect")
    self.offline_effect = GameEffect.createEffect(self,4,34,nil,nil,false,false)
    self.offline_effect:addTo(self.Panel_melting_effect)
    self.offline_effect:setPosition(self.Panel_melting_effect:getContentSize().width/2,0)
    self.offline_effect:setAnimation(0,"animation",true)

    self.Button_go_rune = g_seekWidgetByName(self._root,"Button_go_rune",handler(self,self.openRune))
    self.Button_skill_show = g_seekWidgetByName(self._root,"Button_skill_show",handler(self,self.skillShow))
    self.Button_rune_compose = g_seekWidgetByName(self.Panel_runes,"Button_compose",handler(self,self.runeCompose))
    self.Button_rune_compose:setName("Button_rune_compose")
    self.Button_oneclick = g_seekWidgetByName(self.Panel_runes,"Button_oneclick",handler(self,self.oneCompose))
    self.Button_rune_add = g_seekWidgetByName(self.Panel_runes,"Button_rune_add",handler(self,self.equipAdd))
    self.Button_rune_minus = g_seekWidgetByName(self.Panel_runes,"Button_rune_minus",handler(self,self.equipMin))
    g_seekWidgetByName(self._root,"Text_melting_des")
    self.Text_melting_num = g_seekWidgetByName(self._root,"Text_melting_num")
    g_seekWidgetByName(self._root,"Text_tips_show")
    self.Text_rune_compos_num = g_seekWidgetByName(self._root,"Text_rune_compos_num")
    self.Text_need_num = g_seekWidgetByName(self._root,"Text_need_num")
    self.Button_melting = g_seekWidgetByName(self._root,"Button_melting",handler(self,self.openMelting))
    self.Button_epic = g_seekWidgetByName(self._root,"Button_epic",handler(self,self.openEpic))
    self.effY = self.Panel_melting_effect:getPositionY()
    self.posY = self.Panel_melting_effect:getContentSize().height/g_tab("TAB_GlobleValue",10022,"Value")
    self.Panel_melting_effect:setPosition(0,self.effY +math.min(g_player.smelt,g_tab("TAB_GlobleValue",10022,"Value"))*self.posY)
    self:changeType({index = self.selectPage})

    self:addReddot(self.__cname, self.nodes.Button_equip_1, -10, -6, ItemCache.reddotEquipTabs, 1, {buttontype = 1, itemtype = 4001})
    self:addReddot(self.__cname, self.nodes.Button_equip_2, -10, -6, ItemCache.reddotEquipTabs, 1, {buttontype = 1, itemtype = 4003})
    self:addReddot(self.__cname, self.nodes.Button_equip_3, -10, -6, ItemCache.reddotEquipTabs, 1, {buttontype = 1, itemtype = 4002})
    self:addReddot(self.__cname, self.nodes.Button_equip_4, -10, -6, ItemCache.reddotEquipTabs, 1, {buttontype = 1, itemtype = 4004})
    self:addReddot(self.__cname, self.nodes.Button_equip_5, -10, -31, ItemCache.reddotEquipTabs, 1, {buttontype = 1, itemtype = 4001, epic = true})
    self:addReddot(self.__cname, self.nodes.Button_runes, -85, -10, PlayerCache.reddotEquipMelting, 1)
    self:addReddot(self.__cname, self.nodes.Button_melting, -15, -15, PlayerCache.reddotEquipMelting, 1)
    self:showReddot()
end

function UIEquip:gotoGold( ... )
    g_openDlgWithName("UIGold")
end

function UIEquip:openHelp( ... )
    g_openDlgWithName("UIRule",nil,{7})
end

function UIEquip:openRune( ... )
    -- local isCan = false
    -- for i,v in ipairs(ItemCache.itemInfo) do
    --     if v.configid == g_tab("TAB_GlobleValue",10256,"Value") then
    --         isCan = true
    --     end
    -- end
    -- if not isCan then
    --     g_showTipsById(2940)
    --     return 
    -- end
    -- g_openDlgWithName("UIEquipRune",DlgManager._ui)
    local jump, open = g_checkCanJump(149)
    if jump then
        g_openDlgWithName("UIEquipRune",DlgManager._ui)
    end
    -- g_openUIBySouceType(149)
end

function UIEquip:changeType(sender)
	if self.isFirstIn then
	else
		if self.selectPage == sender.index then
			return
		end
    end
    self.isFirstIn = false
	self.selectPage = sender.index 
    self:updatePageBtns()
    if g_manager:find("UIWeakGuide") then
        g_checkWeakGuideOver(true,"UIEquip")
    end
    if self.selectPage == 1 then
        self.Panel_equip:show()
        self.Panel_runes:hide()                                                                 
        self.Panel_treasure:hide()  
        self:changeEquipType({index = self.selectPageEquip})
        self.nodes.Image_equip_bg:show()
        self.nodes.Image_equip_bg_1:hide()
    elseif self.selectPage == 2 then
        self.Panel_equip:hide()
        self.Panel_runes:show()  
        self.Panel_treasure:hide()  
        self:setRunePanel()  
        self.nodes.Image_equip_bg:show()
        self.nodes.Image_equip_bg_1:hide()
        if self.isAuto then
            self.nodes.Text_auto:show()
        end
    elseif self.selectPage == 3 then
        self.Panel_equip:hide()
        self.Panel_runes:hide()  
        self.Panel_treasure:show()  
        self:drawTreasure()
        self.nodes.Image_equip_bg:hide()
        self.nodes.Image_equip_bg_1:show()
    end
   
end

function UIEquip:updateBtnStage( ... )
    local isCan = g_player.runeacquired > 0
    -- for i,v in ipairs(ItemCache.itemInfo) do
    --     if v.configid == g_tab("TAB_GlobleValue",10256,"Value") then
    --         isCan = true
    --         break
    --     end
    -- end
    self.Button_go_rune:setBright(isCan)
    if not isCan then
        self.Button_go_rune:getVirtualRenderer():setState(1)
    else
        self.Button_go_rune:getVirtualRenderer():setState(0)
    end
end

function UIEquip:setRunePanel()
    self:updateBtnStage()
    self:setNum()
    self:setPrice()
end

function UIEquip:setPrice()
    local data = {}
    self.Panel_rune_high:removeAllChildren()
    for i,v in ipairs(g_tabSrc("TAB_RuneComp")) do
        if not self.selectRune[1] then
            break
        else
            if v.Itemid == self.selectRune[1].configid and #self.selectRune == v.NeedNum then
                data = v
                self.runeConfigid = i

                break
            end        
        end
    end
    
    if #self.selectRune <2   then
        self.Text_need_num:show()
        self.Text_need_num:setString(g_getStrById(871))
        self.Panel_success:hide()
        self.Panel_rune_high:setEnabled(false)
    else
        self.Text_need_num:hide()
        self.Panel_success:show()

        self.Text_success_cost_num:setString(data.u_Consume[1][2])
        self.Text_success:setString(g_getStrById(347).. data.Probability/100 .."%")
        self.nowProbability = data.Probability/100
        g_loadTextureByCode(self.Image_success_cost_num,"res/icon/Item/item_".. data.u_Consume[1][1] ..".png",self)

        local nitem = G_ItemAll:icon({configid = data.u_Success[1][1],netData = {configid =data.u_Success[1][1] ,count = 0 }})
        g_showItemTips(self.Panel_rune_high,{configid = data.u_Success[1][1],netData = data})
        self.Panel_rune_high:setEnabled(true)
        g_seekWidgetByName(nitem,"Text_num"):hide()
        self.Panel_rune_high:addChild(nitem)
    end

end

function UIEquip:runeCompose()
    if g_manager:find("UIWeakGuide") then
        g_checkWeakGuideOver(true,"UIEquip")
    end
    if self.Autoing then
        return
    end
    self.runeData = {}
    for i,v in ipairs(ItemCache.getItemAllInfo()) do
        if g_tab("TAB_Item",v.configid,"ButtonType") == 4 and v.heroid == 0 then
            table.insert( self.runeData,v )
        end
    end
    self.runeQuality = 1
    self.selectRune = {}
    self.runes = self:findRunes()
    -- dump(self.runes)
    -- dump(self.selectRune)
    if #self.runes == 0 then
        -- self.rune = {}
        g_showTipsById(364)
        return 
    else
        self:DrawRunes(self.runes) 
        self:autoCompass()   
    end
end

function UIEquip:autoCompass()
    if #self.selectRune >= #self.rune then
        self.nodes.Text_auto:show()
        if self.isAuto and not self.Autoing then
            self.Autoing = true
            self:oneCompose()
        end
    end
end

function UIEquip:selectAuto()
    self.isAuto = not self.isAuto
    GameUserDefault.setString("UIEquip_CheckBox_auto_"..g_player.id,tostring( self.isAuto))
    if self.isAuto then
        self:oneCompose()
    end
end

function UIEquip:DrawRunes(data)
    --10022
    
    self.selectRune = data
    -- dump(data)
    for i,v in ipairs(self.rune) do
        local Panel_rune_item = g_seekWidgetByName(v,"Panel_rune_item")
        g_seekWidgetByName(v,"Button_add"):show()
        Panel_rune_item:removeAllChildren()
    end
    for i,v in ipairs(data) do
        local rune = self.rune[i]
        rune.data = v
        local Panel_rune_item = g_seekWidgetByName(rune,"Panel_rune_item")
        g_seekWidgetByName(rune,"Button_add"):hide()
        local ndata = {}
        ndata.configid = v.configid
        local nitem = G_ItemAll:icon({configid = ndata.configid,netData = v})
        g_seekWidgetByName(nitem,"Text_num"):hide()
        Panel_rune_item:addChild(nitem)
    end
    self:setPrice()
end

function UIEquip:addRune()
    g_openDlgWithName("UIEquipRuneSelect",nil,self.selectRune)
end

function UIEquip:findRunes()
    if #self.selectRune >= self.runeNum then
        self.selectRune = {}
    end
    for i,v in ipairs(self.runeData) do
        if g_tab("TAB_Item",v.configid,"Quality") == self.runeQuality and not table.indexOf(self.selectRune,v) then
            table.insert( self.selectRune,v )
            if #self.selectRune >= self.runeNum then
                break
            end
        end
    end
    if #self.selectRune >=self.runeNum  then
        self.siNextFind = false
        self.runeQuality = 1
        return self.selectRune
    end
    print(#self.selectRune,self.runeNum,self.runeQuality)
    if #self.selectRune < 2  then
        if self.siNextFind and #self.selectRune >=2 then
            self.siNextFind = false
            self.runeQuality = 1
            return self.selectRune
        end
        self.runeQuality = self.runeQuality + 1
        self.selectRune = {}
        if self.runeQuality >4 then
            if self.siNextFind then
                self.siNextFind = false
                self.runeQuality = 1
                return self.selectRune
            end
            self.runeQuality = 1
            self.siNextFind = true
            return self:findRunes()
        else
            return  self:findRunes()   
        end
    elseif   #self.selectRune < self.runeNum and #self.selectRune >=2 then
        if self.siNextFind and #self.selectRune >=2 then
            self.siNextFind = false
            self.runeQuality = 1
            return self.selectRune
        end
        self.runeQuality = self.runeQuality + 1
        self.selectRune = {}
        if self.runeQuality >4 then
            self.runeQuality = 1
            if self.siNextFind then
                self.siNextFind = false
                self.runeQuality = 1
                return self.selectRune
            end
            self.siNextFind = true
            return self:findRunes()
        else
            return  self:findRunes()   
        end
    else 
        self.siNextFind = false
        self.runeQuality = 1
        return self.selectRune
    end
end

function UIEquip:oneCompose()
    if g_manager:find("UIWeakGuide") then
        g_checkWeakGuideOver(true,"UIEquip")
    end
    if #self.selectRune <2 then
        g_showTipsById(871)
        self.selectRune = {}
        return 
    end
    -- if self.selectRune[1] and self.selectRune[1]. then
    --     -- body
    -- end
    local data = {}
    for i,v in ipairs(g_tabSrc("TAB_RuneComp")) do
        if not self.selectRune[1]   then
            break
        else
            if v.NeedLv > g_player.lv then
                g_openTips(string.format( g_getStrById(7),v.NeedLv ))
                return 
            end
            if v.Itemid == self.selectRune[1].configid and #self.selectRune == v.NeedNum then
                data = v
                self.runeConfigid = i

                break
            end        
        end
    end

    if ItemCache.getItemCount(data.u_Consume[1][1]) < data.u_Consume[1][2] then
        g_showItemNotEnough(data.u_Consume[1][1])
        return 
    end

    local compfunc = function()
        local func = function()
            local reader = item_pb.MSG_ITEM_COMPOSE_RUNE_REQ()
            reader.configid = self.runeConfigid
            -- dump(self.selectRune)
            for i,v in ipairs(self.selectRune ) do
                reader.itemid:append(v.id)
            end
            
            NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_COMPOSE_RUNE_REQ,reader)
        end
        self.isFindNext = false

        local eff2 = GameEffect.createEffect(self,4,48,nil,handler(self,func),true)
    	
        eff2:addTo(self.Panel_effect_rune,3)	
        
        eff2:setPosition(self.Panel_effect_rune:getContentSize().width/2,self.Panel_effect_rune:getContentSize().height/2)
        eff2.effect:setAnimation(0,"animation_1",false)
    end

    if #self.selectRune <5 then
        g_openDlgWithName("UISureAgain"):setData(string.format(g_getStrById(3325), self.nowProbability..'%'), compfunc, nil, 1)
    else
        compfunc()
    end
end

function UIEquip:setEquipPanel()
    self.selsctData = nil
    self.equipData = {}
    self:stopAllActions()
    self.ListView_equip:removeAllChildren()
    for i,v in ipairs(g_tabSrc("TAB_EquipComp")) do
        local data = g_tab("TAB_Item",v.id)
        if data.ButtonType ~= 0 and data.ButtonType == 1 then
            self.equipData[i] = {configid = v.id,quality = data.Quality,star = data.Star,type = v.Type}
        end
    end
    self.data = {}
    local type = {4001,4003,4002,4004}
    for i,v in ipairs(self.equipData) do
        if g_tab("TAB_Item",v.configid,"ItemType") == type[self.selectPageEquip] and v.type ~= 2 then
            table.insert( self.data,v )
        end
    end
    table.sort( self.data,function(a,b)
        return a.configid<b.configid
    end)
    self.selsctData = self.data[1]
    local args = {
        parentUI = self, -- 父节点
        listView = self.nodes.ListView_equip, -- 列表
        num = 5, --每行多少列
        datas = self.data, --所有数据
        item = self.nodes.Panel_equip_item, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 20 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    g_createListViewItemNew(args)
    -- g_createListViewItem(self,self.ListView_equip,5,self.data,self.Panel_equip_item,handler(self,self.updateItem),#self.data,nil,nil,nil,nil)
    self.allItem = self.ListView_equip:getChildren()
 
    self.selectItem = self.allItem[1]
    -- dump(self.selsctData)
    g_seekWidgetByName(self.selectItem,"image_select"):show()
    self:setEquipCompose()
end

function UIEquip:setEquipCompose()
    
    self.compData = g_tab("TAB_EquipComp",self.selsctData.configid)
    local Panel_item = g_seekWidgetByName(self.Panel_item_low,"Panel_item")
    local nitem = G_ItemAll:icon({configid = self.selsctData.configid,netData = self.selsctData})
    Panel_item:removeAllChildren()
    local nextData = {}
    nextData.configid = self.compData.NeeditemId
    -- dump(self.compData)
    nextData.star = g_tab("TAB_Item",nextData.configid,"Star")
    local nitemNext = G_ItemAll:icon({configid = nextData.configid,netData = nextData})
    local LoadingBar_num = g_seekWidgetByName(self.Panel_item_low,"LoadingBar_num")
    local Text_shards_num = g_seekWidgetByName(self.Panel_item_low,"Text_shards_num")
    local count = ItemCache.getItemCount(nextData.configid )
    LoadingBar_num:setPercent(100*count/self.compData.NeedNum)
    Text_shards_num:setString(count.."/"..self.compData.NeedNum)
    self.Panel_item_high:addChild(nitem)
    self.Panel_item_high.data = self.selsctData
    Panel_item.data = nextData

    Panel_item:addChild(nitemNext)

    UIBase:addTouchEventListenerWithType(self.Panel_item_high,handler(self,self.touchItem))
    UIBase:addTouchEventListenerWithType(Panel_item,handler(self,self.touchItem))
    local num = math.floor( count/self.compData.NeedNum )
    print(count,self.compData.NeedNum,num)
    self.maxNum = num
    self.num = num
    self:setNum()
end


function UIEquip:touchItem(sender)
    local itemData = g_tab("TAB_Item",sender.data.configid)
    local data  = {score = 0, configid = sender.data.configid,Quality = itemData.Quality,ItemType = itemData.ItemType, star = itemData.Star,type = itemData.ButtonType,data = sender.data}

    g_openDlgWithName("UITipsEquip",nil,data)
end

function UIEquip:setNum()
    if self.selectPage == 2 then
        -- if self.maxNum <=0  then
        --     self.Button_rune_minus:setBright(false)
        --     self.Button_rune_add:setBright(false)
        --     self.Button_rune_minus:setEnabled(false)
        --     self.Button_rune_add:setEnabled(false)
        -- end
        if self.runeNum >= 5 then
            self.Button_rune_minus:setBright(true)
            self.Button_rune_add:setBright(false)
            self.Button_rune_minus:setEnabled(true)
            self.Button_rune_add:setEnabled(false)
        end
        if self.runeNum < 5 then
            self.Button_rune_minus:setBright(true)
            self.Button_rune_add:setBright(true)
            self.Button_rune_minus:setEnabled(true)
            self.Button_rune_add:setEnabled(true)
        end
        if self.runeNum <=2 then
            self.Button_rune_minus:setBright(false)
            self.Button_rune_add:setBright(true)
            self.Button_rune_minus:setEnabled(false)
            self.Button_rune_add:setEnabled(true)
        end
        self.Text_rune_compos_num:setString(self.runeNum)
        print(g_player.smelt)
        self.Text_melting_num:setString(g_player.smelt)
        -- self.LoadingBar_melting:setPercent(100*g_player.smelt/g_tab("TAB_GlobleValue",10022,"Value"))
        self.Panel_melting_effect:setPosition(0,self.effY +math.min(g_player.smelt,g_tab("TAB_GlobleValue",10022,"Value"))*self.posY)

    else
        if self.maxNum <=0  then
            self.Button_minus:setBright(false)
            self.Button_add:setBright(false)
            self.Button_minus:setEnabled(false)
            self.Button_add:setEnabled(false)
        end
        if self.num >= self.maxNum then
            self.Button_minus:setBright(true)
            self.Button_add:setBright(false)
            self.Button_minus:setEnabled(true)
            self.Button_add:setEnabled(false)
        end
        if self.num < self.maxNum then
            self.Button_minus:setBright(true)
            self.Button_add:setBright(true)
            self.Button_minus:setEnabled(true)
            self.Button_add:setEnabled(true)
        end
        if self.num <=1 then
            self.Button_minus:setBright(false)
            self.Button_add:setBright(true)
            self.Button_minus:setEnabled(false)
            self.Button_add:setEnabled(true)
        end
        self.Text_coin_num:setString(g_getBigNumString((self.compData.u_Consume[1][2])*self.num))
        if self.num >= g_tab("TAB_GlobleValue",10321,"Value") then
            self.Text_compos_num:setString(g_tab("TAB_GlobleValue",10321,"Value"))
            self.num = g_tab("TAB_GlobleValue",10321,"Value")
        else
            self.Text_compos_num:setString(g_getBigNumString(self.num))
        end
        g_loadTextureByCode(self.Image_coin,"res/icon/Item/item_"..self.compData.u_Consume[1][1]..".png",self)
    end
    
end

function UIEquip:equipMin()
    if self.selectPage == 1 then
        self.num = self.num - 1
        if self.num <= 1 then
            self.num = 1
        end
    else
        self.runeNum = self.runeNum - 1
        if self.runeNum <= 2 then
            self.runeNum = 2
        end
    end
    
    self:setNum()
end

function UIEquip:equipAdd()
    if self.selectPage == 1 then
        self.num = self.num + 1
        if self.num >= self.maxNum then
            self.num = self.maxNum
        end
    else
        self.runeNum = self.runeNum + 1
        if self.num >= 5 then
            self.num = 5
        end    
    end
    
    self:setNum()
end

function UIEquip:onExit()
    if g_manager:find("UIWeakGuide") then
        g_closeDlgWithName("UIWeakGuide")
    end
    if GAME_NAME == "xiyou" then
        g_manager:find("UIMainHome"):show()
    end
end

function UIEquip:equipCompose()
    -- dump(self.num)
    if self.num == 0 then
        g_showTipsById(812)
        return 
    end
    
    if self.compData.u_Consume[1][2]*self.num >ItemCache.getItemCount(self.compData.u_Consume[1][1])  then
        g_showItemNotEnough(self.compData.u_Consume[1][1])
        return 
    end


    local func = function()
        local reader = item_pb.MSG_ITEM_COMPOSE_EQUIPMENT_REQ()
        reader.configid = self.selsctData.configid
        reader.num = self.num
        NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_COMPOSE_EQUIPMENT_REQ,reader)
    end

    local eff2 = GameEffect.createEffect(self,4,50,nil,handler(self,func),true)
	
    eff2:addTo(self.Panel_effect_equip,3)	
    
    eff2:setPosition(self.Panel_effect_equip:getContentSize().width/2,self.Panel_effect_equip:getContentSize().height/2)
    eff2.effect:setAnimation(0,"animation",false)

    

   
end

function UIEquip:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_ITEM_SMELT_RESP and reader.returncode == 0 then
        self.Text_melting_num:setString(g_player.smelt)
        -- self:showReddot()

    elseif msgId == msg_pb.MSGID_ITEM_COMPOSE_EQUIPMENT_RESP then
        if reader.returncode == 0 then
            local data = {}
            for i,v in ipairs(reader.award) do
                data.configid = v.configid
                data.count = v.count
            end
            g_openDlgWithName("UIReward",nil,{data})
            if self.selectPageEquip == 5 then
                self:drawEpicPanel()
            else
                self:setEquipPanel()
            end
            -- self:showReddot()
            if g_manager:find("UIWeakGuide") then
                g_checkWeakGuideOver(true)
            end
        end
    elseif msgId == msg_pb.MSGID_ITEM_AUTO_COMPOSE_RESP then   
        if reader.returncode == 0 then
            -- self:showReddot()
        end 
    elseif msgId == msg_pb.MSGID_ITEM_COMPOSE_RUNE_RESP then
        if reader.returncode == 0 then
            local data = {}
            printLog(reader)
            for i,v in ipairs(reader.award) do
                local d = {}
                d.configid = v.configid
                d.count = v.count
                d.id = v.id
                table.insert( data,d )
            end
            if reader.succ == 0 then
                g_showTipsById(462)
                local str = string.format(g_getStrById(1641),data[1].configid,g_tab("TAB_Color",g_tab("TAB_Item",data[1].configid,"Quality"),"s_Color"),g_tab("TAB_Item",data[1].configid,"s_Name"),data[1].count,data[2].configid,g_tab("TAB_Item",data[2].configid,"s_Name"),g_tab("TAB_Color",g_tab("TAB_Item",data[2].configid,"Quality"),"s_Color"),data[2].count)
                g_showListTips(str,2)
                -- self:setNum()

            else
                if self.isAuto then
                    g_showListTips(string.format(g_getStrById(1646),g_tab("TAB_Item",data[1].configid,"s_Name"),data[1].count ),2)
                else
                    g_showTipsById(461)    
                    g_openDlgWithName("UIReward",nil,data)
                end
            end

            self.selectRune = {}
            self:updateBtnStage()
            self:DrawRunes(self.selectRune)
            print("------------------",g_player.smelt)
            self.Text_melting_num:setString(g_player.smelt)
            self.Panel_melting_effect:setPosition(0,self.effY +math.min(g_player.smelt,g_tab("TAB_GlobleValue",10022,"Value"))*self.posY)
            self.Panel_rune_high:removeAllChildren()
            self.Autoing = false
        end 
    elseif msgId == msg_pb.MSGID_ITEM_AUTO_COMPOSE_PRE_RESP then
        if reader.returncode == 0 then
            local data = {}
            for i,v in ipairs(reader.cost) do
                data.cost = {}
                data.cost.count = v.count
                data.cost.itemid = v.itemid
                if v.itemid == 8001 then
                    data.costcoin = v.count
                end
            end
            data.item = {}
            for i,v in ipairs(reader.item) do
                local itemdata = {}
                itemdata.count = v.count
                itemdata.itemid = v.itemid
                table.insert( data.item, itemdata )
            end
            self.onkeyComposeData = data
            local type = {4001,4003,4002,4004}
            -- dump(self.onkeyComposeData)
            if not self.onkeyComposeData or not self.onkeyComposeData.item or #self.onkeyComposeData.item == 0  or not self.onkeyComposeData.cost or self.onkeyComposeData.cost == 0 then
                g_showTipsById(1887)
                return 
            end
            g_openDlgWithName("UIEquipSynthesizes",nil,{type[self.selectPageEquip],data})
            self.onkeyComposeData = nil
        end
    elseif msgId == msg_pb.MSGID_TREASURE_SYNTHESIS_RESP and reader.returncode == 0 then  
        local gameEffect = GameEffect.createEffect(self,4,48,nil,function()
            self:delayFunc(function ()
                g_award(reader)
                self.nodes.Panel_tre_effect:removeAllChildren()
                self:drawTreasure()
            end)
        end)
        gameEffect:setPosition(cc.p(self.nodes.Panel_tre_effect:getContentSize().width / 2, 0))
        gameEffect:addTo(self.nodes.Panel_tre_effect)
        gameEffect:setAnimation(0,"animation_1",false)
    elseif msgId == msg_pb.MSGID_PLAYER_UPDATE_RESP then
        if GAME_NAME == "xiyou" then
            g_setString(self.Text_coins_num_1,g_player.gold)
        end
    end    
end

function UIEquip:treTouchHandler(sender)
    if sender == self.nodes.Button_add_once then
        local trelist = {}
        for i,v in ipairs(ItemCache.itemInfo) do
            if v.heroid == 0 and g_tab("TAB_Item", v.configid, 'ButtonType') == 6 and #g_tab("TAB_Treasure", v.configid, 'u_Synthesis') > 0 then
                table.insert(trelist, v)
            end
        end
        for i,v in pairs(trelist) do
            table.sort(v, function(a, b)
                local tra = g_tab("TAB_Treasure", a.configid)
                local trb = g_tab("TAB_Treasure", b.configid)
                if tra.Type ~= trb.Type then
                    return tra.Type < trb.Type
                end
                if tra.Grade ~= trb.Grade then
                    return tra.Grade < trb.Grade
                end
                if tra.Star ~= trb.Star then
                    return tra.Star < trb.Star
                end
                if tra.Position ~= trb.Position then
                    return tra.Position < trb.Position
                end
            end)
        end
        --按宝具选择界面排序顺序向下查找，找到第一次类型，品级，星级，部位均相同，且数量>=3的宝具
        --选择宝具洗练次数最小的3个宝具，一键选中
        local sametre = {}
        local trekey = {}
        for i,v in ipairs(trelist) do
            local tra = g_tab("TAB_Treasure", v.configid)
            local key = tra.Type..'_'..tra.Grade..'_'..tra.Star..'_'..tra.Position
            if not table.indexOf(trekey, key) then
                table.insert(trekey, key)
            end
            if not sametre[key] then
                sametre[key] = {}
            end
            table.insert(sametre[key], v)
        end
        self.selectTre = {}
        for i,v in ipairs(trekey) do
            if #sametre[v] >= 3 then
                table.sort(sametre[v], function (a, b)
                    if a.washcount ~= b.washcount then
                        return a.washcount < b.washcount
                    end
                end)
                for j,k in ipairs(sametre[v]) do
                    if #self.selectTre < 3 then
                        table.insert(self.selectTre, k)
                    else
                        break
                    end
                end
                break
            end
        end
        if #self.selectTre >= 3 then
            self:drawTreSelect()
        else
            self.selectTre = {}
            g_showTipsById(2742)
        end

    elseif sender == self.nodes.Button_make_new then
        if #self.selectTre > 0 then
            if #self.selectTre < 3 then
                g_showTipsById(2789)
            else
                local u_Synthesis = g_tab('TAB_Treasure', self.selectTre[1].configid).u_Synthesis
                for i,v in ipairs(u_Synthesis) do
                    if ItemCache.getItemCount(u_Synthesis[i][1]) < u_Synthesis[i][2] then
                        return g_showItemNotEnough(u_Synthesis[i][1])
                    end
                end
                local reader = treasure_pb.MSG_TREASURE_SYNTHESIS_REQ()
                for i,v in ipairs(self.selectTre) do
                    reader.itemid:append(v.id)
                end
                local locknum = 0
                for k,v in pairs(self.chooseTreAttr) do
                    local lock = reader.lock:add()
                    lock.itemid = v.itemid
                    lock.index = v.index
                    locknum = locknum + 1
                end
                if #self.treattr > 0 then
                    local u_RandomGrade = g_tab("TAB_TreasureRule", 1, 'u_RandomGrade')
                    if locknum > 0 then
                        local Grade = g_tab('TAB_Treasure', self.selectTre[1].configid, 'Grade')
                        local cannum = 0
                        for i,v in ipairs(u_RandomGrade) do
                            if v[1] == Grade then
                                cannum = v[2]
                                break
                            end
                        end
                        if locknum ~= cannum then
                            g_openTips(string.format(g_getStrById(2815), cannum))
                        else
                            NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_SYNTHESIS_REQ, reader)
                        end
                    else
                        g_showTipsById(2646)
                    end
                else
                    NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_SYNTHESIS_REQ, reader)
                end
            end
        else
            g_showTipsById(2788)
        end

    elseif sender == self.nodes.Button_tre_list then
        g_openDlgWithName('UITreasureList')
    elseif sender == self.Button_tips_1 then
        g_openDlgWithName("UIRule",nil,{75}) 
    elseif sender == self.Button_tips_2 then
        g_openDlgWithName("UIRule",nil,{77}) 
    else
        g_openDlgWithName('UITreasureMixChoose', nil, {callBack = handler(self, self.drawTreSelect), selectTre = self.selectTre})
    end
end

function UIEquip:drawTreasure()
    self.selectTre = {}
    self:drawTreSelect()
    self.nodes.Image_tre_use_1:hide()
    self.nodes.Image_tre_use_2:hide()
end

function UIEquip:drawTreSelect()
    for i=1,3 do
        local Panel_tre = g_seekWidgetByName(self.Panel_treasure, 'Panel_tre_'..i)
        local Button_add = g_seekWidgetByName(Panel_tre, 'Button_add')
        local Panel_tre_item = g_seekWidgetByName(Panel_tre, 'Panel_tre_item')
        if i <= #self.selectTre then
            Panel_tre_item:show()
            Panel_tre_item:removeAllChildren()
            local item = G_ItemAll:icon({configid = self.selectTre[i].configid})
            item:setPosition(cc.p(0, 0))
            item:setAnchorPoint(cc.p(0, 0))
            Panel_tre_item:addChild(item)
            Button_add:hide()
        else
            Panel_tre_item:hide()
            Button_add:show()
        end
    end
    if #self.selectTre > 0 then
        for i,v in ipairs({self.nodes.Image_tre_use_1, self.nodes.Image_tre_use_2}) do
            local u_Synthesis = g_tab('TAB_Treasure', self.selectTre[1].configid).u_Synthesis
            if i <= #u_Synthesis then
                local Image_item = g_seekWidgetByName(v, 'Image_item_'..i)
                g_createClickIcon(Image_item, u_Synthesis[i][1],self)
                local Text_num = g_seekWidgetByName(v, 'Text_num_'..i)
                Text_num:setString(g_getBigNumString(ItemCache.getItemCount(u_Synthesis[i][1]))..'/'..u_Synthesis[i][2])
                Text_num:setColor(cc.c3b(0,255,5))
                if ItemCache.getItemCount(u_Synthesis[i][1]) < u_Synthesis[i][2] then
                    Text_num:setColor(g_convertColor('#FF221D'))
                end
                v:show()
            else
                v:hide()
            end
        end
        local nextstar
        local baseTre = g_tab('TAB_Treasure', self.selectTre[1].configid)
        for i,v in ipairs(g_tabSrc('TAB_Treasure')) do
            if v.Type == baseTre.Type and v.Star == baseTre.Star + 1 and v.Grade == baseTre.Grade and  v.Position == baseTre.Position then 
                nextstar = v
                self.nextstar = v
                break
            end
        end
        dump(nextstar)
        self.nodes.Panel_after_item:removeAllChildren()
        local item = G_ItemAll:icon({configid = nextstar.id})
        item:setPosition(cc.p(0, 0))
        item:setAnchorPoint(cc.p(0, 0))
        g_showItemTips(self.nodes.Panel_after_item, {configid = nextstar.id})
        self.nodes.Panel_after_item:addChild(item)
        self.nodes.Panel_after_item:show()
    else
        self.nodes.Panel_after_item:hide()
        self.nodes.Image_tre_use_1:hide()
        self.nodes.Image_tre_use_2:hide()
    end
    local treattr = {}
    for i,v in ipairs(self.selectTre) do
        dump(v.prop)
        for j,k in ipairs(v.prop) do
            table.insert(treattr, {itemid = v.id, index = j, atts = k})
        end
    end
    if #treattr == 0 then
        self.nodes.Image_no_data:show()
        self.nodes.ListView_tre_data:hide()
    else
        self.nodes.Image_no_data:hide()
        self.nodes.ListView_tre_data:show()
        self:stopAllActions()
        self.nodes.ListView_tre_data:removeAllChildren()
        g_createListViewItem(self, self.nodes.ListView_tre_data, 2, treattr, self.nodes.Panel_tre_data, handler(self, self.drawAttrItem), #treattr)
    end
    self.treattr = treattr
    self.chooseTreAttr = {}
end

function UIEquip:drawAttrItem(item)
    local Panel_tre_data = item
    local v = item.data
    local Image_attribute = g_seekWidgetByName(Panel_tre_data, 'Image_attribute')
    local Text_data_head = g_seekWidgetByName(Panel_tre_data, 'Text_data_head')
    local Text_random_data = g_seekWidgetByName(Panel_tre_data, 'Text_random_data')
    local CheckBox_sure = g_seekWidgetByName(Panel_tre_data, 'CheckBox_sure', handler(self, self.chooseAttr))
    CheckBox_sure.type = v.atts.id
    CheckBox_sure.itemid = v.itemid
    CheckBox_sure.index = v.index
    local radomAtt = g_tab("TAB_TreasureRandomAtt",v.atts.id)
    local AttType = radomAtt.AttType
    g_loadTextureByCode(Image_attribute,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",AttType,"Icon")..".png",self)
    Text_data_head:setString(g_tab("TAB_Attribute",AttType,"s_Describe"))
 --     "atts" = {
 --     "id"        = 206
 --     "value"     = 360
 --     "washcount" = 0
 -- }
 -- "index"  = 2
 -- "itemid" = 4295017385
    if not radomAtt or next(radomAtt) == 0 then
        return 
    end
    local att = g_tab("TAB_Attribute",radomAtt.AttType)

    -- local value = radomAtt.
    local value = (v.atts.value - radomAtt.AttMin)/(radomAtt.AttMax - radomAtt.AttMin)*10000
    if value <radomAtt.u_AttColor[1] then
        -- Text_basic_name:setColor(g_convertColor("#1a62d8"))
        Text_random_data:setColor(g_convertColor("#1a62d8"))
    elseif value >=radomAtt.u_AttColor[1] and value <= radomAtt.u_AttColor[2] then
        -- Text_basic_name:setColor(g_convertColor("#BE69FF"))
        Text_random_data:setColor(g_convertColor("#BE69FF"))
    elseif value > radomAtt.u_AttColor[2] then
        -- Text_basic_name:setColor(g_convertColor("#F69D1E"))
        Text_random_data:setColor(g_convertColor("#F69D1E"))
    end

    if g_tab("TAB_Attribute",AttType,"Percent") == 2 then
        Text_random_data:setString((v.atts.value/100).."%")
    else
        Text_random_data:setString(v.atts.value)
    end
end

function UIEquip:updateSelectState()
    for i,v in ipairs(self.nodes.ListView_tre_data.cells) do
        local box = g_seekWidgetByName(v, 'CheckBox_sure')
        if self.chooseTreAttr[box.type] and self.chooseTreAttr[box.type].itemid == box.itemid and self.chooseTreAttr[box.type].index == box.index  then
            box:setSelected(true)
        else
            box:setSelected(false)
        end
    end
    dump(self.chooseTreAttr)
end

function UIEquip:chooseAttr(sender)
    local attrnum = 0
    for k,v in pairs(self.chooseTreAttr) do
        attrnum = attrnum + 1
    end
    local treRule = g_tab('TAB_TreasureRule', 1, 'u_RandomGrade')
    local maxnum = 0
    for i,v in ipairs(treRule) do
        if v[1] == self.nextstar.Grade then
            maxnum = v[2]
        end
    end
    if not self.chooseTreAttr[sender.type] then
         if attrnum < maxnum then
            self.chooseTreAttr[sender.type] = {itemid = sender.itemid, index = sender.index}
        else
            g_openTips(string.format(g_getStrById(2787), maxnum))
        end
    else
        if self.chooseTreAttr[sender.type].itemid == sender.itemid and self.chooseTreAttr[sender.type].index == sender.index then
            self.chooseTreAttr[sender.type] = nil
        else
            g_showTipsById(2759)
        end
    end
    self:delayFunc(function ()
        self:updateSelectState()
    end)
end

function UIEquip:onkeyCompose()

    local type = {4001,4003,4002,4004}
    local reader = item_pb.MSG_ITEM_AUTO_COMPOSE_PRE_REQ()
    -- dump(type[self.selectPage])
    reader.itemtype = type[self.selectPageEquip]
    NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_AUTO_COMPOSE_PRE_REQ,reader)

   
end

function UIEquip:records()
    g_openDlgWithName("UIEquipRecord")
end
function UIEquip:updateItem(item)
    local _root = item
    local data = item.data
	local allDatas = item.allDatas
	if not _root or not data then
		return
	end
	if not allDatas then
		return
    end
    dump(data.configid)
    local nitem = G_ItemAll:icon({configid = data.configid,netData = data})
    _root.data = data
    -- g_seekWidgetByName(_root,"image_select"):setZOrder(1)
    _root:addChild(nitem)
    nitem:setZOrder(-1)
    UIBase:addTouchEventListenerWithType(_root,handler(self,self.touchItemFunc))
    local Image_confirm = g_seekWidgetByName(item,"Image_confirm"):hide()
    local Image_mask = g_seekWidgetByName(item,"Image_mask"):hide()
    -- if self.selectPageEquip == 1 then
        self:remReddot(item)
        if ItemCache.reddotEquipCompose(1, data.configid,1) then
            self:addReddot(self.__cname, item, -9, -11, ItemCache.reddotEquipCompose, 1, data.configid, nil, 'noinsert')
        end
    -- end
    -- if item.index == #item.allDatas then
    --     self:showReddot()
    -- end
end

function UIEquip:touchItemFunc(sender)
    self.selsctData = sender.data
    if self.selectItem then
        g_seekWidgetByName(self.selectItem,"image_select"):hide()
    end
    g_seekWidgetByName(sender,"image_select"):show()
    self.selectItem = sender
    self:setEquipCompose()
end

function UIEquip:updatePageBtns()
	for i,v in ipairs(self.btns) do
		if i == self.selectPage then
            v:setBright(false)
            if GAME_NAME == "xiyou" then
            else
                g_seekWidgetByName(v,"Text_name"):setColor(cc.c3b(113,49,11 ))
            end
		else
            v:setBright(true)
            if GAME_NAME == "xiyou" then
            else
                g_seekWidgetByName(v,"Text_name"):setColor(cc.c3b(242,226,176 ))
            end
		end
	end
end

function UIEquip:touchEpic(sender)
    if self.selectPageePic then
        self.epicEquips[self.selectPageePic].Image_mask:hide()
        self.epicEquips[self.selectPageePic].Image_confirm:hide()
        self.epicEquips[self.selectPageePic].Button:setEnabled(true)
    end
    self.selectPageePic = sender.index
    sender.Image_mask:show()
    sender.Image_confirm:show()
    -- sender.Button:setEnabled(false)
    self.selsctData = sender.data
    self:setEquipCompose()
end

function UIEquip:drawEpicPanel()
    local data = {}
    local id = 0
    for i,v in ipairs(g_tabSrc("TAB_EquipComp")) do
        if v.Type == 2 then
            local Epicdata = g_tab("TAB_Item",v.id)
            local info = {configid = v.id,quality = Epicdata.Quality,star = Epicdata.Star}
            if ItemCache.getItemCount(v.NeeditemId) >= v.NeedNum and id == 0 then
                id = v.id
            end
            table.insert(data,info)
        end
    end
    local temp = data[3]
    data[3] = data[4]
    data[4] = temp
    self.epicEquips = {}
    local equipDes = {4462,4463,4465,4464}
    for i,v in ipairs(data) do
        local Button = g_seekWidgetByName(self.nodes.Panel_item_epic,"Button_epic_equip_"..i)
        local Text_epic_equip = g_seekWidgetByName(Button,"Text_epic_equip_"..i)
        local Panel_epic = g_seekWidgetByName(self.nodes.Panel_item_epic,"Panel_epic_"..i,handler(self,self.touchEpic))
        local Image_epic = g_seekWidgetByName(self.nodes.Panel_item_epic,"Image_epic_"..i)
        local Item = self.Panel_equip_item:clone()
        local Image_mask = g_seekWidgetByName(Item,"Image_mask"):hide()
        local Image_confirm = g_seekWidgetByName(Item,"Image_confirm"):hide()
        local image_select = g_seekWidgetByName(Item,"image_select"):hide()
        Text_epic_equip:setString(g_getStrById(equipDes[i]))
        if ItemCache.reddotEquipCompose(1, v.configid,2) then
            self:addReddot(self.__cname, Item, -9, -11, ItemCache.reddotEquipCompose, 1, v.configid, nil, 'noinsert')
        end
        local nItem = G_ItemAll:icon({configid = v.configid})
        nItem:setZOrder(-1)
        Item:addChild(nItem)
        Item:setPosition(0,0)
        Item:setAnchorPoint(0,0)
        Panel_epic:addChild(Item)
        Panel_epic.index = i
        Panel_epic.Image_mask     = Image_mask
        Panel_epic.Image_confirm  = Image_confirm
        Panel_epic.Button         = Button
        Panel_epic.configid       = v.configid
        Panel_epic.data           = v
        if v.configid == id then
            self.selectPageePic = i
        end
        table.insert(self.epicEquips,Panel_epic)
    end
    self.selectPageePic = self.selectPageePic or 1
    self:touchEpic(self.epicEquips[self.selectPageePic])
end

function UIEquip:openEpic()
    if self.num == 0 then
        g_showTipsById(812)
        return 
    end
    local reader = item_pb.MSG_ITEM_COMPOSE_EQUIPMENT_REQ()
    reader.configid = self.selsctData.configid
    reader.num = self.num
    printLog(reader)
    NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_COMPOSE_EQUIPMENT_REQ,reader)
end

function UIEquip:changeEquipType(sender)
    if self.isEquip then
	else
		if self.selectPageEquip == sender.index then
			return
		end
    end
    self.isEquip = false
    self.selectPageEquip = sender.index 
    print(self.selectPageEquip)
    self:updateEquipBtns()
    if sender.index == 5 then
        self.nodes.Panel_item_epic:show()
        self.nodes.ListView_equip:hide()
        self.Button_equip_compose:hide()
        self.Button_equip_onebond:hide()
        self:drawEpicPanel()
    else
        self.Button_equip_compose:show()
         self.Button_equip_onebond:show()
        self.nodes.Panel_item_epic:hide()
        self.nodes.ListView_equip:show()
        self:setEquipPanel()
    end
    -- self:setEquipCompose()
    
end
function UIEquip:updateEquipBtns()
	for i,v in ipairs(self.typeBtns) do
		if i == self.selectPageEquip then
            v:setBright(false)
            if GAME_NAME == "xiyou" then
            else
                g_seekWidgetByName(v,"Text_btn"):setColor(cc.c3b(113,49,11 ))
            end
		else
            v:setBright(true)
            if GAME_NAME == "xiyou" then
            else
                g_seekWidgetByName(v,"Text_btn"):setColor(cc.c3b(242,226,176 ))
            end
		end
	end
end

function UIEquip:skillShow()
    -- g_showTipsById(161)
    g_openDlgWithName("UIMyHeroSkill")
end
function UIEquip:openMelting()
    g_openDlgWithName("UIEquipSmelReward")
end
return UIEquip