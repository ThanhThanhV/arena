local UIReverseRank = class('UIReverseRank', UIBase)

function UIReverseRank:onInit()
	self.csbPath = 'res/ccs/UIReverseRank.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self.Panel_hero = {}
	for i=1,3 do
		table.insert(self.Panel_hero, self.nodes['Panel_hero_'..i])
		g_seekWidgetByName(self.Panel_hero[i], 'Text_player_name'):setString(g_getStrById(620))
	end
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_91.png",self)
	self.nodes.Image_rank_my:hide()
	self.nodes.Text_rank_my:show()
	self.nodes.Text_rank_my:setString(g_getStrById(624))
	self.nodes.Text_mytotal_num:setString(string.format(g_getStrById(1280), 0))
	self.nodes.Text_myhigh_num:setString(string.format(g_getStrById(1281), 0))
	self.nodes.Text_my_name:setString(g_player.name)
	if #self._args > 0 then
		self.nodes.Image_no_list:hide()
		g_createListViewItem(self,self.nodes.ListView_guild_rank,1,self._args,self.nodes.Panel_guild_show,handler(self,self.updateItem),#self._args,nil,nil,nil,nil)
	else
		self.nodes.Image_no_list:show()
	end
end

function UIReverseRank:updateItem(item)
	local Image_rank_all = g_seekWidgetByName(item, 'Image_rank_all')
	local Text_rank_all = g_seekWidgetByName(item, 'Text_rank_all')
	local Image_player_head = g_seekWidgetByName(item, 'Image_player_head')
	local Text_all_name = g_seekWidgetByName(item, 'Text_all_name')
	local Text_total_num = g_seekWidgetByName(item, 'Text_total_num')
	local Text_high_num = g_seekWidgetByName(item, 'Text_high_num')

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
	end
	g_setPlayerIcon(self,Image_player_head, item.data.configid, item.data.headframe)
	Text_all_name:setString(g_name_decode( item.data.name))
	Text_total_num:setString(string.format(g_getStrById(1280), g_getBigNumString(item.data.param)))
	Text_high_num:setString(string.format(g_getStrById(1281), g_getBigNumString(item.data.param2)))

	--三甲
	if item.index <= #self.Panel_hero then
		local Panel_hero = g_seekWidgetByName(self.Panel_hero[item.index], 'Panel_hero')
		local Text_player_name = g_seekWidgetByName(self.Panel_hero[item.index], 'Text_player_name')
		Panel_hero:removeAllChildren()
		local effect = GameEffect.createEffect(self,0, g_Modelid(item.data.modelid), nil, nil, false, true)
		effect:setScale(0.3)
		effect:setPosition(cc.p(Panel_hero:getContentSize().width / 2, 0))
		effect:setAnimation(0,"holdon",true)
		effect:addTo(Panel_hero)
		Text_player_name:setString(g_name_decode( item.data.name))
	end

	--自己
	if item.data.id == g_player.id then
		if item.index <= 3 then
			self.nodes.Image_rank_my:show()
			self.nodes.Image_rank_my:loadTexture('number_'..item.index..'.png', 1)
			self.nodes.Text_rank_my:hide()
		else
			self.nodes.Image_rank_my:hide()
			self.nodes.Text_rank_my:show()
			self.nodes.Text_rank_my:setString(item.index)
		end
		
		self.nodes.Text_mytotal_num:setString(string.format(g_getStrById(1280), g_getBigNumString(item.data.param)))
		self.nodes.Text_myhigh_num:setString(string.format(g_getStrById(1281), g_getBigNumString(item.data.param2)))
	end
end

return UIReverseRank