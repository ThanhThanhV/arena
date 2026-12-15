--
-- Author: lxx
-- Date: 2019-02-15 14:22:36
-- 联盟战斗奖励
local UIGuildReward = class("UIGuildReward", UIBase)

function UIGuildReward:onInit()
	self.csbPath = "res/ccs/UIGuildReward.csb"
	self:createNode()
	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch", handler(self,self.close))

	self.ListView_hero = g_seekWidgetByName(self._root, "ListView_hero")
	self.ListView_goods = g_seekWidgetByName(self._root, "ListView_goods")

	self.Panel_hero_item = g_seekWidgetByName(self._root, "Panel_hero_item")
	self.Panel_goods_item = g_seekWidgetByName(self._root, "Panel_goods_item")
	g_seekWidgetByName(self._root,"Text_title")
	g_seekWidgetByName(self._root,"Text_close")
	self:initData()
	self:initHeroList()
	self:touchItem(self.heroItems[1])
end

function UIGuildReward:initData()
	self.levelData = {}
	local index = 1
	local tbData = g_tabSrc("TAB_GuildLevel")
	for k,v in ipairs(tbData) do  
		local _data = v
		if _data.Difficulty == index then
			index = index + 1
			table.insert(self.levelData, {name =_data.s_Name, rewards =  _data.u_BloodReward, monster = _data.u_Monster})
		end
	end
end

function UIGuildReward:initHeroList()
	self.heroItems = {}
	self.ListView_hero:removeAllChildren()
	for k,v in pairs(self.levelData) do
		local item = self.Panel_hero_item:clone()
		item.Image_head = g_seekWidgetByName(item, "Image_head")
		item.Image_badge = g_seekWidgetByName(item, "Image_badge")
		item.Text_name = g_seekWidgetByName(item, "Text_name")
		item.Panel_hero_item_not = g_seekWidgetByName(item, "Panel_hero_item_not")
		item.Image_select = g_seekWidgetByName(item, "Image_select")
		item.Image_man = g_seekWidgetByName(item, "Image_man")
		g_seekWidgetByName(item,"Text_mark")
		item.Image_select:hide()

		if k<=GuildCache.myGuildData.curLevel then
			item.Text_name:setString(v.name)
		else
			item.Text_name:setString(string.format(g_getStrById(990),k))
		end
		
		item.Panel_hero_item_not:setVisible(k>GuildCache.myGuildData.curLevel)
		g_loadTextureByCode(item.Image_head,string.format("res/icon/UIGuildHead/guildhead_%s.png", k) ,self)
		g_loadTextureByCode(item.Image_man,string.format("res/icon/UIGuildHead/guildhead_mask_%s.png", k),self)
		item.index = k
		UIBase:addTouchEventListenerWithType(item, handler(self, self.touchItem))

		self.ListView_hero:pushBackCustomItem(item)
		table.insert(self.heroItems, item)
	end
end

function UIGuildReward:touchItem(sender)
	for k,v in pairs(self.heroItems) do
		v.Image_select:hide()
	end
	sender.Image_select:show()
	index = sender.index
	self:updateRewardList(index)
end

function UIGuildReward:updateRewardList(index)
	self.ListView_goods:removeAllItems()
	local rewards = self.levelData[index].rewards
	for k,v in pairs(rewards) do
		local item = self.Panel_goods_item:clone()
		local Panel_blood = g_seekWidgetByName(item, "Panel_blood")
		local Text_blood_num = g_seekWidgetByName(item, "Text_blood_num")
		local Text_blood_kill = g_seekWidgetByName(item, "Text_blood_kill")

		local Text_order = g_seekWidgetByName(item,"Text_order")
		Text_order:setString(string.format(g_getStrById(961),k))
		local bloodPercent = v[1][1]
		if (bloodPercent) ~= 100 then
			Panel_blood:show()
			Text_blood_kill:hide()
			Text_blood_num:setString(string.format(g_getStrById(960), bloodPercent))
		else
			Panel_blood:hide()
			Text_blood_kill:show()
		end


		for i=1,3 do
			local goodsId = v[i+1][1]
			local goodsSum = v[i+1][2]

			local Image_head_bg = g_seekWidgetByName(item, "Image_head_bg"..i)
			local Image_head = g_seekWidgetByName(Image_head_bg, "Image_head")
			local Text_num = g_seekWidgetByName(Image_head_bg, "Text_num")
			local Image_quality = g_seekWidgetByName(Image_head_bg, "Image_quality")


			local goodsData = g_tab("TAB_Item", goodsId)
			Image_head_bg:loadTexture("quality_bg_" .. goodsData.Quality .. ".png",1)
			Image_quality:loadTexture("quality_" .. goodsData.Quality .. ".png", 1)
			Image_head:loadTexture("item_"..goodsData.Icon..".png", 1)
			Text_num:setString(goodsSum)

			g_setTipsFunc(Image_head, goodsId)
		end
		self.ListView_goods:pushBackCustomItem(item)
	end

end


function UIGuildReward:onMessage(msgId,reader)

end

return UIGuildReward
