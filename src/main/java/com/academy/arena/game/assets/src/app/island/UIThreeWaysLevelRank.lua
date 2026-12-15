local UIThreeWaysLevelRank = class('UIThreeWaysLevelRank', UIBase)

function UIThreeWaysLevelRank:onInit()
	self.csbPath = 'res/ccs/UIThreeWaysLevelRank.csb'
	self:createNode()


	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self.Panel_hero = {}
	for i=1,3 do
		table.insert(self.Panel_hero, self.nodes['Panel_hero_'..i])
		g_seekWidgetByName(self.Panel_hero[i], 'Text_player_name'):setString(g_getStrById(620))
	end
	-- g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_89.png",self)
	self.nodes.Image_rank_my:hide()
	self.nodes.Text_rank_my:show()
	self.nodes.Text_rank_my:setString(g_getStrById(624))
	-- self.nodes.Text_mytotal_num:setString(g_player.fightpower)
	-- self.nodes.Text_mylevel:setString(g_tab("TAB_StoneOceanBoss",ThreeWaysCache.info.mould,"s_Name"))
	-- local maxLevel = ThreeWaysCache.getMaxLevel()
	-- if maxLevel then
	-- 	self.nodes.Text_mylevel:setString(string.format(g_getStrById(4364),maxLevel.difficulty,maxLevel.level))
	-- else
	self.nodes.Text_mylevel:setString(string.format(g_getStrById(4364),ThreeWaysCache.info.difficulty,ThreeWaysCache.getStar()))
	-- end	
	self.nodes.Text_my_name:setString(g_player.name)

	g_setPlayerIcon(self,self.nodes.Image_my_head, g_player.configid, g_player.head_frame, nil, g_player.lv)

	NetWorkManager.sendMsg(msg_pb.MSGID_STONE_OCEAN_RANK_REQ)
	-- self.nodes.Image_no_list:hide()
	
	-- for i,v in ipairs(self._args.worldrank) do
    -- local Panel_get_item = ListCell:create(self.nodes.Panel_guild_show, v, i, 4, handler(self,self.updateItem))
   

end

function UIThreeWaysLevelRank:drawUI()
	if #ThreeWaysCache.rank == 0 then
		self.nodes.Image_no_list:show()
	else	
		for i,v in ipairs(ThreeWaysCache.rank) do
			if v.playerid and v.playerid == g_player.id then
				if i <= 3 then
					self.nodes.Image_rank_my:show()
					self.nodes.Image_rank_my:loadTexture('number_'..i..'.png', 1)
					self.nodes.Text_rank_my:hide()
				else
					self.nodes.Image_rank_my:hide()
					self.nodes.Text_rank_my:show()
					self.nodes.Text_rank_my:setString(i)
				end
		 		-- self.nodes.Text_mytotal_num:setString(v.power)
		 		self.nodes.Text_mylevel:setString(string.format(g_getStrById(4364),ThreeWaysCache.info.difficulty,ThreeWaysCache.info.boss_star_count))
			end

			--三甲
			if i <= #self.Panel_hero then
				local Panel_hero = g_seekWidgetByName(self.Panel_hero[i], 'Panel_hero')
				local Text_player_name = g_seekWidgetByName(self.Panel_hero[i], 'Text_player_name')
				Panel_hero:removeAllChildren()
				print(v.modelid)
				local effect = GameEffect.createEffect(self,0, g_Modelid(v.modelid), nil, nil, false, true)
				effect:setScale(0.3)
				effect:setPosition(cc.p(Panel_hero:getContentSize().width / 2, 0))
				effect:setAnimation(0,"holdon",true)
				effect:addTo(Panel_hero)
				Text_player_name:setString(g_name_decode(v.name))
				if v.srvinfo and v.srvinfo.instance then
					self:addTouchEventListenerWithType(Panel_hero, function()
						g_look_other_player({playerid = v.playerid,serverinstance = v.srvinfo.instance })
					end)
				end
			end
	    end
		self.nodes.Image_no_list:hide()
		local args = {
			    parentUI = self, -- 父节点
			    listView = self.nodes.ListView_level_rank, -- 列表
			    num = 1, --每行多少列
			    datas = ThreeWaysCache.rank, --所有数据
			    item = self.nodes.Panel_level_show, -- 需要多次创建的控件
			    updateFunc = handler(self,self.updatewordItem) , -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
			    maxNum = #ThreeWaysCache.rank, --最大数据  应该跟datas 长度 一样
			    itemAction = nil, -- 控件效果 有默认的
			    parentLayer = nil, -- 默认参数 可以不传
			    boder = nil, -- 默认参数 可以不传 会自动计算
			    index = nil, -- 默认参数 可以不传 默认从1 开始
			    haveAction = nil, -- 是否要动画
			    showNum = 5 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
			}
		g_createListViewItemNew(args)
	end
end

function UIThreeWaysLevelRank:updatewordItem(item)
	local Image_rank_all = g_seekWidgetByName(item, 'Image_rank_all')
	local Text_rank_all = g_seekWidgetByName(item, 'Text_rank_all')
	local Image_player_head = g_seekWidgetByName(item, 'Image_player_head')
	local Text_all_name = g_seekWidgetByName(item, 'Text_all_name')
	local Text_level = g_seekWidgetByName(item, 'Text_level')
	-- local Text_all_fu = g_seekWidgetByName(item,"Text_all_fu"):show()
    -- Text_all_fu:setString(string.format("(%s)",item.data.srvinfo.flag))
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
	g_setPlayerIcon(self,Image_player_head, item.data.configid or item.data.headid, item.data.headframe or item.data.frameid , nil, item.data.lv)
	Text_all_name:setString(g_name_decode(item.data.name))
	-- Text_total_num:setString(item.data.power)
	Text_level:setString(string.format(g_getStrById(4364),item.data.difficulty,item.data.boss_star_count))
	-- g_player.toWord = nil
	-- if type(self._args) ~= "table" then
	-- 	g_player.toWord = false
	-- else
	-- 	g_player.toWord = true
	-- end
	-- dump(g_player.toWord)
	self:addTouchEventListenerWithType(Image_player_head, function()
		g_look_other_player({playerid = item.data.id or item.data.playerid })
	end)
end

function UIThreeWaysLevelRank:onMessage( msgid,reader )
	if msgid == msg_pb.MSGID_STONE_OCEAN_RANK_RESP then
		printLog(reader)
		if reader.returncode == 0 then
			self:drawUI()
		end	
	end	
end

return UIThreeWaysLevelRank	