local UIAdventureTrialEnd = class('UIAdventureTrialEnd', UIBase)

function UIAdventureTrialEnd:onInit()
	self.csbPath = 'res/ccs/UIAdventureTrialEnd.csb'
	self:createNode()
	
	self.notes = self._args.notes
	self.award = self._args.award
	self.ctype, self.curchapterid, self.maxchapterid, self.over = AdventureCache.getCurchapterData()

    local time = g_tab("TAB_GlobleValue",10001,"Value")
    local delay = cc.DelayTime:create(time)
    local cal = cc.CallFunc:create(function ( ... )
        self:closeui()
    end)
    self:runAction(cc.Sequence:create(delay,cal))

    local effect = GameEffect.createEffect(self,4,59,nil,nil,false)
    effect:setPosition(self.nodes.Panel_win_effect:getContentSize().width/2,self.nodes.Panel_win_effect:getContentSize().height/2)
    effect:setAnimation(0,"animation_1",false)
    effect:addTo(self.nodes.Panel_win_effect)

	self.endtime = time + socket.gettime()
	self:drawUI()
    AudioUtils.playEffect('win')
end

function UIAdventureTrialEnd:drawUI()
	g_seekWidgetByName(self._root, 'Text_des')
	self.Text_fight_fun = g_seekWidgetByName(self._root, 'Text_fight_fun')
	self.Button_data = g_seekWidgetByName(self._root, 'Button_data', handler(self, self.showFightData))
	g_seekWidgetByName(self._root, 'Text_data')
	self.Panel_goods = g_seekWidgetByName(self._root, 'Panel_goods')
	self.Button_sure = g_seekWidgetByName(self._root, 'Button_sure', handler(self, self.closeui))
	g_seekWidgetByName(self._root, 'Text_sure')
	self.Button_back = g_seekWidgetByName(self._root, 'Button_back', handler(self, self.closeui))
	g_seekWidgetByName(self._root, 'Text_back')
	self.ListView_reward = g_seekWidgetByName(self._root, 'ListView_reward')
	self.Text_close_time = g_seekWidgetByName(self._root, 'Text_close_time')
	self.Panel_touch = g_seekWidgetByName(self._root, 'Panel_touch', handler(self, self.closeui))

	self.Text_fight_fun:setString(string.format(g_getStrById(179), g_getStrById(647)))
	self:drawReward()
	
end

function UIAdventureTrialEnd:drawReward()
	local rewardData = self.award
    local layout = nil
    local num = 5
    local boder = 0 
    
    local rewardDataNum = #rewardData
    local needCenter = false
    if rewardDataNum < num then
        needCenter = true
    end
    local margin = self.ListView_reward:getItemsMargin()
    local allMargin = (rewardDataNum - 1)*margin
    boder = (self.ListView_reward:getContentSize().width - allMargin - self.Panel_goods:getContentSize().width*rewardDataNum)/2
    
        
    if needCenter then
        for i,v in ipairs(rewardData) do
            local cell = self.Panel_goods:clone()
            local itemData = {}
            itemData.count = v.count
            local Text_name = g_seekWidgetByName(cell,"Text_name"):setString(g_tab("TAB_Item",v.configid,"s_Name"))
            local Panel_item = g_seekWidgetByName(cell,"Panel_item")
            local nitem = G_ItemAll:icon({configid = v.configid,netData = itemData})
            local Panel_root = g_seekWidgetByName(nitem,"Panel_root")
            if not layout then
                layout = ccui.Layout:create()
                layout:setContentSize(self.ListView_reward:getContentSize().width,self.Panel_goods:getContentSize().height)
                self.ListView_reward:addChild(layout)
            end
            Panel_item:addChild(nitem)
            local x = (i-1)*(Panel_root:getContentSize().width + margin +20) + boder
            cell:setPosition(cc.p(x,0))
            layout:addChild(cell)
        end 
    else
        g_createListViewItemWidth(self, self.ListView_reward, 1, self.award, self.Panel_goods, handler(self, self.drawItem), #self.award, nil, nil, nil, nil)
    end
end

function UIAdventureTrialEnd:drawItem(item)
	local Item = G_ItemAll:icon({configid = item.data.configid, netData = data})
	local Panel_item = g_seekWidgetByName(item, 'Panel_item')
	Panel_item:addChild(Item)
	local Text_name = g_seekWidgetByName(item, 'Text_name')
	Text_name:setString(g_tab('TAB_Item', item.data.configid, 's_Name'))
end

function UIAdventureTrialEnd:showFightData()
    g_openDlgWithName("UIFightData",nil,{
	    notes = self.notes,
		leftName = g_player.name,
		rightName = LocalData.getEndlessLevelData(self.ctype, self.curchapterid).s_Name
	})
end

function UIAdventureTrialEnd:closeui()
	self:close()
	g_openDlgWithName('UIAdventureTrial', DlgManager._ui)
end

function UIAdventureTrialEnd:update()
    local leveTime = math.floor(self.endtime - socket.gettime())
    if leveTime <= 0 then
        leveTime = 1
    end
    local str = string.format(g_getStrById(178),leveTime)
    self.Text_close_time:setString(str)
end

return UIAdventureTrialEnd