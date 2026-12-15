local UIGuildBossRank = class("UIGuildBossRank", UIBase)

function UIGuildBossRank:onInit()
	self.csbPath = 'res/ccs/UIGuildBossRank.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_all, handler(self, self.clickTouch))
	self:addTouchEventListenerWithType(self.nodes.Button_self, handler(self, self.clickTouch))
	self:clickTouch(self.nodes.Button_all)
end

function UIGuildBossRank:clickTouch(sender)
	for i,v in ipairs({self.nodes.Button_all, self.nodes.Button_self}) do
		if v == sender then
			v:setBright(false)
			v:getChildren()[1]:setColor(cc.c3b(113,49,11 ))
		else
			v:setBright(true)
			v:getChildren()[1]:setColor(cc.c3b(242,226,176))
		end
	end
	if sender == self.nodes.Button_all then
		self.pageindex = 1
		NetWorkManager.sendMsg(msg_pb.MSGID_GUILDWORLDBOSS_GUILD_LIST_REQ)
	else
		self.pageindex = 2
		NetWorkManager.sendMsg(msg_pb.MSGID_GUILDWORLDBOSS_GUILD_RANK_LIST_REQ)
	end
end

function UIGuildBossRank:drawUI(list, datas)
	list:stopAllActions()
	list:removeAllChildren()
	if #datas > 0 then
		self.nodes.Image_no_list:hide()
	else
		self.nodes.Image_no_list:show()
	end
	table.sort(datas, function(a, b)	
		if a.total_damage ~= b.total_damage then
			return a.total_damage > b.total_damage
		end
	end)
	local args = {
	    parentUI = self, -- 父节点
	    listView = list, -- 列表
	    num = 1, --每行多少列
	    datas = datas, --所有数据
	    item = self.nodes.Panel_ranks, -- 需要多次创建的控件
	    updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #datas, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = #datas -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)

	local mylog
	local index
	for i,v in ipairs(datas) do
		if v.id == GuildCache.myGuildData.id then
			mylog = v
			index = i
			break
		end
	end
	if mylog then
		if index <= 3 then
			self.nodes.Text_my_rank:setString('')
			self.nodes.Image_my_rank:show()
			self.nodes.Image_my_rank:loadTexture('number_'..(index)..'.png', 1)
		else
			self.nodes.Text_my_rank:setString(string.format(g_getStrById(1293), index))
			self.nodes.Image_my_rank:hide()
		end
	else
		self.nodes.Text_my_rank:setString(g_getStrById(624))
		self.nodes.Image_my_rank:hide()
	end
	self.nodes.Text_name:setString(GuildCache.myGuildData.name)
	g_seekWidgetByName(self.nodes.Panel_self_guild, 'Text_clear'):setString(string.format(g_getStrById(1280), GuildCache.wboosinfo.guild_total_damage))
end

function UIGuildBossRank:updateItem(item)
	local Image_num = g_seekWidgetByName(item, 'Image_num')
	local Text_rank = g_seekWidgetByName(item, 'Text_rank')
	if item.index <= 3 then
		Text_rank:setString('')
		Image_num:loadTexture('number_'..(item.index)..'.png', 1)
	else
		Text_rank:setString(item.index)
		Image_num:hide()
	end
	print('item.data.id', item.data.id)
	local Text_guild_name = g_seekWidgetByName(item, 'Text_guild_name')
	if self.pageindex == 1 then
		Text_guild_name:setString(string.format('[%s]', item.data.srvinfo.title)..g_name_decode( item.data.name))
	else
		Text_guild_name:setString(g_name_decode( item.data.name))
	end
	local Text_clear = g_seekWidgetByName(item, 'Text_clear')
	Text_clear:setString(string.format(g_getStrById(1280), item.data.total_damage))
end

function UIGuildBossRank:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_GUILDWORLDBOSS_GUILD_LIST_RESP and reader.returncode == 0 then
		self:drawUI(self.nodes.ListView_rank, reader.list)
	elseif msgid == msg_pb.MSGID_GUILDWORLDBOSS_GUILD_RANK_LIST_RESP and reader.returncode == 0 then
		self:drawUI(self.nodes.ListView_rank, reader.list)
	end
end

return UIGuildBossRank