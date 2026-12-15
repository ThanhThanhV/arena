local UIActivityTitleGoldRank = class('UIActivityTitleGoldRank', UIBase)

function UIActivityTitleGoldRank:onInit()
	self.csbPath = 'res/ccs/UIActivityTitleGoldRank.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self.Panel_hero = {}
	for i=1,3 do
		table.insert(self.Panel_hero, self.nodes['Panel_hero_'..i])
		g_seekWidgetByName(self.Panel_hero[i], 'Text_guild_name'):setString(g_getStrById(620))
	end
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_91.png",self)
	self.nodes.Image_rank_my:hide()
	self.nodes.Text_rank_my:show()
	self.nodes.Text_rank_my:setString(g_getStrById(624))
	self.nodes.Text_my_layers:setString(0)
	-- self.nodes.Text_explore_my:setString(0)
	self.nodes.Text_my_name:setString(g_player.name)
	g_setPlayerIcon(self,self.nodes.Image_24_0, g_player.configid, g_player.head_frame)
	self:addTouchEventListenerWithType(self.nodes.Image_24_0, function()
		g_look_other_player({id = g_player.id})
	end)
	--14 点金 17 远航 18 快速战斗 19 冒险集结 20 位面迷踪  21 棋盘
	if self._args.rankType == 14 then
		self.nodes.Text_des_4:setString(g_getStrById(1680))
	elseif self._args.rankType == 17 then
		self.nodes.Text_des_4:setString(g_getStrById(1844))
	elseif self._args.rankType == 18 then
		self.nodes.Text_des_4:setString(g_getStrById(1847))
	elseif self._args.rankType == 19 then
		self.nodes.Text_des_4:setString(g_getStrById(1846))
	elseif self._args.rankType == 20 then
		self.nodes.Text_des_4:setString(g_getStrById(1845))
	elseif self._args.rankType == 21 then
		self.nodes.Text_des_4:setString(g_getStrById(3637))	
		self._args.rankType = 24
	end

	-- if self._args.reader then
	-- 	if #self._args.reader.ranker > 0 then
	-- 		self.reader = self._args.reader
	-- 		self.nodes.Image_no_list:hide()
	-- 		g_createListViewItem(self,self.nodes.ListView_layer_rank,1,self.reader.ranker,self.nodes.Panel_layer_show,handler(self,self.updateItem),#self.reader.ranker,nil,nil,nil,nil)
	-- 	else
	-- 		self.nodes.Image_no_list:show()
	-- 	end
	-- else
		local reader = ranking_pb.MSG_RANKING_INFO_REQ()
		reader.rank = self._args.rankType
		NetWorkManager.sendMsg(msg_pb.MSGID_RANKING_INFO_REQ, reader)
	-- end
end

function UIActivityTitleGoldRank:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_RANKING_INFO_RESP and reader.returncode == 0 then
		if #reader.ranker > 0 then
			self.reader = reader
			local rankdata = {}
			for i,v in ipairs(self.reader.ranker) do
				if v.hidden == 1 then
				else
					table.insert(rankdata, v)
				end
				--自己
				if v.id == g_player.id then
					if v.index <= 3 then
						self.nodes.Image_rank_my:show()
						self.nodes.Image_rank_my:loadTexture('number_'..v.index..'.png', 1)
						self.nodes.Text_rank_my:hide()
					else
						self.nodes.Image_rank_my:hide()
						self.nodes.Text_rank_my:show()
						self.nodes.Text_rank_my:setString(v.index)
					end
					
					self.nodes.Text_my_layers:setString(g_name_decode(v.param))
				end
			end
			self.nodes.Image_no_list:hide()
			g_createListViewItem(self,self.nodes.ListView_layer_rank,1,rankdata,self.nodes.Panel_layer_show,handler(self,self.updateItem),#rankdata,nil,nil,nil,nil)
		else
			self.nodes.Image_no_list:show()
		end
	end
end

function UIActivityTitleGoldRank:updateItem(item)
	local Image_rank_all = g_seekWidgetByName(item, 'Image_rank_all')
	local Text_rank_all = g_seekWidgetByName(item, 'Text_rank_all')
	local Image_24 = g_seekWidgetByName(item, 'Image_24')
	local Text_all_name = g_seekWidgetByName(item, 'Text_all_name')
	local Text_layers_all = g_seekWidgetByName(item, 'Text_layers_all')
	local Text_explore_all = g_seekWidgetByName(item, 'Text_explore_all')

	if item.index <= 3 then
		Image_rank_all:show()
		Image_rank_all:loadTexture('number_'..item.index..'.png', 1)
		Text_rank_all:hide()
	else
		Image_rank_all:hide()
		Text_rank_all:show()
		Text_rank_all:setString(item.index)
	end
	g_setPlayerIcon(self,Image_24, item.data.configid, item.data.headframe)
	Text_all_name:setString(g_name_decode(item.data.name))
	Text_layers_all:setString(item.data.param)
	self:addTouchEventListenerWithType(Image_24, function()
		g_look_other_player({id = item.data.id})
	end)
	-- Text_explore_all:setString(item.data.param2)

	--三甲
	if item.data.index <= #self.Panel_hero then
		local Panel_hero = g_seekWidgetByName(self.Panel_hero[item.index], 'Panel_hero')
		local Text_guild_name = g_seekWidgetByName(self.Panel_hero[item.index], 'Text_guild_name')
		Panel_hero:removeAllChildren()
		local effect = GameEffect.createEffect(self,0, g_Modelid(item.data.modelid), nil, nil, false, true)
		effect:setScale(0.3)
		effect:setPosition(cc.p(Panel_hero:getContentSize().width / 2, 0))
		effect:setAnimation(0,"holdon",true)
		effect:addTo(Panel_hero)
		Text_guild_name:setString(g_name_decode(item.data.name))
		self:addTouchEventListenerWithType(Panel_hero, function()
			g_look_other_player({id = item.data.id})
		end)
	end
end

return UIActivityTitleGoldRank