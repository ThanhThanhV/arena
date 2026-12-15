local UIRewardBox = class("UIRewardBox",UIBase)

function UIRewardBox:onInit()
	self.csbPath = "res/ccs/UIRewardBox.csb"
	self:createNode()

	self.reward = self._args[1]
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_51.png",self)
	-- print('self.reward = self._args[1]', #self.reward)
	-- for i,v in ipairs(self.reward) do
	-- 	print(i,v)
	-- end
	--printLog(self.reward[1])
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_seekWidgetByName(self._root,"Text_sure")

	self.Button_Sure = g_seekWidgetByName(self._root,"Button_Sure",handler(self,self.closeUI))
	self.Text_7 = g_seekWidgetByName(self._root,"Text_7")
    if self._args[2] and type(self._args[2]) ~= "table" then
        self.Text_7:setString(self._args[2])
    end
    if self._args[3] then
        self.Text_7:hide()
    else
        self.Text_7:show()
    end
	self.ListView_reward = g_seekWidgetByName(self._root,"ListView_reward")
	self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")

	self.ListView_reward:removeAllItems()

	local rewardData = self._reader
	local layout = nil
	local num = 3
	local boder = 0 
	local margin = self.ListView_reward:getItemsMargin()
	local allMargin = (#self.reward - 1)*margin
	boder = (self.ListView_reward:getContentSize().width - allMargin - self.Panel_item:getContentSize().width*#self.reward)/2
	
	if #self.reward  <=3 then
		for i,v in ipairs(self.reward) do
			-- print(i,v, v.configid)
			-- print('---')
			-- printLog(v)
			local goodsInfo = g_tab("TAB_Item", v.configid)
			local item = self.Panel_item:clone()

			-- g_creatItem(nil, item, v.configid)
            dump(v)
            local nitem = G_ItemAll:icon({ configid = v.configid, netData = v })
			item:addChild(nitem)
			g_showItemTips(item,{configid = v.configid})
			if not layout then
				layout = ccui.Layout:create()
				layout:setContentSize(self.ListView_reward:getContentSize().width,self.Panel_item:getContentSize().height)
				self.ListView_reward:addChild(layout)
			end
			layout:addChild(item)
			local x = (i-1)*(item:getContentSize().width + margin +20) + boder
			item:setPosition(cc.p(x,0))
		end	
	else
		g_createListViewItemWidth(self,self.ListView_reward,1,self.reward,self.Panel_item,handler(self,self.updateItem),#self.reward)
	end
end

function UIRewardBox:closeUI()
	if self._args[4] == 'UIActivityParty' or self._args[4] == 'UIActivityCaden' then
		self._args[3](self._args[2])
	end
	self:close()
end

function UIRewardBox:updateItem(item)
	-- dump(item.data)
	local nitem = G_ItemAll:icon({configid = item.data.configid,netData = {count = item.data.count}})
	g_showItemTips(item,{configid = item.data.configid})
	item:addChild(nitem)
end

return UIRewardBox