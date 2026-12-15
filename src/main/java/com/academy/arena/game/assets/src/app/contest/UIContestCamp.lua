local UIContestCamp = class("UIContestCamp",UIBase)

function UIContestCamp:onInit()
	self.csbPath = "res/ccs/UIContestCamp.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.Panel_my_team = g_seekWidgetByName(self._root,"Panel_my_team")
	self.Panel_already = g_seekWidgetByName(self._root,"Panel_already")
	self.Panel_no_team = g_seekWidgetByName(self._root,"Panel_no_team")
	self.Button_add = g_seekWidgetByName(self._root,"Button_add",handler(self,self.addteam))
	if ContestCache.info.stage == 5 then
		g_gray(self.Button_add)
	end
	self.Text_wait = g_seekWidgetByName(self._root,"Text_wait")
	self.road = self._args.road
	print("self.road",self.road)
	self.state = self._args.state
	self.Image_no_list = g_seekWidgetByName(self._root,"Image_no_list")
	self.Panel_list = g_seekWidgetByName(self._root,"Panel_list")
	self.ListView_team = g_seekWidgetByName(self._root,"ListView_team")
	self.Text_already = g_seekWidgetByName(self._root,"Text_already")
	self.Panel_hero_show = g_seekWidgetByName(self._root,"Panel_hero_show")
	self.Panel_change = g_seekWidgetByName(self.Panel_my_team,"Panel_change"):hide()
	self.Image_title = g_seekWidgetByName(self._root,"Image_title")
	self.images = {"res/icon/UITitle/title_144.png","res/icon/UITitle/title_143.png","res/icon/UITitle/title_142.png"}
	g_loadTextureByCode(self.Image_title,self.images[self.road],self)
	self:drawInfo()

	local reader = compet_pb.MSG_COMPET_ROUND_ACTOR_REQ()
	reader.round = self.road
	printLog(reader)
	NetWorkManager.sendMsg(msg_pb.MSGID_COMPET_ROUND_ACTOR_REQ,reader)
end

function UIContestCamp:addteam( ... )
	if ContestCache.info.stage == 5 then
		g_showTipsById(2626)
		return
	end
	if ContestCache.info.enrolled ~= 1 then
		g_showTipsById(2542)
		return
	end
	local reader = compet_pb.MSG_COMPET_SELECT_ROUND_REQ()
	reader.round = self.road
	NetWorkManager.sendMsg(msg_pb.MSGID_COMPET_SELECT_ROUND_REQ,reader)
end

function UIContestCamp:drawInfo()
	if ContestCache.info.self_way == 0 then
		self.Panel_my_team:hide()
		self.Panel_already:hide()
		self.Panel_no_team:show()
	elseif ContestCache.info.self_way == self.road then
		self.Panel_my_team:show()
		self.Panel_already:hide()
		self.Panel_no_team:hide()
	else
		self.Panel_my_team:hide()
		self.Panel_already:show()
		self.Panel_no_team:hide()
	end

	if ContestCache.info.self_way == 1 then
		self.Text_already:setString(g_getStrById(2528))
	elseif ContestCache.info.self_way == 2 then
		self.Text_already:setString(g_getStrById(2527))
	elseif ContestCache.info.self_way == 3 then
		self.Text_already:setString(g_getStrById(2526))
	end


	if ContestCache.info.self_way == 1 then
		self.Text_already:setString(g_getStrById(2573))
	elseif ContestCache.info.self_way == 2 then
		self.Text_already:setString(g_getStrById(2575))
	elseif ContestCache.info.self_way == 3 then
		self.Text_already:setString(g_getStrById(2574))
	end

end

function UIContestCamp:showChange()
	if self.Panel_change:isVisible() then
		self.Panel_change:hide()
	else
		self.Panel_change:show()
	end
end

function UIContestCamp:drawMyInfo(all_actor)
	local myPlay = nil
	for i,v in ipairs(all_actor) do
		if v.actor.playerid == g_player.id then
			myPlay = v
		end
	end
	if myPlay then
		local Text_name = g_seekWidgetByName(self.Panel_my_team,"Text_name")
		local BitmapFontLabel_fight = g_seekWidgetByName(self.Panel_my_team,"BitmapFontLabel_fight")
		local ListView_hero = g_seekWidgetByName(self.Panel_my_team,"ListView_hero")
		local Button_change = g_seekWidgetByName(self.Panel_my_team,"Button_change",handler(self,self.showChange))
		local Button_click = g_seekWidgetByName(self.Panel_my_team,"Button_click")
		local Button_manage = g_seekWidgetByName(self.Panel_my_team,"Button_manage")
		if ContestCache.info.stage == 5 then
			g_gray(Button_change)
		end
		Text_name:setString(g_player.name)
		BitmapFontLabel_fight:setString(myPlay.actor.power)

		ListView_hero:removeAllChildren()
		for i,v in ipairs(myPlay.hero) do
			local Panel_hero_show = self.Panel_hero_show:clone()
			local nitem = G_ItemAll:icon({configid = v.configid,netData = v})
		  	Panel_hero_show:addChild(nitem)
			ListView_hero:pushBackCustomItem(Panel_hero_show)
		end
		if myPlay.reliefer.configid ~= 0 then
			local Panel_hero_show = self.Panel_hero_show:clone()
			local nitem = G_ItemAll:icon({configid = myPlay.reliefer.configid,netData = myPlay.reliefer,reliefer = true})
		  	Panel_hero_show:addChild(nitem)
			ListView_hero:pushBackCustomItem(Panel_hero_show)
		end
		if ContestCache.info.self_way == self.road then
			local btns = {Button_manage,Button_click}
			local ways = {1,2,3}
			local des = {g_getStrById(2528),g_getStrById(2527),g_getStrById(2526)}

			table.remove(ways,ContestCache.info.self_way)

			for i,v in ipairs(ways) do
				if btns[i] then
					UIBase:addTouchEventListenerWithType(btns[i],handler(self,self.setRoad))
					btns[i].road = v
					local Text_des_btn = g_seekWidgetByName(btns[i],"Text_des_btn")
					Text_des_btn:setString(des[v])
				end
			end
		end
	end
end

function UIContestCamp:setRoad(sender)
	local reader = compet_pb.MSG_COMPET_SELECT_ROUND_REQ()
	reader.round = sender.road
	NetWorkManager.sendMsg(msg_pb.MSGID_COMPET_SELECT_ROUND_REQ,reader)
	self.Panel_change:hide()
end

function UIContestCamp:drawList(reader)
	if #reader.actor == 0 then
		self.Image_no_list:show()
	else
		self.Image_no_list:hide()
	end
	local actors = reader.actor
	table.sort( actors, function ( a,b )
		return a.actor.enrolltime < b.actor.enrolltime
	end)
	local args = {
	    parentUI = self, -- 父节点
	    listView = self.ListView_team, -- 列表
	    num = 1, --每行多少列
	    datas = actors, --所有数据
	    item = self.Panel_list, -- 需要多次创建的控件
	    updateFunc = handler(self,self.updateTeam), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #actors, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 4 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)

	self:drawMyInfo(actors)

-- message HeroShow
-- {
-- 	optional uint32 configid 	= 1;
-- 	optional uint32	lv 			= 2;
-- 	optional uint32 fight 		= 3;
-- 	optional uint32 star 		= 4;
-- 	optional uint32 skinid		= 5;
-- }

-- optional Actor actor = 1;
	
-- 	repeated HeroShow hero = 2;
	
-- 	optional HeroShow reliefer = 3; // 援军

	-- optional uint32		playerid	= 1;
	-- optional string		name		= 2;
	-- optional uint32		lv			= 3;
	-- optional uint32		headid		= 4;
	-- optional uint32		frameid		= 5;
	-- optional uint32 	modelid		= 6;
	-- optional uint32 	title		= 7;
	-- optional uint32		power		= 8;
	-- optional uint32		gender		= 9;// 性别
	-- optional uint32		serverid	= 10;
	-- optional int32		viplv		= 11;
	-- optional uint32		tp			= 12;//体力值
	-- optional uint32		killnum		= 13;//击杀数量
	-- optional uint32		way			= 14;


	self.Text_wait:setString(string.format(g_getStrById(2530),#reader.actor))
end

function UIContestCamp:updateTeam(item)
	local Image_my_bg = g_seekWidgetByName(item,"Image_my_bg")
	local Text_name = g_seekWidgetByName(item,"Text_name")
	local ListView_hero_list = g_seekWidgetByName(item,"ListView_hero_list")
	local Image_head = g_seekWidgetByName(item,"Image_head")
	local Text_fight = g_seekWidgetByName(item,"Text_fight")
	local Text_spirit_num = g_seekWidgetByName(item,"Text_spirit_num")
	Text_spirit_num:setString(item.data.actor.tp)

	for i,v in ipairs(item.data.hero) do
		local Panel_hero_show = self.Panel_hero_show:clone()
		local LoadingBar_1 = g_seekWidgetByName(Panel_hero_show,"LoadingBar_1")
		LoadingBar_1:setPercent(100)
		local nitem = G_ItemAll:icon({configid = v.configid,netData = v})
	  	Panel_hero_show:addChild(nitem)
		ListView_hero_list:pushBackCustomItem(Panel_hero_show)
	end
	if item.data.reliefer.configid ~= 0 then
		local Panel_hero_show = self.Panel_hero_show:clone()
		local LoadingBar_1 = g_seekWidgetByName(Panel_hero_show,"LoadingBar_1")
		LoadingBar_1:setPercent(100)
		local nitem = G_ItemAll:icon({configid = item.data.reliefer.configid,netData = item.data.reliefer,reliefer = true})
	  	Panel_hero_show:addChild(nitem)
		ListView_hero_list:pushBackCustomItem(Panel_hero_show)
	end
	Text_fight:setString(item.data.actor.power)
	Text_name:setString(g_name_decode( item.data.actor.name))
	g_setPlayerIcon(self,Image_head,item.data.actor.headid,item.data.actor.frameid,nil,item.data.actor.lv)

	if item.data.actor.playerid == g_player.id then
		Image_my_bg:show()
	else
		Image_my_bg:hide()
	end

end

function UIContestCamp:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_COMPET_SELECT_ROUND_RESP then
		local reader = compet_pb.MSG_COMPET_SELECT_ROUND_REQ()
		reader.round = self.road
		NetWorkManager.sendMsg(msg_pb.MSGID_COMPET_ROUND_ACTOR_REQ,reader)
		self:drawInfo()
	elseif msgId == msg_pb.MSGID_COMPET_ROUND_ACTOR_RESP then
		self:drawList(reader)
	end
end

return UIContestCamp