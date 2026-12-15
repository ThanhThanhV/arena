--战力排行榜
local UIFightRank = class('UIFightRank', UIBase)

function UIFightRank:onInit()
	
	self.csbPath = 'res/ccs/UIFightRank.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self.Panel_hero = {}
	for i=1,3 do
		table.insert(self.Panel_hero, self.nodes['Panel_hero_'..i])
		g_seekWidgetByName(self.Panel_hero[i], 'Text_player_name'):setString(g_getStrById(620))
	end
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_89.png",self)
	self.nodes.Image_rank_my:hide()
	self.nodes.Text_rank_my:show()
	self.nodes.Text_rank_my:setString(g_getStrById(624))
	self.nodes.Text_mytotal_num:setString(g_player.fightpower)
	
	self.nodes.Text_my_name:setString(g_player.name)
	g_setPlayerIcon(self,self.nodes.Image_my_head, g_player.configid, g_player.head_frame, nil, g_player.lv)
	if type(self._args) ~= "table" then
		local reader = ranking_pb.MSG_RANKING_INFO_REQ()
		reader.rank = self._args
		NetWorkManager.sendMsg(msg_pb.MSGID_RANKING_INFO_REQ, reader)
	else
		self.nodes.Image_no_list:hide()
		for i,v in ipairs(self._args.worldrank) do
			-- printLog(v)
		end
		-- for i,v in ipairs(self._args.worldrank) do
        -- local Panel_get_item = ListCell:create(self.nodes.Panel_guild_show, v, i, 4, handler(self,self.updateItem))
        print(self.nodes.Panel_guild_show)
        local args = {
			    parentUI = self, -- 父节点
			    listView = self.nodes.ListView_guild_rank, -- 列表
			    num = 1, --每行多少列
			    datas = self._args.worldrank, --所有数据
			    item = self.nodes.Panel_guild_show, -- 需要多次创建的控件
			    updateFunc = handler(self,self.updatewordItem) , -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
			    maxNum = #self._args.worldrank, --最大数据  应该跟datas 长度 一样
			    itemAction = nil, -- 控件效果 有默认的
			    parentLayer = nil, -- 默认参数 可以不传
			    boder = nil, -- 默认参数 可以不传 会自动计算
			    index = nil, -- 默认参数 可以不传 默认从1 开始
			    haveAction = nil, -- 是否要动画
			    showNum = 5 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
			}
		g_createListViewItemNew(args)

        -- dump(i)
        -- dump(Text_all_fu:getString())
        
        -- self.nodes.ListView_guild_rank:pushBackCustomItem(Panel_get_item)
	    -- end
	    -- self:setMyinfo(self._args.myInfo)
	    self:drawWordhuman(self._args.worldrank)

	end
	if GAME_NAME == "xiyou" then
		local rewardType = {}
	    for i,v in ipairs(g_tabSrc('TAB_RankReward')) do
	        if not table.indexOf(rewardType, v.RankId) then
	            table.insert(rewardType, v.RankId)
	        end
	    end
		self.Button_box = g_seekWidgetByName(self._root,"Button_box",handler(self,self.openBox)):hide()
	    if table.indexOf(rewardType, self._args) ~= nil then
            self.Button_box:show()
            self:addReddot(self.__cname, self.Button_box, -5, -5, RankCache.reddotBoxType, 1,self._args)
        end
	end
end

function UIFightRank:openBox(sender)
	g_openDlgWithName('UIRankReward', nil, self._args)
end

function UIFightRank:update( ... )
	if self.nodes.ListView_guild_rank and type(self._args) ~= "table" then
		local innerSize = self.nodes.ListView_guild_rank:getInnerContainerSize()
        local listviewSize = self.nodes.ListView_guild_rank:getContentSize()
        local posY = self.nodes.ListView_guild_rank:getInnerContainer():getPositionY()
        if posY ~= self.nodes.ListView_guild_rank.posY then
	        for i,item in ipairs(self.nodes.ListView_guild_rank:getItems()) do
	            local itemSize = item:getContentSize()
	            local itemPosY = item:getPositionY()
	            -- aa = bb +cc 
	            if 0 <= itemPosY + posY + itemSize.height*2 and listviewSize.height + itemSize.height*2 >= itemPosY + posY then
	                item:reload()
	            else
	                item:unload()
	            end
	        end
	        self.nodes.ListView_guild_rank.posY = self.nodes.ListView_guild_rank:getInnerContainer():getPositionY()
        end
    end
end

function UIFightRank:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_RANKING_INFO_RESP and reader.returncode == 0 then
		-- printLog(reader)
		self.ranklist = reader.ranker
		if #self.ranklist > 0 then
			self.nodes.Image_no_list:hide()
			for i,v in ipairs(self.ranklist) do
		        local Panel_get_item = ListCell:create(self.nodes.Panel_guild_show, v, i, 4, handler(self,self.updateItem))
		        g_seekWidgetByName(self._root,"Text_all_fu"):hide()
		        self.nodes.ListView_guild_rank:pushBackCustomItem(Panel_get_item)
		    end
		    self.nodes.ListView_guild_rank.posY = self.nodes.ListView_guild_rank:getInnerContainer():getPositionY() 

		    --自己
		    self:drawhuman(self.ranklist)
			-- g_createListViewItem(self,self.nodes.ListView_guild_rank,1,self.ranklist,self.nodes.Panel_guild_show ,handler(self,self.updateItem),#self.ranklist,nil,nil,nil,nil)
		else
			self.nodes.Image_no_list:show()
		end
	end
end

function UIFightRank:drawWordhuman(data)
	for i,v in ipairs(data) do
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
	 		self.nodes.Text_mytotal_num:setString(v.power)
		end

		--三甲
		if i <= #self.Panel_hero then
			local Panel_hero = g_seekWidgetByName(self.Panel_hero[i], 'Panel_hero')
			local Text_guild_name = g_seekWidgetByName(self.Panel_hero[i], 'Text_player_name')
			Panel_hero:removeAllChildren()
			local effect = GameEffect.createEffect(self,0, g_Modelid(v.modelid), nil, nil, false, true)
			effect:setScale(0.3)
			effect:setPosition(cc.p(Panel_hero:getContentSize().width / 2, 0))
			effect:setAnimation(0,"holdon",true)
			effect:addTo(Panel_hero)
			Text_guild_name:setString(g_name_decode(v.name))
			if v.srvinfo and v.srvinfo.instance then
				self:addTouchEventListenerWithType(Panel_hero, function()
					g_look_other_player({playerid = v.playerid,serverinstance = v.srvinfo.instance })
				end)
			end
		end
    end
end

function UIFightRank:drawhuman(data)
	for i,v in ipairs(data) do
		if v.id and v.id == g_player.id then
			if i <= 3 then
				dump(i)
				dump(v.id)
				self.nodes.Image_rank_my:show()
				self.nodes.Image_rank_my:loadTexture('number_'..i..'.png', 1)
				self.nodes.Text_rank_my:hide()
			else
				self.nodes.Image_rank_my:hide()
				self.nodes.Text_rank_my:show()
				self.nodes.Text_rank_my:setString(i)
			end
	 		self.nodes.Text_mytotal_num:setString(v.power)
		end
		--三甲
		if i <= #self.Panel_hero then
			local Panel_hero = g_seekWidgetByName(self.Panel_hero[i], 'Panel_hero')
			local Text_guild_name = g_seekWidgetByName(self.Panel_hero[i], 'Text_player_name')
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
end



function UIFightRank:updatewordItem(item)
	local Image_rank_all = g_seekWidgetByName(item, 'Image_rank_all')
	local Text_rank_all = g_seekWidgetByName(item, 'Text_rank_all')
	local Image_player_head = g_seekWidgetByName(item, 'Image_player_head')
	local Text_all_name = g_seekWidgetByName(item, 'Text_all_name')
	local Text_total_num = g_seekWidgetByName(item, 'Text_total_num')
	local Text_all_fu = g_seekWidgetByName(item,"Text_all_fu"):show()
    Text_all_fu:setString(string.format("(%s)",item.data.srvinfo.flag))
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
	Text_total_num:setString(item.data.power)
	g_player.toWord = nil
	if type(self._args) ~= "table" then
		g_player.toWord = false
	else
		g_player.toWord = true
	end
	dump(g_player.toWord)
	self:addTouchEventListenerWithType(Image_player_head, function()
		g_look_other_player({playerid = item.data.id or item.data.playerid ,serverinstance =item.data.srvinfo.instance })
	end)
end


function UIFightRank:updateItem(item)
	local Image_rank_all = g_seekWidgetByName(item, 'Image_rank_all')
	local Text_rank_all = g_seekWidgetByName(item, 'Text_rank_all')
	local Image_player_head = g_seekWidgetByName(item, 'Image_player_head')
	local Text_all_name = g_seekWidgetByName(item, 'Text_all_name')
	local Text_total_num = g_seekWidgetByName(item, 'Text_total_num')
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
	Text_total_num:setString(item.data.power)
	g_player.toWord = {}
	if type(self._args) ~= "table" then
		g_player.toWord = false
	else
		g_player.toWord = true
	end
	self:addTouchEventListenerWithType(Image_player_head, function()
		g_look_other_player({playerid = item.data.id or item.data.playerid})
	end)
end



return UIFightRank