local UIChessRank = class("UIChessRank",UIBase)

function UIChessRank:onInit()
	self.csbPath = "res/ccs/UIChessRank.csb"
	self:createNode()
	g_seekWidgetByName(self._root, 'Panel_touch',handler(self,self.close))

	self.Panel_player = g_seekWidgetByName(self._root,"Panel_player")
    self.ListView_player = g_seekWidgetByName(self._root,"ListView_player")

    self.Button_assist = g_seekWidgetByName(self._root,"Button_assist",handler(self,self.drawRank))
    self.Button_help = g_seekWidgetByName(self._root,"Button_help",handler(self,self.drawReward))
    self.Text_assist = g_seekWidgetByName(self._root,"Text_assist")
    self.Text_help = g_seekWidgetByName(self._root,"Text_help")
    self.Text_time = g_seekWidgetByName(self._root,"Text_time")
    self.Text_time = g_createRichLabelByCopy(self.Text_time,"")
    print("self.Text_time:getTag()",self.Text_time:getTag())
    self.Text_time:setString(g_getStrById(3598))

    self.Panel_reward_show = g_seekWidgetByName(self._root,"Panel_reward_show")
    self.Panel_rank_show = g_seekWidgetByName(self._root,"Panel_rank_show")
	self.ListView_reward = g_seekWidgetByName(self._root,"ListView_reward")
	self.Panel_get_item = g_seekWidgetByName(self._root,"Panel_get_item")
	self.Panel_goods = g_seekWidgetByName(self._root,"Panel_goods")

	self.Image_no_list = g_seekWidgetByName(self._root,"Image_no_list")
	self.rankInfo = self.rankInfo or {}
	self.rankInfo.list = self.rankInfo.list or {}
	self.rankInfo.self_rank = 0
	NetWorkManager.sendMsg(msg_pb.MSGID_CHESSBOARD_RANK_REQ)
	self:drawRank()
end

function UIChessRank:drawReward()
	self.Panel_reward_show:show()
	self.Panel_rank_show:hide()

	self.Button_help:setBright(false)
	self.Text_help:setColor(cc.c3b(113,49,11))

	self.Button_assist:setBright(true)
	self.Text_assist:setColor(cc.c3b(242,226,176))
	self.Image_no_list:hide()
	local args = {
		parentUI = self, -- 父节点
		listView = self.ListView_reward, -- 列表
		num = 1, --每行多少列
		datas = g_tabSrc("TAB_ChessRank"), --所有数据
		item = self.Panel_get_item, -- 需要多次创建的控件
		updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		maxNum = #g_tabSrc("TAB_ChessRank"),
		itemAction = nil, -- 控件效果 有默认的
		parentLayer = nil, -- 默认参数 可以不传
		boder = nil, -- 默认参数 可以不传 会自动计算
		index = nil, -- 默认参数 可以不传 默认从1 开始
		haveAction = nil, -- 是否要动画
		showNum = 10-- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
end

function UIChessRank:updateItem(item)
	local Image_rank = g_seekWidgetByName(item,"Image_rank")
	local Text_rank = g_seekWidgetByName(item,"Text_rank")
	local ListView_reward_item = g_seekWidgetByName(item,"ListView_reward_item")
	if item.data.u_Rank[1] == item.data.u_Rank[2] then
		Text_rank:hide()
		Image_rank:show()
		Image_rank:loadTexture('number_'..item.data.u_Rank[1]..'.png', 1)
	else
		Text_rank:show()
		Text_rank:setString(item.data.u_Rank[1].."-"..item.data.u_Rank[2])
		Image_rank:hide()
	end
	local width = 0
	local awardAll = g_getRewardByDropId(item.data.PriceDropID)
	-- dump(awardAll)
	 for i,v in ipairs(awardAll) do
        local goods = self.Panel_goods:clone()
        local goosdata = {}
        goosdata.configid = v.configid
        goosdata.count = v.itemNum
        local nitem = G_ItemAll:icon({configid = v.configid,netData = goosdata})
        goods:addChild(nitem)
        g_showItemTips(goods,{configid = v.configid})
        ListView_reward_item:pushBackCustomItem(goods)
    end
end


function UIChessRank:showPlayerInfo(sender)
	g_look_other_player({id = sender.id})
end


function UIChessRank:updateRankItem(item)
	local v = item.data
	local Text_rank_player = g_seekWidgetByName(item,'Text_rank_player')
	local Image_rank_player = g_seekWidgetByName(item,'Image_rank_player')
	local Text_name = g_seekWidgetByName(item,"Text_name")
	local Text_power = g_seekWidgetByName(item,"Text_power")
	local Image_head = g_seekWidgetByName(item,"Image_head")
	local Text_customs_num = g_seekWidgetByName(item,"Text_customs_num")
	-- printLog(v)
	g_setPlayerIcon(self,Image_head, v.headid, v.frameId, nil, v.level)

	Image_head.id = v.playerid
	self:addTouchEventListenerWithType(Image_head, handler(self, self.showPlayerInfo))


	Text_power:setString(v.fightpower)
	Text_customs_num:setString(v.floor)
	Text_name:setString(g_name_decode( v.name))
	print("item.index",item.index)
    if item.index == 0 then
		Text_rank_player:setString(g_getStrById(660))
		Image_rank_player:hide()
	elseif item.index <= 3 then
		Text_rank_player:hide()
		Image_rank_player:show()
		Image_rank_player:loadTexture('number_'..item.index..'.png', 1)
	else
		Text_rank_player:show()
		Text_rank_player:setString(item.index)
		Image_rank_player:hide()
	end
end

function UIChessRank:drawRank()


	self.Panel_rank_show:show()
	self.Panel_reward_show:hide()

	self.Button_assist:setBright(false)
	self.Text_assist:setColor(cc.c3b(113,49,11))

	self.Button_help:setBright(true)
	self.Text_help:setColor(cc.c3b(242,226,176))


	self.Panel_player_my = g_seekWidgetByName(self._root,"Panel_player_my")
	local Image_head = g_seekWidgetByName(self.Panel_player_my,"Image_head")
	local Text_name = g_seekWidgetByName(self.Panel_player_my,"Text_name")
	local Text_power = g_seekWidgetByName(self.Panel_player_my,"Text_power")
	local Text_customs_num = g_seekWidgetByName(self.Panel_player_my,"Text_customs_num")
	local Text_rank_player = g_seekWidgetByName(self.Panel_player_my,"Text_rank_player")
	local Image_rank_player = g_seekWidgetByName(self.Panel_player_my,"Image_rank_player")

	g_setPlayerIcon(self,Image_head, g_player.configid, g_player.head_frame,nil,g_player.lv)
	Text_name:setString(g_player.name)
	Text_power:setString(g_player.fightpower)
	Text_customs_num:setString(ChessCache.info.floor)
	Text_rank_player:setString(self.rankInfo.self_rank)

	if self.rankInfo.self_rank == 0 then
		Text_rank_player:setString(g_getStrById(660))
		Image_rank_player:hide()
	elseif self.rankInfo.self_rank <= 3 then
		Text_rank_player:hide()
		Image_rank_player:show()
		Image_rank_player:loadTexture('number_'..self.rankInfo.self_rank..'.png', 1)
	else
		Text_rank_player:show()
		Text_rank_player:setString(self.rankInfo.self_rank)
		Image_rank_player:hide()
	end

	-- required int32	returncode		        = 1;
    -- optional uint32 self_rank               = 2;        // 自己排名
    -- repeated ChessRank list                 = 3;        // 列表

    local args = {
		parentUI = self, -- 父节点
		listView = self.ListView_player, -- 列表
		num = 1, --每行多少列
		datas = self.rankInfo.list, --所有数据
		item = self.Panel_player, -- 需要多次创建的控件
		updateFunc = handler(self,self.updateRankItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		maxNum = #self.rankInfo.list,
		itemAction = nil, -- 控件效果 有默认的
		parentLayer = nil, -- 默认参数 可以不传
		boder = nil, -- 默认参数 可以不传 会自动计算
		index = nil, -- 默认参数 可以不传 默认从1 开始
		haveAction = nil, -- 是否要动画
		showNum = 10-- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)

  --   for i,v in ipairs(self.rankInfo.list) do
  --   	local Panel_player = self.Panel_player:clone()
  --   	local Text_rank_player = g_seekWidgetByName(Panel_player,'Text_rank_player')
  --   	local Image_rank_player = g_seekWidgetByName(Panel_player,'Image_rank_player')
  --   	local Text_name = g_seekWidgetByName(Panel_player,"Text_name")
  --   	local Text_power = g_seekWidgetByName(Panel_player,"Text_power")
  --   	local Image_head = g_seekWidgetByName(Panel_player,"Image_head")
  --   	local Text_customs_num = g_seekWidgetByName(Panel_player,"Text_customs_num")
    	
  --   	g_setPlayerIcon(self,Image_head, v.headid, v.frameId, nil, v.level)
  --   	Text_power:setString(v.fightpower)
  --   	Text_customs_num:setString(v.floor)
  --   	Text_name:setString(v.name)
	 --    if i == 0 then
		-- 	Text_rank_player:setString(g_getStrById(660))
		-- 	Image_rank_player:hide()
		-- elseif i <= 3 then
		-- 	Text_rank_player:hide()
		-- 	Image_rank_player:show()
		-- 	Image_rank_player:loadTexture('number_'..self.rankInfo.self_rank..'.png', 1)
		-- else
		-- 	Text_rank_player:show()
		-- 	Text_rank_player:setString(self.rankInfo.self_rank)
		-- 	Image_rank_player:hide()
		-- end

  --   	self.ListView_player:pushBackCustomItem(Panel_player)
  --   end

    if #self.rankInfo.list == 0 then
    	self.Image_no_list:show()
    else
    	self.Image_no_list:hide()
    end

    -- optional uint64 playerid            = 1;        // 玩家id
    -- optional string name                = 2;        // 玩家名字
    -- optional uint32 frameId             = 3;        // 头像框
    -- optional uint32 headid              = 4;        // 头像id
    -- optional uint64 fightpower          = 5;        // 战力
end

function UIChessRank:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_CHESSBOARD_RANK_RESP then
		self.rankInfo = reader
		self:drawRank()
	end
end

return UIChessRank