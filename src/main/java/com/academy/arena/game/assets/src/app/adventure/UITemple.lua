local UITemple = class('UITemple', UIBase)

function UITemple:onInit()
	self.csbPath = 'res/ccs/UITemple.csb'
	self:createNode()
	self:initUI()
	self:showReddot()

	if ArenaCache.myRank <= 10 then
		if GameUserDefault.getString('UIAdventure'..'_'..'Panel_Tran_4'..'4_10'..'_'..g_player.id) == '' then
			GameUserDefault.setString('UIAdventure'..'_'..'Panel_Tran_4'..'4_10'..'_'..g_player.id, 'true')
		end
	elseif ArenaCache.myRank <= 20 then
		if GameUserDefault.getString('UIAdventure'..'_'..'Panel_Tran_4'..'4_20'..'_'..g_player.id) == '' then
			GameUserDefault.setString('UIAdventure'..'_'..'Panel_Tran_4'..'4_20'..'_'..g_player.id, 'true')
		end
	elseif ArenaCache.myRank <= 50 then
		if GameUserDefault.getString('UIAdventure'..'_'..'Panel_Tran_4'..'4_50'..'_'..g_player.id) == '' then
			GameUserDefault.setString('UIAdventure'..'_'..'Panel_Tran_4'..'4_50'..'_'..g_player.id, 'true')
		end
	end
end

function UITemple:initUI()
	self:addTouchEventListenerWithType(self.nodes.Button_back, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_instr, handler(self, self.showRule))
	for i=1,6 do
		self:addTouchEventListenerWithType(self.nodes['Panel_hero_'..i], handler(self, self.showBoss))
	end
	local gettitle = {}
	local templesrc = g_tabSrc('TAB_Temple')
	for i,v in ipairs(templesrc) do
		if not table.indexof(gettitle, v.GetTitle) then
			table.insert(gettitle, v.GetTitle)
			local panel = self.nodes.Panel_133:clone()
			local text = g_seekWidgetByName(panel, 'Text_164')
			g_createRichLabelByCopy(text, string.format(g_getStrById(701), g_tab('TAB_RoleTitle', v.GetTitle, 's_Name'), g_tab('TAB_Temple', i, 'NeedArena')))
			self.nodes.ListView_16:addChild(panel)
		end
	end
	local effect = GameEffect.createEffect(self,4, 116, nil, nil, false, true)
	effect:setPosition(cc.p(self.nodes.Panel_effect_show:getContentSize().width / 2, 0))
	effect:setAnimation(0,"animation",true)
	effect:addTo(self.nodes.Panel_effect_show)
	NetWorkManager.sendMsg(msg_pb.MSGID_TEMPLE_OPEN_REQ)
end

function UITemple:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_TEMPLE_OPEN_RESP and reader.returncode == 0 then
		self.arenarank = reader.arenarank
		self.faildtime = reader.faildtime + g_init_zone_time
		print('reader.faildtime', reader.faildtime)
		print('reader.faildtime', reader.faildtime)
		print('reader.faildtime', reader.faildtime)
		self.bosslist = reader.bosslist
		self:drawBoss()
	elseif msgid == msg_pb.MSGID_TEMPLE_CHALLENGE_RESP and reader.returncode == 0 then
		NetWorkManager.sendMsg(msg_pb.MSGID_TEMPLE_OPEN_REQ)
	elseif msgid == msg_pb.MSGID_TEMPLE_BOSSINFO_RESP and reader.returncode == 0 then
		for i,v in ipairs(self.bosslist) do
			if v.pos == reader.bossdata.pos then
				self.bosslist[i] = reader.bossdata
				break
			end
		end
		self:drawBoss()
	end
end

function UITemple:drawBoss()
	for i,v in ipairs(self.bosslist) do
		-- print(i, v)
		local boss = self.nodes['Panel_hero_'..v.pos]
		boss.pos = v.pos
		local Panel_hero_hold = g_seekWidgetByName(boss, 'Panel_hero_hold')
		local Text_hero_lv = g_seekWidgetByName(boss, 'Text_hero_lv')
		local Image_titles = g_seekWidgetByName(boss, 'Image_titles')
		local temple = g_tab('TAB_Temple', v.pos)
		if v.info.id > 0 and v.info.configid and v.info.configid > 0 then
			if v.info.id == g_player.id then
				Text_hero_lv:setColor(cc.c3b(27,244,54))
			else
				Text_hero_lv:setColor(cc.c3b(247,220,65))
			end
			Text_hero_lv:setString(g_name_decode( v.info.name))
			Panel_hero_hold:removeAllChildren()
			printLog(v)
			g_loadTextureByCode(Image_titles,"res/icon/Honor/honor_".. g_tab('TAB_RoleTitle', temple.GetTitle, 'TitlesIcon') ..".png",self)
			local effect = GameEffect.createEffect(self,0, g_Modelid(v.info.configid), nil, nil, false, true)
			effect:setScale(0.4)
			effect:setPosition(cc.p(Panel_hero_hold:getContentSize().width / 2, 0))
			effect:setAnimation(0,"holdon",true)
			effect:addTo(Panel_hero_hold)
		else
			Text_hero_lv:setString(g_name_decode(temple.s_Name))
			Text_hero_lv:setColor(cc.c3b(242,242,242))
			Panel_hero_hold:removeAllChildren()
			g_loadTextureByCode(Image_titles,"res/icon/Honor/honor_".. g_tab('TAB_RoleTitle', temple.GetTitle, 'TitlesIcon') ..".png",self)
			local effect = GameEffect.createEffect(self,0, temple.u_Show[1][1], nil, nil, false, true)
			effect:setScale(0.4)
			effect:setPosition(cc.p(Panel_hero_hold:getContentSize().width / 2, 0))
			effect:setAnimation(0,"holdon",true)
			effect:addTo(Panel_hero_hold)
		end
	end
end

function UITemple:showRule()
	g_openDlgWithName("UIRule",nil,{16})
end

function UITemple:showBoss(sender)
	self.bosspos = sender.pos
	for i,v in ipairs(self.bosslist) do
		if v.pos == self.bosspos then
			g_openDlgWithName('UITempleBoss', DlgManager._ui, {list = self.bosslist, boss = v, arenarank = self.arenarank, faildtime = self.faildtime})
			return
		end
	end
end

return UITemple