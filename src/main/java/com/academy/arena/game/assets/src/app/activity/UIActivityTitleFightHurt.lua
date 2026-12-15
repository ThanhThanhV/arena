local UIActivityTitleFightHurt = class('UIActivityTitleFightHurt', UIBase)

function UIActivityTitleFightHurt:onInit()
	self.csbPath = 'res/ccs/UIActivityTitleFightHurt.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self.nodes.Panel_player_my.me = true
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
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_91.png",self)
	local reader = activity_pb.MSG_ACTIVITY_TRIAL_RANK_REQ()
	reader.ranktype = self._args.index
	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_TRIAL_RANK_REQ, reader)
end

function UIActivityTitleFightHurt:update()
	if g_server_time >= ActivityCache.trialData.sinfo.endimte then
		self.nodes.Text_last_time:setString(string.format(g_getStrById(1405), g_getStrById(1841)))
	else
		self.nodes.Text_last_time:setString(string.format(g_getStrById(1405), g_getTimeLoadString(ActivityCache.trialData.sinfo.endimte, 1, true)))
	end
end

function UIActivityTitleFightHurt:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_ACTIVITY_TRIAL_RANK_RESP and reader.returncode == 0 then
		for i,v in ipairs(reader.ranklist) do
			if v.playerid == g_player.id then
				self.nodes.Panel_player_my.data = v
				self:drawRankItem(self.nodes.Panel_player_my)
				break
			end
		end
		if #reader.ranklist > 0 then
			self.nodes.Image_no_list:hide()
			local args = {
			    parentUI = self, -- 父节点
			    listView = self.nodes.ListView_reward, -- 列表
			    num = 1, --每行多少列
			    datas = reader.ranklist, --所有数据
			    item = self.nodes.Panel_player, -- 需要多次创建的控件
			    updateFunc = handler(self,self.drawRankItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
			    maxNum = #reader.ranklist, --最大数据  应该跟datas 长度 一样
			    itemAction = nil, -- 控件效果 有默认的
			    parentLayer = nil, -- 默认参数 可以不传
			    boder = nil, -- 默认参数 可以不传 会自动计算
			    index = nil, -- 默认参数 可以不传 默认从1 开始
			    haveAction = nil, -- 是否要动画
			    showNum = 20 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
			}
			g_createListViewItemNew(args)
			-- g_createListViewItem(self, self.nodes.ListView_reward, 1, reader.ranklist, self.nodes.Panel_player, handler(self, self.drawRankItem), #reader.ranklist)
		else
			self.nodes.Image_no_list:show()
		end
	end
end

function UIActivityTitleFightHurt:drawRankItem(item)
	local Text_player_name = g_seekWidgetByName(item, 'Text_player_name')
	if item.data.servernick and item.data.servernick ~= '' then
		Text_player_name:setString('['..item.data.servernick..']'..g_name_decode( item.data.playername))
	else
		Text_player_name:setString(g_name_decode(item.data.playername))
	end
	local Text_rank_player = g_seekWidgetByName(item, 'Text_rank_player')
	local Image_rank_player = g_seekWidgetByName(item, 'Image_rank_player')
	local Button_replay = g_seekWidgetByName(item, 'Button_replay', handler(self, self.btnreplay))
	Button_replay.data = item.data
	local Button_data = g_seekWidgetByName(item, 'Button_data', handler(self, self.btndata))
	Button_data.data = item.data
	if item.me then
		Button_replay:hide()
		Button_data:hide()
		if item.data.rank then
			if item.data.rank <= 3 then
				Text_rank_player:setString('')
				Image_rank_player:loadTexture('number_'..item.data.rank..'.png', 1)
				Image_rank_player:show()
			else
				Image_rank_player:hide()
				Text_rank_player:setString(item.data.rank)
			end
		else
			Image_rank_player:hide()
			Text_rank_player:setString(g_getStrById(624))
		end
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
	local Image_head = g_seekWidgetByName(item, 'Image_head')
	g_setPlayerIcon(self,Image_head, item.data.headid, item.data.headframe, nil, item.data.lv)
	local Text_level = g_seekWidgetByName(item, 'Text_level'):hide()
	local Text_hurt_num = g_seekWidgetByName(item, 'Text_hurt_num')
	Text_hurt_num:setString(item.data.hurt)
	local Text_integral_num = g_seekWidgetByName(item, 'Text_integral_num')
	Text_integral_num:setString(item.data.value)
	self:addTouchEventListenerWithType(Image_head, function()
		g_look_other_player({playerid = item.data.playerid})
	end)
end

function UIActivityTitleFightHurt:btndata(sender)
	local bossname = ''
	for i,v in ipairs(sender.data.note) do
		if v.position >= 10 then
			bossname = g_tab('TAB_Monster', v.configid, 's_Name')
			break
		end
	end
	g_openDlgWithName("UIFightData", nil, {
		notes = sender.data.note,
		battleid = sender.data.battleid,
		crossmsg = true,
		leftName = sender.data.playername,
		instance = sender.data.instance,
		rightName = bossname,
		result = 1
	})
end

function UIActivityTitleFightHurt:btnreplay(sender)
	g_fightVideo({battleid = sender.data.battleid, instance = sender.data.instance})
end

return UIActivityTitleFightHurt