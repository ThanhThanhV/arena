local UIContestFight = class("UIContestFight",UIBase)

function UIContestFight:onInit()
	self.csbPath = "res/ccs/UIContestFight.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))


	self.Button_warjournal = g_seekWidgetByName(self._root,"Button_warjournal",handler(self,self.showNow))
	self.Button_myjournal = g_seekWidgetByName(self._root,"Button_myjournal",handler(self,self.showHistory))
	self.Text_warjournal = g_seekWidgetByName(self._root,"Text_warjournal")
	self.Text_myjournal = g_seekWidgetByName(self._root,"Text_myjournal")

	self.Image_next = g_seekWidgetByName(self._root,"Image_next"):hide()
	self.Image_title = g_seekWidgetByName(self._root,"Image_title")
	self.images = {"res/icon/UITitle/title_144.png","res/icon/UITitle/title_143.png","res/icon/UITitle/title_142.png"}
	g_loadTextureByCode(self.Image_title,self.images[self._args.road],self)

	self.Panel_now = g_seekWidgetByName(self._root,"Panel_now"):hide()
	self.Panel_history = g_seekWidgetByName(self._root,"Panel_history"):hide()

	self.ListView_now = g_seekWidgetByName(self.Panel_now,"ListView_journal")
	self.ListView_wait = g_seekWidgetByName(self._root,"ListView_wait")

	self.ListView_history = g_seekWidgetByName(self.Panel_history,"ListView_journal")

	self.Panel_wait = g_seekWidgetByName(self._root,"Panel_wait")
	self.Panel_list = g_seekWidgetByName(self._root,"Panel_list")

	self.Image_no_team = g_seekWidgetByName(self._root,"Image_no_team")
	self.Panel_state = g_seekWidgetByName(self._root,"Panel_state"):hide()
	self.Image_state = g_seekWidgetByName(self._root,"Image_state")

	self.Image_no_ready = g_seekWidgetByName(self._root,"Image_no_ready")

	local reader = compet_pb.MSG_COMPET_CURR_VERSUS_REQ()
	reader.round = self._args.road
	NetWorkManager.sendMsg(msg_pb.MSGID_COMPET_CURR_VERSUS_REQ,reader)


	local reader = compet_pb.MSG_COMPET_HISTORY_VERSUS_REQ()
	reader.round = self._args.road
	NetWorkManager.sendMsg(msg_pb.MSGID_COMPET_HISTORY_VERSUS_REQ,reader)
	self:showNow()

end


function UIContestFight:drawNow( ... )
	if not self.nowFightInfo then
		return
	end
	local Text_my = g_seekWidgetByName(self.Panel_now,"Text_my")
	local Text_enemy = g_seekWidgetByName(self.Panel_now,"Text_enemy")
	print("----------self.nowFightInfo.versus-",#self.nowFightInfo.versus)
	print("----------self.nowFightInfo.factor-",#self.nowFightInfo.factor)
	local nowMyNum = #self.nowFightInfo.versus + #self.nowFightInfo.factor
	local nowOhtherNum = #self.nowFightInfo.versus + #self.nowFightInfo.oactor
	Text_my:setString("["..g_serverid..g_getStrById(58).."]"..g_getStrById(2586)..nowMyNum.."/"..self.nowFightInfo.fmax)
	Text_enemy:setString("["..ContestCache.info.opp_serverid..g_getStrById(58).."]"..g_getStrById(2586)..nowOhtherNum.."/"..self.nowFightInfo.omax)
	
	if nowMyNum == 0 and nowOhtherNum == 0 then
		self.ListView_now:hide()
		self.Panel_state:show()
		g_loadTextureByCode(self.Image_state,"res/icon/UIContest/ui_contest_4.png",self)
	elseif nowMyNum == 0 and nowOhtherNum > 0 then --lose
		self.ListView_now:hide()
		self.Panel_state:show()
		g_loadTextureByCode(self.Image_state,"res/icon/UIContest/ui_contest_2.png",self)
	elseif nowMyNum > 0 and nowOhtherNum == 0 then -- win
		self.ListView_now:hide()
		self.Panel_state:show()
		g_loadTextureByCode(self.Image_state,"res/icon/UIContest/ui_contest_3.png",self)
	else
		self.ListView_now:show()
		self.Panel_state:hide()
	end

	-- optional uint32		playerid	= 1;
	-- optional string		name		= 2;
	-- optional uint32		lv			= 3;
	-- optional uint32		headid		= 4;
	-- optional uint32		frameid		= 5;
	-- optional uint32 		modelid		= 6;
	-- optional uint32 		title		= 7;
	-- optional uint32		power		= 8;
	-- optional uint32		gender		= 9;// 性别
	-- optional uint32		serverid	= 10;
	-- optional int32		viplv		= 11;
	-- optional uint32		tp			= 12;//体力值
	-- optional uint32		killnum		= 13;//击杀数量
	-- optional uint32		way			= 14;


	-- optional Actor			atk			= 1;

	-- optional Actor			def			= 2;

	-- optional uint64			battleid	= 3;

	-- optional uint32			resultcode	= 4;
	
	-- optional uint32			versusid	= 5;
	self.ListView_now:removeAllChildren()
	if #self.nowFightInfo.versus == 0 then
		self.Image_next:show()
	else
		self.Image_next:hide()
	end
	for i,v in ipairs(self.nowFightInfo.versus) do
		local Panel_list = self.Panel_list:clone()
		local Image_listback = g_seekWidgetByName(Panel_list,"Image_listback",handler(self,self.showVedio))
		Image_listback.versusid = v.versusid
		local Panel_my = g_seekWidgetByName(Panel_list,"Panel_my")
		local Panel_enemy = g_seekWidgetByName(Panel_list,"Panel_enemy")

		local Text_server = g_seekWidgetByName(Panel_my,"Text_server")
		local Text_name = g_seekWidgetByName(Panel_my,"Text_name")
		local Text_spirit_num = g_seekWidgetByName(Panel_my,"Text_spirit_num")
		local Image_head = g_seekWidgetByName(Panel_my,"Image_head",handler(self,self.lookPlayer))
		Image_head.playerid = v.atk.playerid
		Image_head.serverid = v.atk.serverid
		local Image_no_fight = g_seekWidgetByName(Panel_my,"Image_no_fight"):hide()

		local Image_sign = g_seekWidgetByName(Panel_list,"Image_sign"):hide()
		local Image_sign_0 = g_seekWidgetByName(Panel_list,"Image_sign_0"):hide()

		Text_server:setString("["..v.atk.serverid..g_getStrById(58).."]")
		Text_name:setString(v.atk.name)
		Text_spirit_num:setString(v.atk.tp)
		g_setPlayerIcon(self,Image_head,v.atk.headid,v.atk.frameid,nil,v.atk.lv)
		
		local Text_server = g_seekWidgetByName(Panel_enemy,"Text_server")
		local Text_name = g_seekWidgetByName(Panel_enemy,"Text_name")
		local Text_spirit_num = g_seekWidgetByName(Panel_enemy,"Text_spirit_num")
		local Image_head = g_seekWidgetByName(Panel_enemy,"Image_head",handler(self,self.lookPlayer))
		Image_head.playerid = v.def.playerid
		Image_head.serverid = v.def.serverid
		Text_server:setString("["..v.def.serverid..g_getStrById(58).."]")
		Text_name:setString(v.def.name)
		Text_spirit_num:setString(v.def.tp)
		g_setPlayerIcon(self,Image_head,v.def.headid,v.def.frameid,nil,v.def.lv)

		local Image_no_fight = g_seekWidgetByName(Panel_enemy,"Image_no_fight"):hide()
		local Image_vs = g_seekWidgetByName(Panel_list,"Image_vs"):hide()
		local Panel_effect_fight = g_seekWidgetByName(Panel_list,"Panel_effect_fight")
		local effect  = GameEffect.createEffect(self,4,127,nil,nil,false)
		effect:setAnimation(0,"animation",true)
		effect:setPosition(Panel_effect_fight:getContentSize().width/2,Panel_effect_fight:getContentSize().height/2)
		effect:addTo(Panel_effect_fight)
		
		self.ListView_now:pushBackCustomItem(Panel_list)
	end

	local waitFightInfo = {}

	if #self.nowFightInfo.factor >= #self.nowFightInfo.oactor then
		waitFightInfo = self.nowFightInfo.factor
	else
		waitFightInfo = self.nowFightInfo.oactor
	end

	print("33",#waitFightInfo)
	print("orint",#self.nowFightInfo.oactor)
	print("self.nowFightInfo.omax",self.nowFightInfo.omax)
	print("self.nowFightInfo.fmax",self.nowFightInfo.fmax)
	local args = {
	    parentUI = self, -- 父节点
	    listView = self.ListView_wait, -- 列表
	    num = 1, --每行多少列
	    datas = waitFightInfo, --所有数据
	    item = self.Panel_wait, -- 需要多次创建的控件
	    updateFunc = handler(self,self.updateWaitItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #waitFightInfo, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 7 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)

	if #waitFightInfo == 0 then
		self.Image_no_team:show()
		self.Image_no_ready:show()
	else
		self.Image_no_team:hide()
		self.Image_no_ready:hide()
	end

end

function UIContestFight:showNow( ... )
	self.Button_warjournal:setBright(false)
	self.Button_myjournal:setBright(true)

	self.Text_warjournal:setColor(cc.c3b(113,49,11))
	self.Text_warjournal:disableEffect()

	self.Text_myjournal:setColor(cc.c3b(242,226,176))
	self.Text_myjournal:disableEffect()	

	self.Panel_now:show()
	self.Panel_history:hide()

	if not self.nowFightInfo then
		return
	end
	self:drawNow()

	-- required int32 returncode 	= 1;
	
	-- repeated CompetVersus versus = 2;
	
	-- repeated Actor	factor		= 3;

	-- optional uint32 fmax		= 4;

	-- repeated Actor	oactor		= 5;

	-- optional uint32 omax		= 6;

end

function UIContestFight:updateWaitItem(item)
	local Panel_wait = item
	local i = item.index
	local Panel_my_team = g_seekWidgetByName(Panel_wait,"Panel_my_team")
	local Panel_enemy_team = g_seekWidgetByName(Panel_wait,"Panel_enemy_team")

	if self.nowFightInfo.factor[i] then
		local Text_server = g_seekWidgetByName(Panel_my_team,"Text_server")
		local Text_name = g_seekWidgetByName(Panel_my_team,"Text_name")
		local Text_spirit_num = g_seekWidgetByName(Panel_my_team,"Text_spirit_num")
		local Image_head = g_seekWidgetByName(Panel_my_team,"Image_head",handler(self,self.lookPlayer))

		local actor = self.nowFightInfo.factor[i]
		Image_head.playerid = actor.playerid
		Image_head.serverid = actor.serverid
		Text_server:setString("["..actor.serverid..g_getStrById(58).."]")
		Text_name:setString(actor.name)
		Text_spirit_num:setString(actor.tp)
		g_setPlayerIcon(self,Image_head,actor.headid,actor.frameid,nil,actor.lv)

	else
		Panel_my_team:hide()
	end

	if self.nowFightInfo.oactor[i] then
		local actor = self.nowFightInfo.oactor[i]
		local Text_server = g_seekWidgetByName(Panel_enemy_team,"Text_server")
		local Text_name = g_seekWidgetByName(Panel_enemy_team,"Text_name")
		local Text_spirit_num = g_seekWidgetByName(Panel_enemy_team,"Text_spirit_num")
		local Image_head = g_seekWidgetByName(Panel_enemy_team,"Image_head",handler(self,self.lookPlayer))
		Image_head.serverid = actor.serverid
		local actor = self.nowFightInfo.oactor[i]
		Image_head.playerid = actor.playerid
		Text_server:setString("["..actor.serverid..g_getStrById(58).."]")
		Text_name:setString(actor.name)
		Text_spirit_num:setString(actor.tp)
		g_setPlayerIcon(self,Image_head,actor.headid,actor.frameid,nil,actor.lv)
	else
		Panel_enemy_team:hide()
	end

end

function UIContestFight:lookPlayer(sender)
	if sender.serverid ~= g_serverid then
		g_look_other_player({playerid = sender.playerid,serverinstance = ContestCache.info.serverinstance})
	else
		g_look_other_player({playerid = sender.playerid})
	end
end

function UIContestFight:updateHistoryItem(item)
	local v = item.data
	local Panel_list = item
	local Image_listback = g_seekWidgetByName(Panel_list,"Image_listback",handler(self,self.showVedio))
	Image_listback.versusid = v.versusid
	local Panel_my = g_seekWidgetByName(Panel_list,"Panel_my")
	local Panel_enemy = g_seekWidgetByName(Panel_list,"Panel_enemy")
	local Image_no_fightl = g_seekWidgetByName(Panel_my,"Image_no_fight"):hide()
	local Image_no_fightr = g_seekWidgetByName(Panel_enemy,"Image_no_fight"):hide()

	local Text_server = g_seekWidgetByName(Panel_my,"Text_server")
	local Text_name = g_seekWidgetByName(Panel_my,"Text_name")
	local Text_spirit_num = g_seekWidgetByName(Panel_my,"Text_spirit_num")
	local Image_head = g_seekWidgetByName(Panel_my,"Image_head",handler(self,self.lookPlayer))
	Image_head.playerid = v.atk.playerid
	Image_head.serverid = v.atk.serverid

	local Image_sign = g_seekWidgetByName(Panel_list,"Image_sign"):hide()
	local Image_sign_0 = g_seekWidgetByName(Panel_list,"Image_sign_0"):hide()
	local Image_vs = g_seekWidgetByName(Panel_list,"Image_vs")
	Text_server:setString("["..v.atk.serverid..g_getStrById(58).."]")
	Text_name:setString(g_name_decode( v.atk.name))
	Text_spirit_num:setString(v.atk.tp)
	g_setPlayerIcon(self,Image_head,v.atk.headid,v.atk.frameid,nil,v.atk.lv)
	if v.resultcode == 1 then -- 1 攻方赢 2守方赢 
		-- Image_no_fightr:show()
		-- Image_no_fightl:hide()
		Image_sign:show()
		Image_sign_0:hide()
	elseif v.resultcode == 2 then -- 1 攻方赢 2守方赢 
		-- Image_no_fightr:hide()
		-- Image_no_fightl:show()
		Image_sign:hide()
		Image_sign_0:show()
	end
	if v.atk.tp == 0 then
		Image_no_fightl:show()
	end
	
	if v.def.tp == 0 then
		Image_no_fightr:show()
	end

	local Text_server = g_seekWidgetByName(Panel_enemy,"Text_server")
	local Text_name = g_seekWidgetByName(Panel_enemy,"Text_name")
	local Text_spirit_num = g_seekWidgetByName(Panel_enemy,"Text_spirit_num")
	local Image_head = g_seekWidgetByName(Panel_enemy,"Image_head",handler(self,self.lookPlayer))
	Text_server:setString("["..v.def.serverid..g_getStrById(58).."]")
	Text_name:setString(g_name_decode( v.def.name))
	Text_spirit_num:setString(v.def.tp)
	g_setPlayerIcon(self,Image_head,v.def.headid,v.def.frameid,nil,v.def.lv)
	Image_head.playerid = v.def.playerid
	Image_head.serverid = v.def.serverid

	-- local Panel_effect_fight = g_seekWidgetByName(Panel_list,"Panel_effect_fight")
	-- local effect  = GameEffect.createEffect(self,4,127,nil,nil,false)
	-- effect:setAnimation(0,"animation",true)
	-- effect:setPosition(Panel_effect_fight:getContentSize().width/2,Panel_effect_fight:getContentSize().height/2)
	-- effect:addTo(Panel_effect_fight)

end

function UIContestFight:drawHistory( ... )
	if not self.historyFightInfo then
		return
	end
	if not self.nowFightInfo then
		return
	end
	local Image_no_record = g_seekWidgetByName(self._root,"Image_no_record")

	local Text_my = g_seekWidgetByName(self.Panel_history,"Text_my")
	local Text_enemy = g_seekWidgetByName(self.Panel_history,"Text_enemy")

	Text_my:setString("["..g_serverid..g_getStrById(58).."]"..g_getStrById(2586)..(#self.nowFightInfo.versus + #self.nowFightInfo.factor).."/"..self.nowFightInfo.fmax)
	Text_enemy:setString("["..ContestCache.info.opp_serverid..g_getStrById(58).."]"..g_getStrById(2586)..(#self.nowFightInfo.versus + #self.nowFightInfo.oactor).."/"..self.nowFightInfo.omax)

	table.sort( self.historyFightInfo.versus,function (a,b)
		return a.create_time > b.create_time
	end)

	local args = {
	    parentUI = self, -- 父节点
	    listView = self.ListView_history, -- 列表
	    num = 1, --每行多少列
	    datas = self.historyFightInfo.versus, --所有数据
	    item = self.Panel_list, -- 需要多次创建的控件
	    updateFunc = handler(self,self.updateHistoryItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #self.historyFightInfo.versus, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 7 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)


	if #self.historyFightInfo.versus == 0 then
		Image_no_record:show()
	else
		Image_no_record:hide()
	end
end

function UIContestFight:showHistory( ... )
	if not self.historyFightInfo then
		return
	end
	if not self.nowFightInfo then
		return
	end
	self.Button_myjournal:setBright(false)
	self.Button_warjournal:setBright(true)

	self.Text_myjournal:setColor(cc.c3b(113,49,11))
	self.Text_myjournal:disableEffect()

	self.Text_warjournal:setColor(cc.c3b(242,226,176))

	self.Text_warjournal:disableEffect()


	self.Panel_now:hide()
	self.Panel_history:show()

	self:drawHistory()
end

function UIContestFight:reGetNetInfo( ... )
	local reader = compet_pb.MSG_COMPET_CURR_VERSUS_REQ()
	reader.round = self._args.road
	NetWorkManager.sendMsg(msg_pb.MSGID_COMPET_CURR_VERSUS_REQ,reader)


	local reader = compet_pb.MSG_COMPET_HISTORY_VERSUS_REQ()
	reader.round = self._args.road
	NetWorkManager.sendMsg(msg_pb.MSGID_COMPET_HISTORY_VERSUS_REQ,reader)
end

function UIContestFight:showVedio(sender)
	if sender.versusid == self.nowFightInfo.guessid and ContestCache.info.section == 1 then
		g_showTipsById(2545)
		return
	end
	g_openDlgWithName("UIContestVideo",nil,{versusid = sender.versusid})
end

function UIContestFight:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_COMPET_HISTORY_VERSUS_RESP then
		if reader.returncode == 0 then
			self.historyFightInfo = reader
			self:drawHistory()
		end
	elseif msgId == msg_pb.MSGID_COMPET_CURR_VERSUS_RESP then
		if reader.returncode == 0 then
			self.nowFightInfo = reader
			self:drawNow()
		end
	end
end

return UIContestFight