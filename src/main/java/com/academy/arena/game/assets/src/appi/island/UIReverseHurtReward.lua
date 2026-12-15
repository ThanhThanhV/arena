local UIReverseHurtReward = class('UIReverseHurtReward', UIBase)

function UIReverseHurtReward:onInit()
	self.csbPath = 'res/ccs/UIReverseHurtReward.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self.inhurt = false
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_44.png",self)
	self:stopAllActions()
	self.tabs = {}
	self.tabsrc = g_tabSrc('TAB_BossLevelReward')
	for i,v in ipairs(self.tabsrc) do
		table.insert(self.tabs, table.clone(self.tabsrc[#self.tabsrc - i + 1]))
	end
	-- g_createListViewItem(self, self.nodes.ListView_chapter_reward, 1, self.tabsrc, self.nodes.Panel_get_item, handler(self, self.drawItem), #self.tabsrc)
	local nowhurt = 0
	for i,v in ipairs(self.tabs) do
		print(i, v)
		if nowhurt == 0 and self._args.hurtsum > v.id * 10000 then
			nowhurt = i
			v.nowhurt = true
		end
        local Panel_get_item = ListCell:create(self.nodes.Panel_get_item, v, i, 7, handler(self,self.drawItem))
        self.nodes.ListView_chapter_reward:pushBackCustomItem(Panel_get_item)
    end
    self.nodes.ListView_chapter_reward:jumpToItem(nowhurt,cc.p(0.5,0.55),cc.p(self.nodes.Panel_get_item:getAnchorPoint()))
    self.nodes.ListView_chapter_reward.posY = self.nodes.ListView_chapter_reward:getInnerContainer():getPositionY() + 1
end

function UIReverseHurtReward:update()
	if self.nodes.ListView_chapter_reward then
		local innerSize = self.nodes.ListView_chapter_reward:getInnerContainerSize()
        local listviewSize = self.nodes.ListView_chapter_reward:getContentSize()
        local posY = self.nodes.ListView_chapter_reward:getInnerContainer():getPositionY()
        if posY ~= self.nodes.ListView_chapter_reward.posY then
	        for i,item in ipairs(self.nodes.ListView_chapter_reward:getItems()) do
	            local itemSize = item:getContentSize()
	            local itemPosY = item:getPositionY()
	            if 0 <= itemPosY + posY + itemSize.height*2 and listviewSize.height + itemSize.height*2 >= itemPosY + posY then
	                item:reload()
	            else
	                item:unload()
	            end
	        end
	        self.nodes.ListView_chapter_reward.posY = self.nodes.ListView_chapter_reward:getInnerContainer():getPositionY()
        end
    end
end

function UIReverseHurtReward:drawItem(item)
	local Image_now_hurt = g_seekWidgetByName(item, 'Image_now_hurt')
	Image_now_hurt:hide()
	if item.data.nowhurt then
		Image_now_hurt:show()
	end
	local BitmapFontLabel_hurt = g_seekWidgetByName(item, 'BitmapFontLabel_hurt')
	if item.data.id >= 10000 then
		BitmapFontLabel_hurt:setString(math.floor(tonumber(item.data.id) / 10000)..g_getStrById(1578))
	else
		BitmapFontLabel_hurt:setString(math.floor(tonumber(item.data.id))..g_getStrById(1577))
	end
	local ListView_reward = g_seekWidgetByName(item, 'ListView_reward')
	for i,v in ipairs(g_getRewardByDropId(item.data.Reward)) do
		local Panel_goods = self.nodes.Panel_goods:clone()
		Panel_goods:addChild(G_ItemAll:icon(v))
		ListView_reward:addChild(Panel_goods)
		g_showItemTips(Panel_goods, v)
	end
end

return UIReverseHurtReward