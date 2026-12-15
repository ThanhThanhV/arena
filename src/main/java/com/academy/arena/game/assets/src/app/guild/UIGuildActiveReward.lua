local UIGuildActiveReward = class("UIGuildActiveReward",UIBase)

function UIGuildActiveReward:onInit()
    self.csbPath = "res/ccs/UIGuildActiveReward.csb"
    self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_44.png",self)
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.levelReward = g_tabSrc("TAB_GuildMembersLv")

    self.Type = self._args.Type
    self.ListView_chapter_reward = g_seekWidgetByName(self._root,"ListView_chapter_reward")
    self.Panel_get_item = g_seekWidgetByName(self._root,"Panel_get_item"):hide()

	self.Panel_goods = g_seekWidgetByName(self._root,"Panel_goods")

	self.planlist = {}

	for i,v in ipairs(g_player.planlist) do
		if v.tid == self.Type then
			self.planlist.tid = v.tid
			self.planlist.val = v.val
			self.planlist.rewardindex = v.rewardindex
		end
	end
	-- dump(self.planlist)
	self:drawListView()

end

function UIGuildActiveReward:drawListView()
	self.ListView_chapter_reward:stopAllActions()
	self.ListView_chapter_reward:removeAllItems()
	-- local datas = {}
	-- for i,v in ipairs(self.levelReward) do
	-- 	if v.Type == 8 then
	-- 		table.insert(datas,v)
	-- 	end
	-- end
	-- self.ListView_chapter_reward.posY = self.ListView_chapter_reward:getInnerContainer():getPositionY()

	for i,v in ipairs(self.levelReward) do
        local Panel_get_item = ListCell:create(self.Panel_get_item, v, i, 5, handler(self,self.updateCells))
        self.ListView_chapter_reward:pushBackCustomItem(Panel_get_item)
    end
    self.ListView_chapter_reward.posY = self.ListView_chapter_reward:getInnerContainer():getPositionY() 
	-- g_createListViewItem(self.ListView_chapter_reward,self.ListView_chapter_reward,1,self.levelReward,self.Panel_get_item,handler(self,self.updateCells))
end

function UIGuildActiveReward:update( ... )
	if self.ListView_chapter_reward then
		local innerSize = self.ListView_chapter_reward:getInnerContainerSize()
        local listviewSize = self.ListView_chapter_reward:getContentSize()
        local posY = self.ListView_chapter_reward:getInnerContainer():getPositionY()
        if posY ~= self.ListView_chapter_reward.posY then
	        for i,item in ipairs(self.ListView_chapter_reward:getItems()) do
	            local itemSize = item:getContentSize()
	            local itemPosY = item:getPositionY()
	            -- aa = bb +cc 
	            if 0 <= itemPosY + posY + itemSize.height*2 and listviewSize.height + itemSize.height*2 >= itemPosY + posY then
	                item:reload()
	            else
	                item:unload()
	            end
	        end
	        self.ListView_chapter_reward.posY = self.ListView_chapter_reward:getInnerContainer():getPositionY()
        end
    end
end

function UIGuildActiveReward:updateCells(item)
	if not self.planlist then
		return
	end
	item:show()
	local Image_ready_reward = g_seekWidgetByName(item,"Image_ready_reward")
	local Text_chapter = g_seekWidgetByName(item,"Text_chapter")
	local ListView_reward = g_seekWidgetByName(item,"ListView_reward")
	Text_chapter:setString(string.format(g_getStrById(758),item.index))

	for i,v in ipairs(item.data.u_Reward) do
		local cell = self.Panel_goods:clone()
		local itemData = {}
		itemData.count = v[2]
		-- itemData.star = g_tab("TAB_Item",v[1],"Star")
		local nitem = G_ItemAll:icon({configid = v[1],netData = itemData,nogetway = true})
		cell:addChild(nitem)
		g_showItemTips(cell,{configid = v[1],netData = itemData,nogetway = true})
		ListView_reward:pushBackCustomItem(cell)
	end
end

return UIGuildActiveReward