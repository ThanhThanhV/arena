--规则奖励展示
local UIActivityTip = class('UIActivityTip', UIBase)

function UIActivityTip:onInit()
	self.csbPath = 'res/ccs/UIActivityTip.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_51.png",self)
	local datas = self:formatRule(self._args.rules)
	g_createListViewItem(self, self.nodes.ListView_can_select, 1, datas, self.nodes.Panel_hero_help, handler(self, self.drawItem), #datas)
end

function UIActivityTip:formatRule(rules)
	local datas = {}
	for i,v in ipairs(rules) do
		local rule = {}
		rule.rewardstatus = v.rewardstatus
		rule.ruletype = v.ruletype
		rule.progress = v.progress
		rule.subid = v.subid
		rule.index = v.index
		rule.describe = v.describe
		rule.award = v.award
		rule.cost = v.cost
		rule.condition = {}
		for j,k in ipairs(v.condition) do
			table.insert(rule.condition, k)
		end
		table.insert(datas, rule)
	end
	table.sort(datas, function(a, b)
		local cA = a.rewardstatus == 0 and a.progress >= a.condition[1]	
		if cA then
			cA = 1
		else
			cA = 0
		end
		local cB = b.rewardstatus == 0 and b.progress >= b.condition[1]
		if cB then
			cB = 1
		else
			cB = 0
		end	
		if cA ~= cB then
			return cA > cB
		end
		local fA = a.progress < a.condition[1]
		if fA then
			fA = 1
		else
			fA = 0
		end
		local fB = b.progress < b.condition[1]
		if fB then
			fB = 1
		else
			fB = 0
		end
		if fA ~= fB then
			return fA > fB
		end
		if a.index ~= b.index then
			return a.index < b.index
		end
		if a.rewardstatus ~= b.rewardstatus then
			return a.rewardstatus < b.rewardstatus
		end
	end)
	return datas
end

--领奖刷新
function UIActivityTip:updateRule(rules)
	self:stopAllActions()
	self.nodes.ListView_can_select:removeAllChildren()
	local datas = self:formatRule(rules)
	g_createListViewItem(self, self.nodes.ListView_can_select, 1, datas, self.nodes.Panel_hero_help, handler(self, self.drawItem), #datas)
end

function UIActivityTip:drawItem(item)
	local Text_name = g_seekWidgetByName(item, 'Text_name')
	Text_name:setString(item.data.describe)
	local ListView_3 = g_seekWidgetByName(item, 'ListView_3')
	local Image_received = g_seekWidgetByName(item, 'Image_received')
	local Button_cancels = g_seekWidgetByName(item, 'Button_cancels')
	local Text_cancels = g_seekWidgetByName(item, 'Text_cancels')
	--print(item.data)
	if item.data.rewardstatus > 0 then
		Image_received:show()
		Button_cancels:hide()
	else
		Image_received:hide()
		Button_cancels:show()
		Button_cancels:setTouchEnabled(true)
		self:addTouchEventListenerWithType(Button_cancels, handler(self, self.goTo))
		if item.data.progress >= item.data.condition[1] then
			Text_cancels:setString(g_getStrById(126))
			Button_cancels:setBright(true)
		else
			Text_cancels:setString(g_getStrById(126))
			Button_cancels:setBright(false)
		end
		Button_cancels.data = item.data
	end
	for i,award in ipairs(item.data.award) do
		local Panel_itme = self.nodes.Panel_itme:clone()
		local Item = G_ItemAll:icon({configid = award.configid, netData = {count = award.count}})
		Panel_itme:addChild(Item)
		g_showItemTips(Panel_itme, {configid = award.configid, netData = {count = award.count}})
		ListView_3:addChild(Panel_itme)
	end
end

function UIActivityTip:goTo(sender)
	if not sender:isBright() then
		g_showTipsById(1406)
	else
		if sender.data.progress >= sender.data.condition[1] then
			local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
			reader.gmid = self._args.gmid
			reader.index = sender.data.index
			reader.count = 1
			NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
		else
			-- local Jumpid = g_tab('TAB_ActivityJump', sender.data.ruletype, 'Jumpid')
			-- if g_checkCanJump(Jumpid) then
			-- 	self:close()
			-- 	g_openUIBySouceType(Jumpid)
			-- end
			g_checkActivityOpenJump(sender.data.ruletype)
		end
	end
end

return UIActivityTip