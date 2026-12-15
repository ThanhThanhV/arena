local UIChaosRank = class("UIChaosRank", UIBase)

function UIChaosRank:onInit()
	self.csbPath = 'res/ccs/UIChaosRank.csb'
	self:createNode()

	self.loglist = self._args.loglist

	g_seekWidgetByName(self._root, 'Panel_touch', handler(self, self.closeUI))
	self:addTouchEventListenerWithType(self.nodes.Button_rank,handler(self, self.selectPage))
	self.Text_rank = g_seekWidgetByName(self.nodes.Button_rank,"Text_rank")
	self.nodes.Button_rank._type = 1
	self:addTouchEventListenerWithType(self.nodes.Button_preview,handler(self, self.selectPage))
	self.Text_preview = g_seekWidgetByName(self.nodes.Button_preview,"Text_preview")
	self.nodes.Button_preview._type = 2
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_35.png",self)
	self.Image_ranktitle = g_seekWidgetByName(self._root,"Image_ranktitle")
	self.Image_rankword = g_seekWidgetByName(self._root,"Image_rankword")
	g_seekWidgetByName(self._root,"Text_des_1")
	g_seekWidgetByName(self._root,"Text_des_2")
	g_seekWidgetByName(self._root,"Text_des_5"):setString(g_getStrById(2855))
	self.Image_no_list = g_seekWidgetByName(self._root,"Image_no_list")
	self.ListView_list_reward = g_seekWidgetByName(self._root,"ListView_list_reward")

	self:selectPage({_type = 1})
end

function UIChaosRank:selectPage( sender )
	self.nodes.ListView_list:removeAllChildren()
	self:stopAllActions()
	self.ListView_list_reward:removeAllItems()
	self.ListView_list_reward:stopAllActions()
	self.type = sender._type
	if sender._type == 1 then
		self.nodes.Button_rank:setBright(false)
		self.nodes.Button_preview:setBright(true)
		self.Text_rank:setColor(cc.c3b(113,49,11 ))
  		self.Text_preview:setColor(cc.c3b(242,226,176 ))
		self:drawList()
		self.Image_ranktitle:hide()
		self.nodes.ListView_list:show()
		self.ListView_list_reward:hide()
		self.Image_rankword:show()
	else
		self.Image_rankword:hide()
		self.nodes.ListView_list:hide()
		self.ListView_list_reward:show()
		self.nodes.Button_rank:setBright(true)
		self.nodes.Button_preview:setBright(false)
		self.Text_preview:setColor(cc.c3b(113,49,11 ))
  		self.Text_rank:setColor(cc.c3b(242,226,176 ))
		self.Image_no_list:hide()
		g_createListViewItem(self,self.ListView_list_reward,1,g_tabSrc("TAB_ChaosReward"),self.nodes.Panel_reward,handler(self,self.updateReward))
		self.Image_ranktitle:show()
	end
end

function UIChaosRank:updateReward( item )
	local Image_num = g_seekWidgetByName(item,"Image_num")
	local Text_rank = g_seekWidgetByName(item,"Text_rank")
	local ListView_reward = g_seekWidgetByName(item,"ListView_reward")

	local Image_numbg = g_seekWidgetByName(item,"Image_numbg")
    g_loadRankImage(Image_numbg,item.index,self)
	if item.index <= 3 then
		Image_num:show()
		Image_num:loadTexture('number_'..item.index..'.png', 1)
		Text_rank:hide()

	else
		Image_num:hide()
		Text_rank:show()
		Text_rank:setString(string.format("%s-%s",item.data.u_Rank[1],item.data.u_Rank[2]))
		-- Button_click:hide()
	end
	for i,v in ipairs(g_tabSrc("TAB_Drop")) do
		if v.DropID == item.data.DropId then
			local goods = self.nodes.Panel_reward_item:clone()
			local Item = G_ItemAll:icon({configid = v.DropItemID, netData = {count = v.MaxDropNum}})
			-- Item:setScale(1)
			goods:addChild(Item)
			g_showItemTips(goods, {configid = v.DropItemID, netData = {count = v.MaxDropNum}})
			ListView_reward:addChild(goods)
		end
	end
end

function UIChaosRank:drawList()
	self.Panel_self = g_seekWidgetByName(self._root,"Panel_self")
	self.Text_name = g_seekWidgetByName(self.Panel_self,"Text_name"):setString(g_player.name)
	self.Text_power = g_seekWidgetByName(self.Panel_self,"Text_power"):setString(g_player.fightpower)
	self.Text_clear = g_seekWidgetByName(self.Panel_self,"Text_clear"):setString(string.format(g_getStrById(2856),0))
	self.Image_my_rank = g_seekWidgetByName(self.Panel_self,"Image_my_rank"):hide()
	self.Text_my_rank = g_seekWidgetByName(self.Panel_self,"Text_my_rank"):setString(g_getStrById(624))
	local Image_head = g_seekWidgetByName(self.Panel_self,"Image_head")
	-- self.nodes.Image_my_rank:hide()
	-- self.nodes.Text_my_rank:show()
	-- self.nodes.Text_my_rank:setString(item.index)
	g_setPlayerIcon(self,Image_head, g_player.configid,g_player.head_frame)
	if self.loglist ~= nil and #self.loglist > 0 then
		self.Image_no_list:hide()
		 for i,v in ipairs(self.loglist) do
	        local Panel_get_item = ListCell:create(self.nodes.Panel_list, v, i, 8, handler(self,self.updateItem))
	        self.nodes.ListView_list:pushBackCustomItem(Panel_get_item)
	    end
    	self.nodes.ListView_list.posY = self.nodes.ListView_list:getInnerContainer():getPositionY() 
    	--自己
    	for i,v in ipairs(self.loglist) do
			if v.playerid == g_player.id then
				if i <= 3 then
					self.Image_my_rank:show()
					self.Image_my_rank:loadTexture('number_'..i..'.png', 1)
					self.Text_my_rank:hide()
				else
					self.Image_my_rank:hide()
					self.Text_my_rank:show()
					self.Text_my_rank:setString(i)
				end
				self.Text_name:setString(g_name_decode( v.name))
				self.Text_power:setString(v.power)
				self.nodes.Text_clear:setString(string.format(g_getStrById(2856),v.layers))
			end
    	end
	else
		self.Image_no_list:show()
	end
end

function UIChaosRank:update( ... )
	if self.nodes.ListView_list and self.type == 1 then
		local innerSize = self.nodes.ListView_list:getInnerContainerSize()
        local listviewSize = self.nodes.ListView_list:getContentSize()
        local posY = self.nodes.ListView_list:getInnerContainer():getPositionY()
        if posY ~= self.nodes.ListView_list.posY then
	        for i,item in ipairs(self.nodes.ListView_list:getItems()) do
	            local itemSize = item:getContentSize()
	            local itemPosY = item:getPositionY()
	            -- aa = bb +cc 
	            if 0 <= itemPosY + posY + itemSize.height*2 and listviewSize.height + itemSize.height*2 >= itemPosY + posY then
	                item:reload()
	            else
	                item:unload()
	            end
	        end
	        self.nodes.ListView_list.posY = self.nodes.ListView_list:getInnerContainer():getPositionY()
        end
    end
end

function UIChaosRank:updateItem(item)
	-- dump(item.data)
	local Image_num = g_seekWidgetByName(item, 'Image_num')
	local Text_rank = g_seekWidgetByName(item, 'Text_rank')
	-- local Text_player_lv = g_seekWidgetByName(item, 'Text_player_lv')
	local Image_head = g_seekWidgetByName(item, 'Image_head')
	local Text_name = g_seekWidgetByName(item, 'Text_name')
	local Text_power = g_seekWidgetByName(item,"Text_power")
	local Text_clear = g_seekWidgetByName(item,"Text_clear"):setString(string.format(g_getStrById(2856),item.data.layers))

	local Image_numbg = g_seekWidgetByName(item,"Image_numbg")
    g_loadRankImage(Image_numbg,item.index,self)
	if item.index <= 3 then
		Image_num:show()
		Image_num:loadTexture('number_'..item.index..'.png', 1)
		Text_rank:hide()

	else
		Image_num:hide()
		Text_rank:show()
		Text_rank:setString(item.index)
		-- Button_click:hide()
	end
	-- Text_player_lv:setString(item.data.lv)
	-- g_loadTextureByCode(Image_head, 'res/icon/HeroHead/herohead_'..item.data.headid..'.png')
	-- g_loadTextureByCode(Image_head, 'res/icon/HeroHead/herohead_1001.png')
	g_setPlayerIcon(self,Image_head, item.data.headid, item.data.frameid)
	Text_name:setString(g_name_decode( item.data.name))
	Text_power:setString(item.data.power)

end

function UIChaosRank:look( sender )
	-- g_openDlgWithName("UISpaceHeroMessage",nil,{heroData = sender.data})
end

function UIChaosRank:onMessage(msgId,reader)

end

function UIChaosRank:closeUI()
	-- g_openDlgWithName('UIGuildCopies')
	self:close()
end

return UIChaosRank