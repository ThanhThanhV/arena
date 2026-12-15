local UIActivityFundReward = class("UIActivityFundReward",UIBase)

function UIActivityFundReward:onInit()
	self.csbPath = "ccs/UIActivityFundReward.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

	self.rechargeData = self._args.rechargeData
	self.listdatas = self._args.listdatas
	self.goFunc = self._args.goFunc
	self.award = self._args.award

	self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
	self.ListView_1 = g_seekWidgetByName(self._root,"ListView_1")
	self.ListView_2 = g_seekWidgetByName(self._root,"ListView_2")
	self.Button_back = g_seekWidgetByName(self._root,"Button_back",handler(self,self.closeUI))
	self.Button_Sure = g_seekWidgetByName(self._root,"Button_Sure",handler(self,self.goToRe))
	self.Panel_effect = g_seekWidgetByName(self._root,"Panel_effect")

    local effect = GameEffect.createEffect(self,4,6, nil, nil, false, false)
    effect:setPosition(cc.p(self.Panel_effect:getContentSize().width / 2,self.Panel_effect:getContentSize().height / 2))
    effect:setAnimation(0,"animation_1",false)
    effect:addTo(self.Panel_effect)

	AudioUtils.playEffect("ui_getgoodsmall")


	local margin = self.ListView_1:getItemsMargin()
	local allMargin = (#self.award - 1)*margin
	local boder = (self.ListView_1:getContentSize().width - allMargin - self.Panel_item:getContentSize().width*#self.award)/2
	local layout = nil

	for i,v in ipairs(self.award) do
		if not layout then
			layout = ccui.Layout:create()
			layout:setContentSize(self.ListView_1:getContentSize().width,self.Panel_item:getContentSize().height)
			self.ListView_1:addChild(layout)
		end
		local Panel_item = self.Panel_item:clone()
		local nitem = G_ItemAll:icon({configid = v.configid,netData = {count = v.count}})
		g_showItemTips(Panel_item, {configid = v.configid, netData = {count = v.count}})
		Panel_item:addChild(nitem)

		local x = (i-1)*(self.Panel_item:getContentSize().width + margin ) + boder
		Panel_item:setPosition(cc.p(x,0))
		layout:addChild(Panel_item)

		-- self.ListView_1:pushBackCustomItem(Panel_item)
	end

	local reward = {}
	for i,v in ipairs(self.listdatas) do
		if v.progress >= v.condition[1] then
			for k,m in ipairs(v.cost) do
				table.insert(reward,m)
			end
		end
	end
	reward = self:mergeData(reward)


	local margin = self.ListView_2:getItemsMargin()
	local allMargin = (#reward - 1)*margin
	local boder = (self.ListView_2:getContentSize().width - allMargin - self.Panel_item:getContentSize().width*#reward)/2
	local layout = nil

	for i,v in ipairs(reward) do
		if not layout then
			layout = ccui.Layout:create()
			layout:setContentSize(self.ListView_2:getContentSize().width,self.Panel_item:getContentSize().height)
			self.ListView_2:addChild(layout)
		end
		local Panel_item = self.Panel_item:clone()
		local nitem = G_ItemAll:icon({configid = v.configid,netData = {count = v.count}})
		g_showItemTips(Panel_item, {configid = v.configid, netData = {count = v.count}})
		Panel_item:addChild(nitem)
		-- self.ListView_2:pushBackCustomItem(Panel_item)

		local x = (i-1)*(self.Panel_item:getContentSize().width + margin ) + boder
		Panel_item:setPosition(cc.p(x,0))
		layout:addChild(Panel_item)
	end

end

function UIActivityFundReward:closeUI( ... )
	self:close()
	if g_manager:find("UIWeakGuide") then
		g_checkWeakGuideOver(true)
	end
end

function UIActivityFundReward:haveData(datas,configid)
	for i,v in ipairs(datas) do
		if v.configid == configid then
			return v
		end
	end
end

function UIActivityFundReward:mergeData(reward)
	local temp = {}
	for i,v in ipairs(reward) do
		local data = {
			configid = v.configid,
			count = v.count
		}
		table.insert(temp,data)
	end
	local tdatas = {}
	for i,v in ipairs(temp) do
		local hData = self:haveData(tdatas,v.configid)
		if  hData then
			hData.count = hData.count + v.count
		else
			table.insert(tdatas,v)
		end
	end
	return tdatas
end


function UIActivityFundReward:goToRe( ... )
	self.goFunc()
	self:close()
end

return UIActivityFundReward