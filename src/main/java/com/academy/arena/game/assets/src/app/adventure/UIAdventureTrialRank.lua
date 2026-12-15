local UIAdventureTrialRank = class('UIAdventureTrialRank', UIBase)

function UIAdventureTrialRank:onInit()
	self.csbPath = 'res/ccs/UIAdventureTrialRank.csb'
	self:createNode()
	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

	self.ctype = self._args.ctype
	self.ranker = self._args.ranker
	self.rankdata = self._args.rankdata

	self:initUI()
	self:uiTouchHandler(self.Button_assist)

end

function UIAdventureTrialRank:initUI()
	g_seekWidgetByName(self._root, 'Button_back', handler(self, self.close))

	 self.Text_assist = g_seekWidgetByName(self._root, 'Text_assist')
	self.Button_assist = g_seekWidgetByName(self._root, 'Button_assist', handler(self, self.uiTouchHandler), nil, 1.0)
	self.Text_help = g_seekWidgetByName(self._root, 'Text_help')
	self.Button_help = g_seekWidgetByName(self._root, 'Button_help', handler(self, self.uiTouchHandler), nil, 1.0)
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_35.png",self)
	self.ListView_player = g_seekWidgetByName(self._root, 'ListView_player')
	self.ListView_reward = g_seekWidgetByName(self._root, 'ListView_reward')
	self.Panel_player = g_seekWidgetByName(self._root, 'Panel_player')
	self.Panel_get_item = g_seekWidgetByName(self._root, 'Panel_get_item')
	self.Panel_player_my = g_seekWidgetByName(self._root, 'Panel_player_my')
	self.Panel_goods = g_seekWidgetByName(self._root, 'Panel_goods')

	self.Image_no_list = g_seekWidgetByName(self._root, 'Image_no_list')
	self.Panel_reward_show = g_seekWidgetByName(self._root, 'Panel_reward_show')
end

function UIAdventureTrialRank:uiTouchHandler(sender)
	if sender == self.Button_assist then --通关排行榜
		self:stopAllActions()
		self.Button_help:setBright(true)
		 self.Button_assist:setBright(false)
		self.Text_assist:setColor(cc.c3b(113,49,11 ))
		self.Text_help:setColor(cc.c3b(242,226,176 ))
		self.ListView_reward:removeAllChildren()
		self.Panel_player_my:show()

		if #self.rankdata == 0 then
			self.Image_no_list:show()
		else
			self.Image_no_list:hide()
		end

		self.Panel_player_my.self = true
		self.Panel_player_my.data = self.ranker
		self:drawItem(self.Panel_player_my)
		self.ListView_player:show()
		self.ListView_player:removeAllChildren()

		for i,v in ipairs(self.rankdata) do
	        local Panel_get_item = ListCell:create(self.Panel_player, v, i, 7, handler(self,self.drawItem))
	        self.ListView_player:pushBackCustomItem(Panel_get_item)
	    end
	    self.ListView_player.posY = self.ListView_player:getInnerContainer():getPositionY() 
		-- g_createListViewItem(self, self.ListView_player, 1, self.rankdata, self.Panel_player, handler(self,self.drawItem), #self.rankdata,nil,nil,nil,nil)
		self.Panel_reward_show:hide()
		self.nodes.Panel_rank_show:show()
	else
		self.Panel_reward_show:show()
		self.Image_no_list:hide()
		self.Text_help:setColor(cc.c3b(113,49,11 ))
		self.Text_assist:setColor(cc.c3b(242,226,176 ))
		self.Button_help:setBright(false)
		 self.Button_assist:setBright(true)
		self.ListView_player:hide()
		local datas = g_tab('TAB_EndlessReward', self.ctype, 'u_RewardDrop')
		self:stopAllActions()
		self.ListView_player:removeAllChildren()
		self.Panel_player_my:hide()
		self.ListView_reward:removeAllChildren()
		self.nodes.Panel_rank_show:hide()
		g_createListViewItem(self, self.ListView_reward, 1, datas, self.Panel_get_item, handler(self,self.drawItem), #datas,nil,nil,nil,nil)
	end
end

function UIAdventureTrialRank:update( ... )
	if self.ListView_player then
		local innerSize = self.ListView_player:getInnerContainerSize()
        local listviewSize = self.ListView_player:getContentSize()
        local posY = self.ListView_player:getInnerContainer():getPositionY()
        if posY ~= self.ListView_player.posY then
	        for i,item in ipairs(self.ListView_player:getItems()) do
	            local itemSize = item:getContentSize()
	            local itemPosY = item:getPositionY()
	            -- aa = bb +cc 
	            if 0 <= itemPosY + posY + itemSize.height*2 and listviewSize.height + itemSize.height*2 >= itemPosY + posY then
	                item:reload()
	            else
	                item:unload()
	            end
	        end
	        self.ListView_player.posY = self.ListView_player:getInnerContainer():getPositionY()
        end
    end
end

function UIAdventureTrialRank:drawItem(item)
	if self.Panel_player_my:isVisible() then
		local Image_rank_player = g_seekWidgetByName(item, 'Image_rank_player')
		local Text_rank_player = g_seekWidgetByName(item, 'Text_rank_player')
		local Image_head_bg = g_seekWidgetByName(item, 'Image_head_bg')
		local Image_head = g_seekWidgetByName(item, 'Image_head')
		local Text_level = g_seekWidgetByName(item, 'Text_level')
		local Text_name = g_seekWidgetByName(item, 'Text_name')
		local Text_power = g_seekWidgetByName(item, 'Text_power')
		local Text_customs = g_seekWidgetByName(item, 'Text_customs')
		local Text_customs_num = g_seekWidgetByName(item, 'Text_customs_num')
		local Image_numbg = g_seekWidgetByName(item,"Image_1")
		local Image_light = g_seekWidgetByName(item,"Image_light")
		if item.self then
			if GAME_NAME == "xiyou" then
				if Image_light then
					Image_light:show()
				end
			end
			Image_rank_player:hide()
			Text_rank_player:setString(g_getStrById(624))
			g_setPlayerIcon(self,Image_head, g_player.configid, g_player.head_frame, nil, g_player.lv)
			Text_level:setString(g_player.lv)
			Text_name:setString(g_name_decode( g_player.name))
			Text_power:setString(g_player.fightpower)
			Image_head.id = g_player.id
			if item.data then
				Text_customs_num:setString(item.data.param)
				if item.data.index <= 3 then
					Image_rank_player:show()
					Text_rank_player:hide()
					Image_rank_player:loadTexture('number_'..item.data.index..'.png', 1)
				else
					Image_rank_player:hide()
					Text_rank_player:show()
					Text_rank_player:setString(item.data.index)
				end
			else
				Text_customs_num:setString(0)
			end
		else
			g_loadRankImage(Image_numbg,item.data.index,self)
			if GAME_NAME == "xiyou" then
				if Image_light then
					Image_light:hide()
				end
			end
			if item.data.index <= 3 then
				Image_rank_player:show()
				Text_rank_player:hide()
				Image_rank_player:loadTexture('number_'..item.data.index..'.png', 1)
			else
				Image_rank_player:hide()
				Text_rank_player:show()
				Text_rank_player:setString(item.data.index)
			end
			g_setPlayerIcon(self,Image_head, item.data.configid, item.data.headframe, nil, item.data.lv)
			Text_level:setString(item.data.lv)
			Text_name:setString(g_name_decode(item.data.name))
			Text_customs_num:setString(item.data.param)
			Text_power:setString(item.data.power)
			Image_head.id = item.data.id
		end
		self:addTouchEventListenerWithType(Image_head, handler(self, self.showPlayerInfo))
	else
		local Text_rank = g_seekWidgetByName(item, 'Text_rank')
		local Image_rank = g_seekWidgetByName(item, 'Image_rank')
		local ListView_reward = g_seekWidgetByName(item, 'ListView_reward')
		if item.data[1] == item.data[2] then
			Text_rank:hide()
			Image_rank:show()
			Image_rank:loadTexture('number_'..item.data[1]..'.png', 1)
		else
			Text_rank:show()
			Text_rank:setString(item.data[1]..'-'..item.data[2])
			Image_rank:hide()
		end

		local dropdatas = {}
		for i,v in ipairs(g_tabSrc("TAB_Drop")) do
			if item.data[3] == v.DropID then
				table.insert(dropdatas, v)
			end
		end

		for i,v in ipairs(dropdatas) do
			local item = self.Panel_goods:clone()
			local item_ = G_ItemAll:icon({configid = v.DropItemID, netData = {count = v.MaxDropNum}})
			item:addChild(item_)
			g_showItemTips(item, {configid = v.DropItemID, netData = {count = v.MaxDropNum}})
			ListView_reward:addChild(item)
		end
	end
end

function UIAdventureTrialRank:showPlayerInfo(sender)
	g_look_other_player({id = sender.id})
end

return UIAdventureTrialRank
