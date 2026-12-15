local UIReverseEnd = class('UIReverseEnd', UIBase)

function UIReverseEnd:onInit()
	self.csbPath = 'res/ccs/UIReverseEnd.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_sure, handler(self, self.backSystem))
	self:addTouchEventListenerWithType(self.nodes.Button_back, handler(self, self.backSystem))
	self:addTouchEventListenerWithType(self.nodes.Button_data, handler(self, self.battleData))

    if self._args.sweepHurt then
        self.nodes.Button_data:hide()
    end

    local effect = GameEffect.createEffect(self,4,59,nil,nil,false)
    effect:setPosition(self.nodes.Panel_win_effect:getContentSize().width/2,self.nodes.Panel_win_effect:getContentSize().height/2)
    effect:setAnimation(0,"animation_1",false)
    effect:addTo(self.nodes.Panel_win_effect)

    self.nodes.Text_hurt_num:setString(self._args.rank)
    self.nodes.Text_now_hurt:setString(string.format(g_getStrById(1283), self._args.curhurt))
    self.nodes.Text_totalhurt:setString(string.format(g_getStrById(1284), self._args.sumhurt))
    self:drawReward()
end

function UIReverseEnd:backSystem()
	g_openDlgWithName('UIReverse', DlgManager._ui)
    self:close()
end

function UIReverseEnd:battleData()
    print(self._args.battledata)
    g_openDlgWithName("UIFightData",nil,{battledata = self._args.battledata, notes = self._args.notes,leftName = self._args.leftName,rightName = self._args.rightName})
    -- self:close()
end

function UIReverseEnd:updateItem(item)
    local Text_name = g_seekWidgetByName(item,"Text_name")
    local Panel_item = g_seekWidgetByName(item,"Panel_item")
    local nitem = G_ItemAll:icon({configid = item.data.configid,netData = {count = item.data.count},nogetway = true})
    g_showItemTips(item,{configid = item.data.configid,netData = {count = item.data.count},nogetway = true})
    Text_name:setString(g_tab("TAB_Item",item.data.configid,"s_Name"))
    Panel_item:addChild(nitem)
end

function UIReverseEnd:drawReward()
    local rewardData = self._args.award
    local layout = nil
    local num = 5
    local boder = 0 
    
    local rewardDataNum = #rewardData
    local needCenter = false
    if rewardDataNum < num then
        needCenter = true
    end
    local margin = self.nodes.ListView_reward:getItemsMargin()
    local allMargin = (rewardDataNum - 1)*margin
    boder = (self.nodes.ListView_reward:getContentSize().width - allMargin - self.nodes.Panel_goods:getContentSize().width*rewardDataNum)/2
    
        
    if needCenter then
        for i,v in ipairs(rewardData) do
            local cell = self.nodes.Panel_goods:clone()
            local itemData = {}
            itemData.count = v.count
            local Text_name = g_seekWidgetByName(cell,"Text_name"):setString(g_tab("TAB_Item",v.configid,"s_Name"))
            local Panel_item = g_seekWidgetByName(cell,"Panel_item")
            local nitem = G_ItemAll:icon({configid = v.configid,netData = itemData,nogetway = true})
            g_showItemTips(cell,{configid = v.configid,nogetway = true})
            local Panel_root = g_seekWidgetByName(nitem,"Panel_root")
            if not layout then
                layout = ccui.Layout:create()
                layout:setContentSize(self.nodes.ListView_reward:getContentSize().width,self.nodes.Panel_goods:getContentSize().height)
                self.nodes.ListView_reward:addChild(layout)
            end
            Panel_item:addChild(nitem)
            local x = (i-1)*(Panel_root:getContentSize().width + margin +20) + boder
            cell:setPosition(cc.p(x,0))
            layout:addChild(cell)
        end 
    else
        g_createListViewItem(self,self.nodes.ListView_reward,5,self.award,self.nodes.Panel_goods,handler(self,self.updateItem),#self.award)
    end
end

return UIReverseEnd