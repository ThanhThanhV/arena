--据点防守记录
local UIGuildWarDef = class('UIGuildWarDef', UIBase)

function UIGuildWarDef:onInit()
	self.csbPath = 'res/ccs/UIGuildWarDef.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_71.png",self)
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self.nodes.BitmapFontLabel_num:setString(self._args.hold.power)
	local ListView_hero = g_seekWidgetByName(self.nodes.Panel_listrecord, 'ListView_hero')
	ListView_hero:removeAllChildren()
	for i,v in ipairs(self._args.hold.heros) do
		print(i,v)
		local Panel_hero = self.nodes.Panel_hero:clone()
		Panel_hero:addChild(G_ItemAll:icon({configid = v.configid, netData = v}))
		ListView_hero:addChild(Panel_hero)
	end
	if self._args.hold.reliefer and self._args.hold.reliefer.configid > 0 then
		local v = self._args.hold.reliefer
		local Panel_hero = self.nodes.Panel_hero:clone()
		Panel_hero:addChild(G_ItemAll:icon({configid = v.configid, netData = v, reliefer = true}))
		ListView_hero:addChild(Panel_hero)
	end
	local reader = factionwar_pb.MSG_FACTIONWAR_LOG_REQ()
	reader.id = self._args.hold.id
	reader.serverid = self._args.tserverid
	reader.factionid = self._args.tfactionid
	NetWorkManager.sendMsg(msg_pb.MSGID_FACTIONWAR_LOG_REQ, reader)
end

function UIGuildWarDef:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_FACTIONWAR_LOG_RESP and reader.returncode == 0 then
		if #reader.loglist > 0 then
			self.nodes.Image_no_list:hide()
			table.sort(reader.loglist, function(a, b)
				if a.createtime ~= b.createtime then
					return a.createtime >= b.createtime
				end
			end)
			g_createListViewItem(self, self.nodes.ListView_video, 1, reader.loglist, self.nodes.Panel_videolist, handler(self, self.drawItem), #reader.loglist)
		else
			self.nodes.Image_no_list:show()
		end
	end
end

function UIGuildWarDef:drawItem(item)
	local Text_challenger = g_seekWidgetByName(item, 'Text_challenger')
	Text_challenger:setString(string.format(g_getStrById(1222), item.data.name))
	local Text_date = g_seekWidgetByName(item, 'Text_date')
	local timeDa = os.date("*t",item.data.createtime)
	local timeStr = string.format("%d-%d-%0d %0d:%02d:%02d",timeDa.year,timeDa.month,timeDa.day,timeDa.hour,timeDa.min,timeDa.sec)
	Text_date:setString(timeStr)
	local Text_power = g_seekWidgetByName(item, 'Text_power')
	Text_power:setString(string.format(g_getStrById(1223), item.data.power))
	local Text_formation = g_seekWidgetByName(item, 'Text_formation')
	Text_formation:setString(g_tab('TAB_Arrangment', item.data.formationid, 's_Name')..'Lv.1')
	local Text_difficulty = g_seekWidgetByName(item, 'Text_difficulty')
	local Result = g_getStrById(1226)
	if item.data.result == 1 then
		Result = g_getStrById(1225)
	end
	local Difficulty = g_getStrById(1227)
	if item.data.difficulty == 2 then
		Difficulty = g_getStrById(1228)
	elseif item.data.difficulty == 3 then
		Difficulty = g_getStrById(1229)
	end
	Text_difficulty:setString(string.format(g_getStrById(2365), Result, Difficulty))
	local Button_video = g_seekWidgetByName(item, 'Button_video')
	Button_video.battleid = item.data.battleid
	Button_video.instance = item.data.instance
	self:addTouchEventListenerWithType(Button_video, handler(self, self.playvideo))
	local ListView_hero = g_seekWidgetByName(item, 'ListView_hero')
	ListView_hero:removeAllChildren()
	for i,v in ipairs(item.data.heros) do
		local Panel_hero = self.nodes.Panel_hero:clone()
		Panel_hero:addChild(G_ItemAll:icon({configid = v.configid, netData = v}))
		ListView_hero:addChild(Panel_hero)
	end
	if item.data.reliefer and item.data.reliefer.configid > 0 then
		local Panel_hero = self.nodes.Panel_hero:clone()
		Panel_hero:addChild(G_ItemAll:icon({configid = item.data.reliefer.configid, netData = item.data.reliefer, reliefer = true}))
		ListView_hero:addChild(Panel_hero)
	end
end

function UIGuildWarDef:playvideo(sender)
	-- g_fightVideo(sender.battleid)
	local reader = player_pb.MSG_PLAYER_PLAY_BACK_REQ()
	reader.battleid = sender.battleid
	reader.instance = sender.instance
	NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_PLAY_BACK_REQ,reader)    
end

return UIGuildWarDef