local UIContestGuess = class("UIContestGuess",UIBase)

function UIContestGuess:onInit()
	self.csbPath = "res/ccs/UIContestGuess.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

	self.ListView_mu_video = g_seekWidgetByName(self._root,"ListView_mu_video")
	self.Panel_guild_show = g_seekWidgetByName(self._root,"Panel_guild_show")
	self.Image_no_list = g_seekWidgetByName(self._root,"Image_no_list")
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_59.png",self)
	NetWorkManager.sendMsg(msg_pb.MSGID_COMPET_GUESS_LIST_REQ)
end

function UIContestGuess:drawList( ... )
	
	table.sort( self.listInfo, function (a,b)
		return a.round > b.round
	end)
	local args = {
	    parentUI = self, -- 父节点
	    listView = self.ListView_mu_video, -- 列表
	    num = 1, --每行多少列
	    datas = self.listInfo, --所有数据
	    item = self.Panel_guild_show, -- 需要多次创建的控件
	    updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #self.listInfo, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 7 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)

	if #self.listInfo == 0 then
		self.Image_no_list:show()
	else
		self.Image_no_list:hide()
	end
end

function UIContestGuess:showVedio(sender)
	g_fightVideo(sender.battleid)
	self:close()
end

function UIContestGuess:showNote(sender)
	g_openDlgWithName("UIFightData",nil,{notes = sender.note,leftName = sender.atkname,rightName = sender.defname})
end

function UIContestGuess:updateItem(item)
	local Image_player_head = g_seekWidgetByName(item,"Image_player_head")
	local Image_player_head_other = g_seekWidgetByName(item,"Image_player_head_other")
	local Image_win = g_seekWidgetByName(item,"Image_win")
	local Image_otherwin = g_seekWidgetByName(item,"Image_otherwin")
	local Text_player_name = g_seekWidgetByName(item,"Text_player_name")
	local Text_player_name_other = g_seekWidgetByName(item,"Text_player_name_other")
	local Button_video = g_seekWidgetByName(item,"Button_video",handler(self,self.showVedio))
	local Button_new = g_seekWidgetByName(item,"Button_new",handler(self,self.showNote))
	Text_player_name:setString(g_name_decode( item.data.vs.atk.name))
	Text_player_name_other:setString(g_name_decode( item.data.vs.def.name))
	Button_video.battleid = item.data.vs.battleid
	Button_video.note = item.data.vs.note
	Button_new.note = item.data.vs.note
	Button_new.atkname = item.data.vs.atk.name
	Button_new.defname = item.data.vs.def.name
	Button_video.atkname = item.data.vs.atk.name
	Button_video.defname = item.data.vs.def.name
	g_setPlayerIcon(self,Image_player_head,item.data.vs.atk.headid,item.data.vs.atk.frameid,nil,item.data.vs.atk.lv)
	g_setPlayerIcon(self,Image_player_head_other,item.data.vs.def.headid,item.data.vs.def.frameid,nil,item.data.vs.def.lv)
	print("item.data.vs.note日志 长度为 ",#item.data.vs.note)
	if item.data.round == ContestCache.info.round then
		Image_win:hide()
		Image_otherwin:hide()
		Button_video:hide()
		Button_new:hide()
	elseif item.data.vs.resultcode == 1 then
		Image_win:loadTexture("common_244.png",1)
		Image_otherwin:loadTexture("common_245.png",1)
	elseif item.data.vs.resultcode == 2 then
		Image_win:loadTexture("common_245.png",1)
		Image_otherwin:loadTexture("common_244.png",1)
	else
		Image_win:hide()
		Image_otherwin:hide()
	end

	local Panel_betting = g_seekWidgetByName(item,"Panel_betting")
	local Panel_round_get = g_seekWidgetByName(item,"Panel_round_get")
	local Text_betting_round = g_seekWidgetByName(item,"Text_betting_round")
	Text_betting_round:setString(string.format(g_getStrById(2115),item.data.round))
		
	local Panel_betting = g_seekWidgetByName(item,"Panel_betting")
	local Panel_bet_win = g_seekWidgetByName(item,"Panel_bet_win")
	local Panel_bet_lose = g_seekWidgetByName(item,"Panel_bet_lose")
	if item.data.round == ContestCache.info.round then
		Panel_betting:show()
		Panel_bet_lose:hide()
		Panel_bet_win:hide()
	elseif item.data.offmoney > 0 then
		Panel_betting:hide()
		Panel_bet_win:show()
		Panel_bet_lose:hide()
	else
		Panel_betting:hide()
		Panel_bet_win:hide()
		Panel_bet_lose:show()
	end
	local Text_betting_win_num = g_seekWidgetByName(item,"Text_betting_win_num")
	local Text_betting_lose_num = g_seekWidgetByName(item,"Text_betting_lose_num")
	local Text_betting_num = g_seekWidgetByName(item,"Text_betting_num")
	local Text_betting_player = g_seekWidgetByName(item,"Text_betting_player")
	Text_betting_num:setString(item.data.wagermoney)
	Text_betting_win_num:setString(item.data.offmoney)
	Text_betting_lose_num:setString(item.data.wagermoney)

	if item.data.playerid == item.data.vs.atk.playerid then
		Text_betting_player:setString( item.data.vs.atk.name)
	else
		Text_betting_player:setString( item.data.vs.def.name)
	end

end

function UIContestGuess:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_COMPET_GUESS_LIST_RESP then
		self.listInfo = reader.gs
		self:drawList()
	end
end

return UIContestGuess
