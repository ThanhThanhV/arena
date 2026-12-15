local UIHeroRaceRankReward = class("UIHeroRaceRankReward",UIBase)

function UIHeroRaceRankReward:onInit()
	self.csbPath = "res/ccs/UIHeroRaceRankReward.csb"
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_35.png",self)
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.Panel_get_item = g_seekWidgetByName(self._root,"Panel_get_item")
	self.Panel_goods = g_seekWidgetByName(self._root,"Panel_goods")
	self.ListView_rank_reward = g_seekWidgetByName(self._root,"ListView_rank_reward")
	self:updateDraw()
	self:drawMyRank()
end

function UIHeroRaceRankReward:updateDraw( ... )
	local data = {}
	self.myReward = {}
	self.myData = {}
	for i,v in ipairs(g_tabSrc("TAB_GroupReward")) do
		if v.Type == 2 then
			table.insert(data,v)
		end
	end

	for i,v in ipairs(data) do
		local item = self.Panel_get_item:clone()
		local Image_rank = g_seekWidgetByName(item,"Image_rank")
		local Text_rank = g_seekWidgetByName(item,"Text_rank")
		local ListView_reward = g_seekWidgetByName(item,"ListView_reward")
		if v.u_Param[1] == v.u_Param[2] then
			Text_rank:setString('')
			Image_rank:loadTexture('number_'..i..'.png', 1)
			Image_rank:show()
		else
			Image_rank:hide()
			Text_rank:setString(v.u_Param[1].."-" ..v.u_Param[2])
		end
		local rewards = g_getRewardByDropId(v.Dropid)
		dump(rewards)
		for k,m in ipairs(rewards) do
			local Panel_goods = self.Panel_goods:clone()
			Panel_goods:addChild(G_ItemAll:icon(m))
			ListView_reward:pushBackCustomItem(Panel_goods)
			g_showItemTips(Panel_goods, m)
		end
			
		if TeamCache.rank >= v.u_Param[1] and TeamCache.rank <= v.u_Param[2] then
			self.myReward = rewards
			self.myData = v
		end 

		self.ListView_rank_reward:pushBackCustomItem(item)
	end
end

function UIHeroRaceRankReward:drawMyRank( ... )
	self.Text_rank_all_my = g_seekWidgetByName(self._root,"Text_rank_all_my")
	self.Image_rank_all_my = g_seekWidgetByName(self._root,"Image_rank_all_my")
	self.ListView_reward_my = g_seekWidgetByName(self._root,"ListView_reward_my")

	if TeamCache.rank == 0 then
		self.Image_rank_all_my:hide()
		self.Text_rank_all_my:setString(g_getStrById(660))
	elseif TeamCache.rank <= 3 then
		self.Text_rank_all_my:setString('')
		self.Image_rank_all_my:loadTexture('number_'..TeamCache.rank..'.png', 1)
		self.Image_rank_all_my:show()
	else
		self.Image_rank_all_my:hide()
		self.Text_rank_all_my:setString(self.myData.u_Param[1].."-" ..self.myData.u_Param[2])
	end
	if g_manager:find("UIHeroRaceMain").state == 2 then
		self.Image_rank_all_my:hide()
		self.Text_rank_all_my:setString(g_getStrById(660))
	else
		for i,v in ipairs(self.myReward) do
			local Panel_goods = self.Panel_goods:clone()
			Panel_goods:addChild(G_ItemAll:icon(v))
			self.ListView_reward_my:pushBackCustomItem(Panel_goods)
			g_showItemTips(Panel_goods, v)
		end
	end
end

return UIHeroRaceRankReward