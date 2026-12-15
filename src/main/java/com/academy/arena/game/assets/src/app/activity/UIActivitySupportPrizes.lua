local UIActivitySupportPrizes = class('UIActivitySupportPrizes', UIBase)

function UIActivitySupportPrizes:onInit()
	self.csbPath = "res/ccs/UIActivitySupportPrizes.csb"
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self.gmdata = self._args.gmdata
	self.rewards = self._args.rewards
	self.cards = self._args.cards
	-- 奖励状态
	table.sort( self.cards, function(a, b) 
		if a.condition[2] ~= b.condition[2] then
			return a.condition[2] < b.condition[2]
		end
	end)
	self.tempid = self._args.tempid[1].progress
	self.groups = {
		{1,2,3},
		{4,5,6},
		{7,8,9},
		{1,4,7},
		{2,5,8},
		{3,6,9},
		{1,5,9},
		{3,5,7}
	}
	self.status = {}
	self.u_Mould = g_tab('TAB_ActivityHeartenCard', self.tempid, 'u_Mould')
	for i,group in ipairs(self.groups) do
		local u_mod_nums = {}
		local allOpen = true
		for j,g in ipairs(group) do
			if self.cards[g].progress == 0 then
				allOpen = false
			end
			u_mod_nums[self.u_Mould[g]] = u_mod_nums[self.u_Mould[g]] or 0
			u_mod_nums[self.u_Mould[g]] = u_mod_nums[self.u_Mould[g]] + 1
		end
		if allOpen then
			for j,p in ipairs(g_tabSrc('TAB_ActivityHeartenPrice')) do
				if p.PriceType > 0 then
					local u_Team_num = {}
					for k,u in ipairs(p.u_Team) do
						u_Team_num[u] = u_Team_num[u] or 0
						u_Team_num[u] = u_Team_num[u] + 1
					end
					local mathch = true
					for k,u in pairs(u_Team_num) do
						if u_mod_nums[k] ~= u then
							mathch = false
							break
						end
					end
					if mathch then
						self.status[p.id] = true
					end
				end
			end
		end
	end
	-- icon组合
	self.prePrice = {}
	for i,v in ipairs(g_tabSrc("TAB_ActivityHeartenPrice")) do
		if v.PriceType > 0 then
			table.insert(self.prePrice, v)
		end
	end
	table.sort(self.prePrice, function(a, b)
		if a.PriceType ~= b.PriceType then
			return a.PriceType < b.PriceType
		end
		if a.id ~= b.id then
			return a.id < b.id
		end
	end)
	-- 应援icon
	self.prices = self._args.prices
	table.sort(self.prices, function(a, b)
		if a.condition[2] ~= b.condition[2] then
			return a.condition[2] < b.condition[2]
		end
	end)
	for i,v in ipairs(self.prePrice) do
		-- 特等奖
		if v.PriceType == 1 then
			local Image_get = g_seekWidgetByName(self.nodes.Panel_special_award, 'Image_get')
			if self.status[v.id] then
				Image_get:show()
			else
				Image_get:hide()
			end
			for j,k in ipairs(v.u_Team) do
				local Image_specialcard = g_seekWidgetByName(self.nodes.Panel_special_award, 'Image_specialcard_'..j)
				g_loadTextureByCode(Image_specialcard, 'res/icon/Support/support_activity_'..g_tab('TAB_Hearten', self.prices[k].condition[1], 'Icon')..'.png',self) 
			end
			local ListView_reward = g_seekWidgetByName(self.nodes.Panel_special_award, 'ListView_reward')
			for j,l in ipairs(self.rewards[v.id].award) do
				local Panel_goods = self.nodes.Panel_goods:clone()
			 	g_showItemTips(Panel_goods, {configid = l.configid, netData = l})
		        local nitem = G_ItemAll:icon({configid = l.configid, netData = l})
		        Panel_goods:addChild(nitem)
				ListView_reward:pushBackCustomItem(Panel_goods)
			end
		-- 一等奖
		elseif v.PriceType == 2 then
			if not self.conts then
				self.conts = {}
			end
			table.insert(self.conts, v)
			if #self.conts == 1 then
				self:createSinglePanel(self.conts, 1)
				self.conts = nil
			end
		-- 二等奖
		elseif v.PriceType == 3 then
			if not self.conts then
				self.conts = {}
			end
			table.insert(self.conts, v)
			if #self.conts == 2 then
				self:createSinglePanel(self.conts, 2)
				self.conts = nil
			end
		-- 三等奖
		elseif v.PriceType == 4 then
			if not self.conts then
				self.conts = {}
			end
			table.insert(self.conts, v)
			if #self.conts == 3 then
				self:createSinglePanel(self.conts, 3)
				self.conts = nil
			end
		end
	end 
end

function UIActivitySupportPrizes:createSinglePanel(rules, index)
	local Panel_award = self.nodes.Panel_award:clone()
	local Text_award = g_seekWidgetByName(Panel_award, 'Text_award')
	Text_award:setString(g_getStrById(2228 + index))
	local ListView_award = g_seekWidgetByName(Panel_award, 'ListView_award')
	local contHeight = ListView_award:getContentSize().height
	for i,v in ipairs(rules) do
		local Panel_award_have = self.nodes.Panel_award_have:clone()
		local Image_get = g_seekWidgetByName(Panel_award_have, 'Image_get')
		if self.status[v.id] then
			Image_get:show()
		else
			Image_get:hide()
		end
		for j,k in ipairs(v.u_Team) do
			local Image_specialcard = g_seekWidgetByName(Panel_award_have, 'Image_specialcard_'..j)
			g_loadTextureByCode(Image_specialcard, 'res/icon/Support/support_activity_'..g_tab('TAB_Hearten', self.prices[k].condition[1], 'Icon')..'.png',self) 
		end
		local ListView_award_item = g_seekWidgetByName(Panel_award_have, 'ListView_award_item')
		for j,l in ipairs(self.rewards[v.id].award) do
			local Panel_goods = self.nodes.Panel_goods:clone()
		 	g_showItemTips(Panel_goods, {configid = l.configid, netData = l})
	        local nitem = G_ItemAll:icon({configid = l.configid, netData = l})
	        Panel_goods:addChild(nitem)
			ListView_award_item:pushBackCustomItem(Panel_goods)
		end
		ListView_award:pushBackCustomItem(Panel_award_have)
	end
	local Image_award_bg = g_seekWidgetByName(Panel_award, 'Image_award_bg')
	local addHeight = (contHeight + ListView_award:getItemsMargin())* (#rules - 1)
	Panel_award:setContentSize(Panel_award:getContentSize().width, addHeight + Panel_award:getContentSize().height)
	Image_award_bg:setContentSize(Image_award_bg:getContentSize().width, addHeight + Image_award_bg:getContentSize().height)
	ListView_award:setContentSize(ListView_award:getContentSize().width, addHeight + ListView_award:getContentSize().height)
	for i,v in ipairs(Panel_award:getChildren()) do
		v:setPositionY(v:getPositionY() + addHeight)
	end
	self.nodes.ListView_chapter_reward:pushBackCustomItem(Panel_award)
end
   
return UIActivitySupportPrizes