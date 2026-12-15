local UITowerRaceRank = class("UITowerRaceRank",UIBase)

function UITowerRaceRank:onInit()
	self.csbPath = 'res/ccs/UITowerRaceRank.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self.Panel_hero = {}
	for i=1,3 do
		table.insert(self.Panel_hero, self.nodes['Panel_hero_'..i])
		g_seekWidgetByName(self.Panel_hero[i], 'Text_guild_name'):setString(g_getStrById(620))
	end
	self.nodes.Image_rank_my:hide()
	self.nodes.Text_rank_my:show()
	self.nodes.Text_rank_my:setString(g_getStrById(624))
	self.nodes.Text_my_layers:setString(0)
	
	self.nodes.Text_my_name:setString(g_player.name)
	g_setPlayerIcon(self,self.nodes.Image_24_0, g_player.configid, g_player.head_frame, nil, g_player.lv)
	local title = {204,205,206,207,208}
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_"..title[self._args.race - 1]..".png",self)
	-- local reader = racetower_pb.MSG_RACETOWER_RANK_REQ()
	-- reader.race_type = self._args.race
	-- NetWorkManager.sendMsg(msg_pb.MSGID_RACETOWER_RANK_REQ, reader)
	local races = {25,26,27,28,29}
	local reader = ranking_pb.MSG_RANKING_INFO_REQ()
	print(races[self._args.race - 1])
	reader.rank = races[self._args.race - 1]
	NetWorkManager.sendMsg(msg_pb.MSGID_RANKING_INFO_REQ, reader)
end

function UITowerRaceRank:openBox(sender)
	g_openDlgWithName('UIRankReward', nil, self._args)
end


function UITowerRaceRank:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_RANKING_INFO_RESP and reader.returncode == 0 then
		self.ranklist = reader.ranker
		printLog(reader)
		self.rank = reader.self_rank
		if #self.ranklist > 0 then
			self.nodes.Image_no_list:hide()
		 	local args = {
			    parentUI = self, -- 父节点
			    listView = self.nodes.ListView_layer_rank, -- 列表
			    num = 1, --每行多少列
			    datas = self.ranklist, --所有数据
			    item = self.nodes.Panel_layer_show, -- 需要多次创建的控件
			    updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
			    maxNum = #self.ranklist, --最大数据  应该跟datas 长度 一样
			    itemAction = nil, -- 控件效果 有默认的
			    parentLayer = nil, -- 默认参数 可以不传
			    boder = nil, -- 默认参数 可以不传 会自动计算
			    index = nil, -- 默认参数 可以不传 默认从1 开始
			    haveAction = nil, -- 是否要动画
			    showNum = 6 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
			}
			g_createListViewItemNew(args)
		    -- self.nodes.ListView_layer_rank.posY = self.nodes.ListView_layer_rank:getInnerContainer():getPositionY() 

		    --自己
		    for i,v in ipairs(self.ranklist) do
				if v.id == g_player.id then
					if i <= 3 then
						self.nodes.Image_rank_my:show()
						self.nodes.Image_rank_my:loadTexture('number_'..i..'.png', 1)
						self.nodes.Text_rank_my:hide()
					else
						self.nodes.Image_rank_my:hide()
						self.nodes.Text_rank_my:show()
						self.nodes.Text_rank_my:setString(i)
					end
					self.nodes.Text_my_layers:setString(v.param)
				end
			    --三甲
				if i <= #self.Panel_hero then
					local Panel_hero = g_seekWidgetByName(self.Panel_hero[i], 'Panel_hero')
					local Text_guild_name = g_seekWidgetByName(self.Panel_hero[i], 'Text_guild_name')
					Panel_hero:removeAllChildren()
					local effect = GameEffect.createEffect(self,0, g_Modelid(v.modelid), nil, nil, false, true)
					effect:setScale(0.3)
					effect:setPosition(cc.p(Panel_hero:getContentSize().width / 2, 0))
					effect:setAnimation(0,"holdon",true)
					effect:addTo(Panel_hero)
					Text_guild_name:setString(g_name_decode(v.name))
					self:addTouchEventListenerWithType(Panel_hero, function()
						g_look_other_player({playerid = v.id})
					end)
				end
		    end

			-- g_createListViewItem(self,self.nodes.ListView_layer_rank,1,self.ranklist,self.nodes.Panel_layer_show,handler(self,self.updateItem),#self.ranklist,nil,nil,nil,nil)
		else
			self.nodes.Image_no_list:show()
		end
	end
end


function UITowerRaceRank:updateItem(item)
	local Image_rank_all = g_seekWidgetByName(item, 'Image_rank_all')
	local Text_rank_all = g_seekWidgetByName(item, 'Text_rank_all')
	local Image_player_head = g_seekWidgetByName(item, 'Image_24')
	local Text_all_name = g_seekWidgetByName(item, 'Text_all_name')
	local Text_layers_all = g_seekWidgetByName(item, 'Text_layers_all')
	local Text_times_all = g_seekWidgetByName(item, 'Text_times_all')
	local Image_light = g_seekWidgetByName(item,"Image_light")
	local Image_numbg = g_seekWidgetByName(item,"Image_1")
    g_loadRankImage(Image_numbg,item.index,self)

    if GAME_NAME == "xiyou" then
	    if item.data.id == g_player.id then
	    	Image_light:show()
	    else
	    	Image_light:hide()
	    end
	end
	if item.index <= 3 then
		Image_rank_all:show()
		Image_rank_all:loadTexture('number_'..item.index..'.png', 1)
		Text_rank_all:hide()
	else
		Image_rank_all:hide()
		Text_rank_all:show()
		Text_rank_all:setString(item.index)
	end
	g_setPlayerIcon(self,Image_player_head, item.data.configid, item.data.headframe, nil, item.data.lv)
	Text_layers_all:setString(item.data.param)
	Text_all_name:setString(g_name_decode(item.data.name))
	self:addTouchEventListenerWithType(Image_player_head, function()
		g_look_other_player({playerid = item.data.id})
	end)

end

return UITowerRaceRank