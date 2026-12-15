local UITipsSelect = class("UITipsSelect",UIBase)

function UITipsSelect:onInit( )
    self.csbPath = "res/ccs/UITipsSelect.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self:addTouchEventListenerWithType(self.nodes.Button_reduce, handler(self, self.touchHandler))
    self:addTouchEventListenerWithType(self.nodes.Button_add, handler(self, self.touchHandler))
    self:addTouchEventListenerWithType(self.nodes.Button_max, handler(self, self.touchHandler))
    self:addTouchEventListenerWithType(self.nodes.Button_Sure, handler(self, self.sure))

    self.data = self._args.data
    dump(self.data)
    self.itemData = g_tab("TAB_Item",self.data.configid)

    self.award = {}

    for i,v in ipairs(self.itemData.u_GiftItem) do
         local Heroid = g_tab("TAB_Item",v[1],"u_ComposeID")[1] 
       if v[3] <= g_player.lv and g_player.lv <= v[4] and (HandbookCache.checkHeroIsHave(Heroid) or not table.indexOf(ActivityCache.gethandbookData(),Heroid)) then
            local d = {}
            d.award = v
            d.index = i
            table.insert(self.award, d)
        end
    end
    self.ListView_goods = g_seekWidgetByName(self._root,"ListView_goods")
    dump(self.award)
    self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
    self.Button_Sure = g_seekWidgetByName(self._root,"Button_Sure",handler(self,self.sure))

    if self.data.count > 1 then
        self.nodes.Panel_one:hide()
        self.nodes.Panel_more:show()
        g_createListViewItem(self,self.nodes.ListView_goods,4,self.award,self.Panel_item,handler(self,self.updateItem),#self.award)
    else
        self.nodes.Panel_one:show()
        self.nodes.Panel_more:hide()
        g_createListViewItem(self,self.nodes.ListView_reward_goods,4,self.award,self.Panel_item,handler(self,self.updateItem),#self.award)
    end
   

    self.usenum = 1
    self.nodes.Text_number:setString(self.usenum)
    self.nodes.TextField_number:setString('')
    self.nodes.TextField_number:addEventListener(function(sender, eventType)
        local event = {}
        if eventType == 0 then
            self.nodes.Text_number:hide()
        elseif eventType == 1 then
            self.nodes.Text_number:show()
            self:checkNum()
        end
    end)
end

function UITipsSelect:checkNum()
    self.num = self.nodes.TextField_number:getString()
    self.nodes.TextField_number:setString("")
    local strlen = string.len(self.num)
    for i=1,strlen do
        local _b = string.byte(self.num, i)
        if _b < 48 or _b > 58 then
            self.usenum = 1
            self.nodes.Text_number:setString(self.usenum)
            return g_showListTips(904) --请输入数字
        end
    end
    if g_isHaveSpecialCharacters(self.num) then
        return 
    end
    if tonumber(self.num) and tonumber(self.num) == 0 then
        self.usenum = 1
        self.nodes.Text_number:setString(self.usenum)
        return g_showTipsById(1100) --购买数量不能为0
    end
    if tonumber(self.num) then
        self.num = tonumber(self.num)
        if self.num > self.data.count then
            self.num = self.data.count
            g_showTipsById(1101)
        end
    else
        self.num = 1  
    end
    self.usenum = self.num
    self.nodes.Text_number:setString(self.usenum)
end

function UITipsSelect:updateItem(item)
    item.index = item.data.index
    local Panel_item_show = g_seekWidgetByName(item, 'Panel_item_show')
    local Text_item_name = g_seekWidgetByName(item, 'Text_item_name')
    local data = item.data.award
    local itemData =  g_tab("TAB_Item",data[1])
    local datas = {}
    datas.configid = data[1]
    datas.count = data[2]
    if itemData.Star ~= 0 then
        datas.star = itemData.Star
    end
    item.data = datas
    local nitem = G_ItemAll:icon({configid = data[1],netData = datas})
    if nitem.hideUse then
        nitem:hideUse()
    end
    Panel_item_show:addChild(nitem)
    Panel_item_show:setTouchEnabled(false)
    Text_item_name:setString(itemData.s_Name)
    g_setLabelScale(Text_item_name)
    Text_item_name:setColor(g_getColor(itemData.Quality))
    -- UIBase:addTouchEventListenerWithType(item,handler(self,self.select))
    item:onTouch(function(event)
        if event.name == "began" then
            if not self.touchTime then
                self.touchTarget = event.target
                self.touchTime = g_now_time()
            end
            AudioUtils.playButtonEffect()
        elseif event.name == "cancelled" then
            self.touchTime = nil
        elseif event.name == "ended" then
            self.touchTime = nil
            if g_manager:find('UISpaceHeroMessage') then
            else
                self:select(event.target)
            end
        end
    end)
end

function UITipsSelect:select(sender)
    g_seekWidgetByName(sender,"Image_selected"):show()
    if self.selectItem then
        g_seekWidgetByName(self.selectItem,"Image_selected"):hide()
        
    end
    if self.selectItem == sender then
        self.selectItem = nil
    else
        self.selectItem = sender
    end
end

function UITipsSelect:sure(  )
    if not self.selectItem then
        g_showListTips(2153)
        return 
    end
    local reader = item_pb.MSG_ITEM_USE_REQ()
    reader.item_id = self.data.data.id
    reader.num = self.usenum
    reader.index = self.selectItem.index
    NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_USE_REQ,reader)
end

function UITipsSelect:update()
    if self.touchTime and g_now_time() - self.touchTime > 1 then
        self.touchTime = nil
        local itemData = g_tab("TAB_Item",self.touchTarget.data.configid)
        if itemData.ItemType == 5001 then
            local heroData = {}
            for i,v in ipairs(g_tabSrc("TAB_StarModel")) do
                if itemData.HeroID == v.HeroId then
                    heroData = v
                    break
                end
            end
            g_openDlgWithName("UIHeroMessage",DlgManager._border,{heroData = heroData}, 999) 
        elseif itemData and itemData.ButtonType == 1 then
            local d = table.clone(itemData)
            d.configid = self.touchTarget.data.configid
            g_openDlgWithName("UITipsEquip",DlgManager._border,d)
        else
             if g_manager:find("UITipsItem") then
                local UITipsItem = g_openDlgWithNameMore("UITipsItem",DlgManager._border,self.touchTarget.data)
                UITipsItem.moreUIType = 5792421
            else
                 if orbmentCache.getOrbData(self.touchTarget.data.configid) then 
                    g_openDlgWithName("UITipsGems", DlgManager._border, {grid = orbmentCache.getOrbData(self.touchTarget.data.configid),pos = "UITipsSelect"})
                 else
                    g_openDlgWithName("UITipsItem",DlgManager._border,self.touchTarget.data)
                 end 
            end
        end
    end
end

function UITipsSelect:touchHandler(sender)
    if sender == self.nodes.Button_reduce then
        if self.usenum > 1 then
            self.usenum = self.usenum - 1
            self.nodes.Text_number:setString(self.usenum)
        end
    elseif sender == self.nodes.Button_add then
        if self.usenum < self.data.data.count then
            self.usenum = self.usenum + 1
            self.nodes.Text_number:setString(self.usenum)
        end
    elseif sender == self.nodes.Button_max then
        self.usenum = self.data.data.count
        self.nodes.Text_number:setString(self.usenum)
    end
end

function UITipsSelect:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_ITEM_USE_RESP then
        if reader.returncode == 0 then
            g_award(reader)
            self:close()
        end
    end

end


return UITipsSelect