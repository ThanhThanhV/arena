local UIActivitySupportReward = class('UIActivitySupportReward', UIBase)

function UIActivitySupportReward:onInit()
	self.csbPath = "res/ccs/UIActivitySupportReward.csb"
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self.effect = GameEffect.createEffect(self,4,149,nil,function(event)
		if event.animation == 'animation' then
			self.effect:setAnimation(0,"animation2",true)
		end
	end,false)
	self.effect:setPosition(self.nodes.Panel_title_effect:getContentSize().width/2,self.nodes.Panel_title_effect:getContentSize().height/2)
	self.effect:setAnimation(0,"animation",false)
	self.effect:addTo(self.nodes.Panel_title_effect )
	local ListView_reward_ = g_seekWidgetByName(self.nodes.Panel_action, 'ListView_reward')
	table.sort(self._args.rewardlist, function(a, b)
		if a.rewardtype ~= b.rewardtype then
			return a.rewardtype < b.rewardtype
		end
	end)
	for i,v in ipairs(self._args.rewardlist) do
		dump(v.rewardtype)
		local PriceType = 0
		local u_Team = {}
		local u_mod_nums = {}
		for m,n in ipairs(v.cards) do
			u_mod_nums[n] = u_mod_nums[n] or 0
			u_mod_nums[n] = u_mod_nums[n] + 1
		end
		for m,n in ipairs(g_tabSrc('TAB_ActivityHeartenPrice')) do
			if n.PriceType > 0 then
				local u_Team_num = {}
				for k,u in ipairs(n.u_Team) do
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
					u_Team = n.u_Team
					PriceType = n.PriceType
					break
				end
			end
		end
		local Panel_special_award = self.nodes.Panel_special_award:clone()
		local Text_special_award = g_seekWidgetByName(Panel_special_award, 'Text_special_award')
		dump(PriceType)
		Text_special_award:setString(g_getStrById(2227 + PriceType))
		for j,k in ipairs(u_Team) do
			local Image_specialcard = g_seekWidgetByName(Panel_special_award, 'Image_specialcard_'..j)
			g_loadTextureByCode(Image_specialcard, 'res/icon/Support/support_activity_'..g_tab('TAB_Hearten', self._args.icons[k].condition[1], 'Icon')..'.png',self) 
		end
		local ListView_reward = g_seekWidgetByName(Panel_special_award, 'ListView_reward')
		for j,l in ipairs(v.award) do
			local Panel_goods = self.nodes.Panel_goods:clone()
		 	g_showItemTips(Panel_goods, {configid = l.configid, netData = l})
	        local nitem = G_ItemAll:icon({configid = l.configid, netData = l})
	        Panel_goods:addChild(nitem)
			ListView_reward:pushBackCustomItem(Panel_goods)
		end
		ListView_reward_:pushBackCustomItem(Panel_special_award)
	end
	if #self._args.rewardlist > 3 then
		self:delayFunc(function (  )
			ListView_reward_:scrollToBottom(0.3,false)
		end,1)
	elseif #self._args.rewardlist < 3 then
		if #self._args.rewardlist == 1 then
			ListView_reward_:setPositionY(ListView_reward_:getPositionY() - #self._args.rewardlist * self.nodes.Panel_special_award:getContentSize().height)
		else
			ListView_reward_:setPositionY(ListView_reward_:getPositionY() - #self._args.rewardlist * self.nodes.Panel_special_award:getContentSize().height * 0.2)
		end
	end
end

return UIActivitySupportReward