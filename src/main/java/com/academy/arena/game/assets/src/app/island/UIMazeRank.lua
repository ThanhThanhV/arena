local UIMazeRank = class("UIMazeRank", UIBase)

function UIMazeRank:onInit()
	self.csbPath = 'res/ccs/UIMazeRank.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_91.png",self)
	self.loglist = self._args.loglist

	self:initUI()
	self:drawList()
end

function UIMazeRank:initUI()
	g_seekWidgetByName(self._root, 'Panel_touch', handler(self, self.closeUI))


	g_seekWidgetByName(self._root, 'Text_des_1')
	g_seekWidgetByName(self._root, 'Text_des_2')
	g_seekWidgetByName(self._root, 'Text_des_3')
	g_seekWidgetByName(self._root, 'Text_des_4')

	self.Panel_hero = {}
	for i=1,3 do
		table.insert(self.Panel_hero, g_seekWidgetByName(self._root, 'Panel_hero_'..i))
	end

	self.Panel_layer_my = g_seekWidgetByName(self._root, 'Panel_layer_my')
	self.ListView_layer_rank = g_seekWidgetByName(self._root, 'ListView_layer_rank')
	self.Panel_layer_show = g_seekWidgetByName(self._root, 'Panel_layer_show',handler(self,self.look))
	self.Image_rank_my = g_seekWidgetByName(self._root, 'Image_rank_my')
	self.Text_rank_my = g_seekWidgetByName(self._root, 'Text_rank_my')
	self.Text_my_name = g_seekWidgetByName(self._root, 'Text_my_name')
	self.Text_my_layers = g_seekWidgetByName(self._root, 'Text_my_layers')
	self.Text_explore_my = g_seekWidgetByName(self._root,'Text_explore_my')
	self.Image_no_list = g_seekWidgetByName(self._root, 'Image_no_list')
end

function UIMazeRank:drawList()
	self.Image_rank_my:hide()
	self.Text_rank_my:show()
	self.Text_rank_my:setString(g_getStrById(624))
	self.Text_my_name:setString(g_player.name)
	self.Text_my_layers:setString(0)
	self.Text_explore_my:setString(0)
	for i=1,3 do
		g_seekWidgetByName(self.Panel_hero[i], 'Text_guild_name'):setString(g_getStrById(620))
	end
	if self.loglist ~= nil and #self.loglist > 0 then
		self.Image_no_list:hide()
		 for i,v in ipairs(self.loglist) do
	        local Panel_get_item = ListCell:create(self.Panel_layer_show, v, i, 6, handler(self,self.updateItem))
	        self.ListView_layer_rank:pushBackCustomItem(Panel_get_item)
	    end
	    self.ListView_layer_rank.posY = self.ListView_layer_rank:getInnerContainer():getPositionY() 
		-- g_createListViewItem(self,self.ListView_layer_rank,1,self.loglist,self.Panel_layer_show,handler(self,self.updateItem),#self.loglist,nil,nil,nil,nil)
		for i,v in ipairs(self.loglist) do
			--自己
			if v.id == g_player.id then
				if i <= 3 then
					self.Image_rank_my:show()
					self.Image_rank_my:loadTexture('number_'..i..'.png', 1)
					self.Text_rank_my:hide()
				else
					self.Image_rank_my:hide()
					self.Text_rank_my:show()
					self.Text_rank_my:setString(i)
				end
				self.Text_my_name:setString(g_name_decode(v.name))
				self.Text_my_layers:setString(v.param)
				self.Text_explore_my:setString(v.param2)
				g_setPlayerIcon(self,self.nodes.Image_24_0,v.configid, v.headframe)
			end

			--三甲
			if i <= #self.Panel_hero then
				local Panel_hero = g_seekWidgetByName(self.Panel_hero[i], 'Panel_hero')
				local Text_guild_name = g_seekWidgetByName(self.Panel_hero[i], 'Text_guild_name')
				Panel_hero:removeAllChildren()
				Panel_hero.id = v.id
				self:addTouchEventListenerWithType(Panel_hero, handler(self, self.look))
				local effect = GameEffect.createEffect(self,0, g_Modelid(v.modelid), nil, nil, false, true)
				-- local effect = GameEffect.createEffect(self,3, 1001, nil, nil, false, true)
				effect:setScale(0.3)
				effect:setPosition(cc.p(Panel_hero:getContentSize().width / 2, 0))
				effect:setAnimation(0,"holdon",true)
				effect:addTo(Panel_hero)
				Text_guild_name:setString(g_name_decode(v.name))
			end
		end
	else
		self.Image_no_list:show()
	end

end

function UIMazeRank:update( ... )
	if self.ListView_layer_rank then
		local innerSize = self.ListView_layer_rank:getInnerContainerSize()
        local listviewSize = self.ListView_layer_rank:getContentSize()
        local posY = self.ListView_layer_rank:getInnerContainer():getPositionY()
        if posY ~= self.ListView_layer_rank.posY then
	        for i,item in ipairs(self.ListView_layer_rank:getItems()) do
	            local itemSize = item:getContentSize()
	            local itemPosY = item:getPositionY()
	            -- aa = bb +cc 
	            if 0 <= itemPosY + posY + itemSize.height*2 and listviewSize.height + itemSize.height*2 >= itemPosY + posY then
	                item:reload()
	            else
	                item:unload()
	            end
	        end
	        self.ListView_layer_rank.posY = self.ListView_layer_rank:getInnerContainer():getPositionY()
        end
    end
end

function UIMazeRank:updateItem(item)
	-- dump(item.data)
	local Image_rank_all = g_seekWidgetByName(item, 'Image_rank_all')
	local Text_rank_all = g_seekWidgetByName(item, 'Text_rank_all')
	-- local Text_player_lv = g_seekWidgetByName(item, 'Text_player_lv')
	local Image_24 = g_seekWidgetByName(item, 'Image_24')
	local Text_all_name = g_seekWidgetByName(item, 'Text_all_name')
	local Text_layers_all = g_seekWidgetByName(item, 'Text_layers_all')
	local Text_explore_all = g_seekWidgetByName(item,"Text_explore_all")
	item.root.id = item.data.id

	print("=========",item.data.id)

	local Image_numbg = g_seekWidgetByName(item,"Image_1")
    g_loadRankImage(Image_numbg,item.index,self)
	if item.index <= 3 then
		Image_rank_all:show()
		Image_rank_all:loadTexture('number_'..item.index..'.png', 1)
		Text_rank_all:hide()

	else
		Image_rank_all:hide()
		Text_rank_all:show()
		Text_rank_all:setString(item.index)
		-- Button_click:hide()
	end
	-- Text_player_lv:setString(item.data.lv)
	-- g_loadTextureByCode(Image_24, 'res/icon/HeroHead/herohead_'..item.data.headid..'.png')
	-- g_loadTextureByCode(Image_24, 'res/icon/HeroHead/herohead_1001.png')
	g_setPlayerIcon(self,Image_24, item.data.configid, item.data.headframe)
	Text_all_name:setString(g_name_decode(item.data.name))
	Text_layers_all:setString(item.data.param)
	Text_explore_all:setString(item.data.param2)
	
end

function UIMazeRank:look( sender )
	print("=====sender",sender.id)
	g_look_other_player({id = sender.id})
end

function UIMazeRank:onMessage(msgId,reader)

end

function UIMazeRank:closeUI()
	-- g_openDlgWithName('UIGuildCopies')
	self:close()
end

return UIMazeRank