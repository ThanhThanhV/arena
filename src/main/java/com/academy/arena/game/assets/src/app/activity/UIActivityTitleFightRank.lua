local UIActivityTitleFightRank = class('UIActivityTitleFightRank', UIBase)

function UIActivityTitleFightRank:onInit()
	self.csbPath = 'res/ccs/UIActivityTitleFightRank.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Button_assist, handler(self, self.selectRank))
	self:addTouchEventListenerWithType(self.nodes.Button_help, handler(self, self.selectRank))
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_91.png",self)
	if self._args.type == 1 then
		self:selectRank(self.nodes.Button_assist)
	else
		self:selectRank(self.nodes.Button_help)
	end
end

function UIActivityTitleFightRank:update()
	if g_server_time >= ActivityCache.trialData.sinfo.endimte then
		self.nodes.Text_last_time:setString(string.format(g_getStrById(1405), g_getStrById(1841)))
	else
		self.nodes.Text_last_time:setString(string.format(g_getStrById(1405), g_getTimeLoadString(ActivityCache.trialData.sinfo.endimte, 1, true)))
	end
end

function UIActivityTitleFightRank:selectRank(sender)
	if sender == self.nodes.Button_assist then
		if not self.rankreader then
			local reader = activity_pb.MSG_ACTIVITY_TRIAL_RANK_REQ()
			reader.ranktype = self._args.index
			NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_TRIAL_RANK_REQ, reader)
		else
			self:drawRank()
		end
	else
		self:drawReward()
	end
	self:setBtnBright(sender)
end

function UIActivityTitleFightRank:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_ACTIVITY_TRIAL_RANK_RESP and reader.returncode == 0 then
		self.rankreader = reader
		self:drawRank()
	end
end

function UIActivityTitleFightRank:drawReward()
	self.nodes.Panel_reward_show:show()
	self.nodes.Panel_rank_show:hide()
	self.nodes.Image_no_list:hide()
	self:stopAllActions()
	self.nodes.ListView_reawrd:removeAllChildren()
	g_createListViewItem(self, self.nodes.ListView_reawrd, 1, ActivityCache.trialData.rankreward, self.nodes.Panel_get_item, handler(self, self.drawRewardItem), #ActivityCache.trialData.rankreward)
end

function UIActivityTitleFightRank:drawRewardItem(item)
	local Image_rank = g_seekWidgetByName(item, 'Image_rank'):hide()
	local Text_rank = g_seekWidgetByName(item, 'Text_rank')
	Text_rank:setString(string.format(g_getStrById(2149), item.data.rankmax..'%'))
	local ListView_reward = g_seekWidgetByName(item, 'ListView_reward')
	for i,v in ipairs(item.data.award) do
		local Panel_goods = self.nodes.Panel_goods:clone()
		g_showItemTips(Panel_goods, {configid = v.configid, netData = {count = v.count}})
		Panel_goods:addChild(G_ItemAll:icon({configid = v.configid, netData = {count = v.count}}))
		ListView_reward:pushBackCustomItem(Panel_goods)
	end
end

function UIActivityTitleFightRank:drawRank()
	self.nodes.Panel_reward_show:hide()
	self.nodes.Panel_rank_show:show()
	self:stopAllActions()
	self.nodes.ListView_player:removeAllChildren()
	for i,v in ipairs(self.rankreader.ranklist) do
		if v.playerid == g_player.id then
			self.nodes.Panel_player_my.data = v
			break
		end
	end
	self.nodes.Image_no_list:hide()
	if #self.rankreader.ranklist == 0 then
		self.nodes.Image_no_list:show()
	end
	if self.nodes.Panel_player_my.data then
		self:drawRankItem(self.nodes.Panel_player_my)
	else
		local data = {}
		data.lv = g_player.lv
		data.playerid = g_player.id
		data.playername = g_player.name
		data.hurt = 0
		data.value = 0
		data.headid = g_player.configid
		data.headframe = g_player.head_frame
		self.nodes.Panel_player_my.data = data
		self:drawRankItem(self.nodes.Panel_player_my)
	end
	local args = {
		    parentUI = self, -- 父节点
		    listView = self.nodes.ListView_player, -- 列表
		    num = 1, --每行多少列
		    datas = self.rankreader.ranklist, --所有数据
		    item = self.nodes.Panel_player, -- 需要多次创建的控件
		    updateFunc = handler(self,self.drawRankItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		    maxNum = #self.rankreader.ranklist, --最大数据  应该跟datas 长度 一样
		    itemAction = nil, -- 控件效果 有默认的
		    parentLayer = nil, -- 默认参数 可以不传
		    boder = nil, -- 默认参数 可以不传 会自动计算
		    index = nil, -- 默认参数 可以不传 默认从1 开始
		    haveAction = nil, -- 是否要动画
		    showNum = 20 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		}
	g_createListViewItemNew(args)
	-- g_createListViewItem(self, self.nodes.ListView_player, 1, self.rankreader.ranklist, self.nodes.Panel_player, handler(self, self.drawRankItem), #self.rankreader.ranklist)
end

function UIActivityTitleFightRank:drawRankItem(item)
	local Text_rank_player = g_seekWidgetByName(item, 'Text_rank_player')
	local Image_rank_player = g_seekWidgetByName(item, 'Image_rank_player')
	if not item.data.rank then
		Image_rank_player:hide()
		Text_rank_player:setString(g_getStrById(624))
	else
		if item.data.rank <= 3 then
			Text_rank_player:setString('')
			Image_rank_player:show()
			Image_rank_player:loadTexture('number_'..item.data.rank..'.png', 1)
		else
			Image_rank_player:hide()
			Text_rank_player:setString(item.data.rank)
		end
	end
	local Text_name = g_seekWidgetByName(item, 'Text_name')
	if item.data.servernick and item.data.servernick ~= '' then
		Text_name:setString('['..item.data.servernick..']'.. g_name_decode(item.data.playername))
	else
		Text_name:setString(g_name_decode(item.data.playername) )
	end
	local Text_max_num = g_seekWidgetByName(item, 'Text_max_num')
	Text_max_num:setString(item.data.hurt)
	local Text_customs_num = g_seekWidgetByName(item, 'Text_customs_num')
	Text_customs_num:setString(item.data.value)
	local Image_head = g_seekWidgetByName(item, 'Image_head')
	g_setPlayerIcon(self,Image_head, item.data.headid, item.data.headframe, nil, item.data.lv)
	local Text_level = g_seekWidgetByName(item, 'Text_level'):hide()
	self:addTouchEventListenerWithType(Image_head, function()
		g_look_other_player({playerid = item.data.playerid})
	end)
end

function UIActivityTitleFightRank:setBtnBright(sender)
	if sender == self.nodes.Button_assist then
		self.nodes.Button_help:setBright(true)
	 	self.nodes.Button_assist:setBright(false)
		self.nodes.Text_help:setColor(cc.c3b(242,226,176 ))
		self.nodes.Text_assist:setColor(cc.c3b(113,49,11 ))
	else
		self.nodes.Button_assist:setBright(true)
	 	self.nodes.Button_help:setBright(false)
		self.nodes.Text_assist:setColor(cc.c3b(242,226,176 ))
		self.nodes.Text_help:setColor(cc.c3b(113,49,11 ))
	end
end

return UIActivityTitleFightRank