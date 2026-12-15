--对阵列表
local UIGuildWarList = class('UIGuildWarList', UIBase)

function UIGuildWarList:onInit()
	self.csbPath = 'res/ccs/UIGuildWarList.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_70.png",self)
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_tips, handler(self, self.showtips))
	NetWorkManager.sendMsg(msg_pb.MSGID_FACTIONWAR_GETFIGHTLIST_REQ)
end

function UIGuildWarList:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_FACTIONWAR_GETFIGHTLIST_RESP and reader.returncode == 0 then
		self.reader = reader
		for i,v in ipairs(reader.fightlist) do
			if v.factionid[1] == GuildCache.myGuildData.id or v.factionid[2] == GuildCache.myGuildData.id then
				self.nodes.Panel_myguild_show.data = v
				self:drawItem(self.nodes.Panel_myguild_show)
				table.remove(reader.fightlist, i)
				break
			end
		end
		if #reader.fightlist > 0 then
			self.nodes.Image_no_list:hide()
		end
		g_createListViewItem(self, self.nodes.ListView_other_fight, 1, reader.fightlist, self.nodes.Panel_guild_show, handler(self, self.drawItem), #reader.fightlist)
	end
end

function UIGuildWarList:drawItem(item)
	printLog(item.data)
	local Text_guild_name = g_seekWidgetByName(item, 'Text_guild_name')
	Text_guild_name:setString(item.data.factionname[1])
	local Text_sever = g_seekWidgetByName(item, 'Text_sever')
	Text_sever:setString(item.data.servertitle[1])
	local Text_sever_rank = g_seekWidgetByName(item, 'Text_sever_rank')
	Text_sever_rank:setString(string.format(g_getStrById(1165), item.data.rank[1]))
	local Image_win_1 = g_seekWidgetByName(item, 'Image_win_1')
	local Text_otherguild_name = g_seekWidgetByName(item, 'Text_otherguild_name')
	Text_otherguild_name:setString(item.data.factionname[2])
	local Text_sever_other = g_seekWidgetByName(item, 'Text_sever_other')
	Text_sever_other:setString(item.data.servertitle[2])
	local Text_othersever_rank = g_seekWidgetByName(item, 'Text_othersever_rank')
	Text_othersever_rank:setString(string.format(g_getStrById(1165), item.data.rank[2]))
	local Image_win_2 = g_seekWidgetByName(item, 'Image_win_2')
	local Text_over = g_seekWidgetByName(item, 'Text_over')
	local Text_no_player = g_seekWidgetByName(item, 'Text_no_player'):hide()
	if item.data.factionid and #item.data.factionid > 1 then
		if item.data.winid == item.data.factionid[1] then
			Text_over:show()
			Image_win_1:show()
			Image_win_2:hide()
		elseif item.data.winid == item.data.factionid[2] then
			Text_over:show()
			Image_win_1:hide()
			Image_win_2:show()
		else
			Text_over:hide()
			Image_win_1:hide()
			Image_win_2:hide()
		end
	else
		Text_no_player:show()
		Text_sever_other:hide()
		Text_othersever_rank:hide()
		Text_otherguild_name:hide()
		Text_over:hide()
		Image_win_1:hide()
		Image_win_2:hide()
	end
end

function UIGuildWarList:showtips()
	g_openDlgWithName("UIRule",nil,{26})
end

return UIGuildWarList