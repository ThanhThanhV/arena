--排行榜
local UIGuildWarRank = class('UIGuildWarRank', UIBase)

function UIGuildWarRank:onInit()
	self.csbPath = 'res/ccs/UIGuildWarRank.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_26.png",self)
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self.Panel_hero = {}
	for i=1,3 do
		table.insert(self.Panel_hero, self.nodes['Panel_hero_'..i])
		g_seekWidgetByName(self.Panel_hero[i], 'Text_guild_name'):setString(g_getStrById(620))
	end
	self.nodes.Image_rank_my:hide()
	self.nodes.Text_rank_my:show()
	self.nodes.Text_rank_my:setString(g_getStrById(624))
	self.nodes.Text_fight_my:setString(0)
	self.nodes.Text_my_star:setString(0)
	self.nodes.Text_my_name:setString(g_player.name)
	g_setPlayerIcon(self,self.nodes.Image_24_0, g_player.configid, g_player.head_frame)
	self:addTouchEventListenerWithType(self.nodes.Image_24_0, function()
		g_look_other_player({id = g_player.id})
	end)
	NetWorkManager.sendMsg(msg_pb.MSGID_FACTIONWAR_RANK_REQ)
end

function UIGuildWarRank:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_FACTIONWAR_RANK_RESP and reader.returncode == 0 then
		local ranklist = reader.ranklist
		if #ranklist > 0 then
			self.nodes.Image_no_list:hide()
			g_createListViewItem(self,self.nodes.ListView_guild_rank,1,ranklist,self.nodes.Panel_guild_show,handler(self,self.updateItem),#ranklist,nil,nil,nil,nil)
		else
			self.nodes.Image_no_list:show()
		end
	end
end

function UIGuildWarRank:updateItem(item)
	local Image_rank_all = g_seekWidgetByName(item, 'Image_rank_all')
	local Text_rank_all = g_seekWidgetByName(item, 'Text_rank_all')
	local Image_player_head = g_seekWidgetByName(item, 'Image_24')
	local Text_all_name = g_seekWidgetByName(item, 'Text_all_name')
	local Text_fight_num = g_seekWidgetByName(item, 'Text_fight_all')
	local Text_star_all = g_seekWidgetByName(item, 'Text_star_all')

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
	g_setPlayerIcon(self,Image_player_head, item.data.headid, item.data.headframe)
	self:addTouchEventListenerWithType(Image_player_head, function()
		g_look_other_player({id = item.data.id})
	end)
	Text_all_name:setString(g_name_decode( item.data.name))
	Text_star_all:setString(item.data.star)
	Text_fight_num:setString(item.data.record)

	--三甲
	if item.index <= #self.Panel_hero then
		local Panel_hero = g_seekWidgetByName(self.Panel_hero[item.index], 'Panel_hero')
		local Text_guild_name = g_seekWidgetByName(self.Panel_hero[item.index], 'Text_guild_name')
		Panel_hero:removeAllChildren()
		local effect = GameEffect.createEffect(self,0, g_Modelid(item.data.modelid), nil, nil, false, true)
		effect:setScale(0.3)
		effect:setPosition(cc.p(Panel_hero:getContentSize().width / 2, 0))
		effect:setAnimation(0,"holdon",true)
		effect:addTo(Panel_hero)
		Text_guild_name:setString(g_name_decode( item.data.name))
		self:addTouchEventListenerWithType(Panel_hero, function()
			g_look_other_player({id = item.data.id})
		end)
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
		
		self.nodes.Text_my_star:setString(item.data.star)
		self.nodes.Text_fight_my:setString(item.data.record)
	end
end

return UIGuildWarRank