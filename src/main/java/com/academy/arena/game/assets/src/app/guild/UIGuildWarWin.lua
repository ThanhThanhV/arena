
local UIGuildWarWin = class('UIGuildWarWin', UIBase)

function UIGuildWarWin:onInit()
	self.csbPath = 'res/ccs/UIGuildWarWin.csb'
	self:createNode()
	self.award = self._args.award

	local effect = GameEffect.createEffect(self,4,7,nil,nil,false)
    effect:setPosition(self.nodes.Panel_win_effect:getContentSize().width/2,self.nodes.Panel_win_effect:getContentSize().height/2)
    effect:setAnimation(0,"animation_2",false)
    effect:addTo(self.nodes.Panel_win_effect)

    self:addTouchEventListenerWithType(self.nodes.Button_sure, handler(self, self.close))
    self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))

    local time = g_tab("TAB_GlobleValue",10001,"Value")
    local delay = cc.DelayTime:create(time)
    local cal = cc.CallFunc:create(function ( ... )
        self:close()
    end)
    self:runAction(cc.Sequence:create(delay,cal))
    self.endtime = time + g_now_time()
    AudioUtils.playEffect('win')

    self:drawReward()
end

function UIGuildWarWin:updateItem(item)
    local Text_name = g_seekWidgetByName(item,"Text_name")
    local Panel_item = g_seekWidgetByName(item,"Panel_item")
    local nitem = G_ItemAll:icon({configid = item.data.configid,netData = {count = item.data.count},nogetway = true})
    g_showItemTips(item,{configid = item.data.configid,netData = {count = item.data.count},nogetway = true})
    Text_name:setString(g_tab("TAB_Item",item.data.configid,"s_Name"))
    Panel_item:addChild(nitem)
end

function UIGuildWarWin:drawReward()
    local rewardData = self.award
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

function UIGuildWarWin:update()
    local leveTime = math.floor(self.endtime - g_now_time())
    if leveTime <= 0 then
        leveTime = 1
    end
    self.nodes.Text_close_time:setString(string.format(g_getStrById(178),leveTime))
end

return UIGuildWarWin