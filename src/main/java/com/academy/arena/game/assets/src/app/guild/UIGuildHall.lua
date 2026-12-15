local UIGuildHall = class("UIGuildHall",UIBase)

function UIGuildHall:onInit()
	self.csbPath = "res/ccs/UIGuildHall.csb"
	self:createNode()
	if GAME_NAME == "xiyou" then
		g_main_home:hide()
	else
		g_main_home_title:hide()
		g_main_home:show()
	end
	self.Button_skill = g_seekWidgetByName(self._root,"Button_skill",handler(self,self.openGuildSkill),nil,1)
	self.Button_hall = g_seekWidgetByName(self._root,"Button_hall",handler(self,self.openMain),nil,1)
	self.Button_back = g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
	-- PushManager.addPush(self.Button_hall,PushManager.checkGuildHaveApplist)
	-- g_setPushPostion(self.Button_hall,-10,-10)
	self.Button_secret = g_seekWidgetByName(self._root,"Button_secret",handler(self,self.guildSecret),nil,1)
	self.Button_donate = g_seekWidgetByName(self._root,"Button_donate",handler(self,self.guildBuild),nil,1)
	g_seekWidgetByName(self._root,"Button_boss")
	self.Button_copy = g_seekWidgetByName(self._root,"Button_copy", handler(self, self.gotoGuilCopy),nil,1)
	-- PushManager.addPush(self.Button_copy, PushManager.checkGuildAdv)
	g_seekWidgetByName(self._root,"Button_war",handler(self,self.openWar),nil,1)
	g_seekWidgetByName(self._root,"Button_shop",handler(self,self.openShop))
	-- self.Image_boss = g_seekWidgetByName(self._root,"Image_boss")
	-- g_seekWidgetByName(self.Image_boss,"Text_lock"):setString(g_getStrById(941))
	self.Button_change_manifesto = g_seekWidgetByName(self._root,"Button_change_manifesto",handler(self,self.manifesto))

	g_seekWidgetByName(self._root,"Button_boss",handler(self,self.openBoss))
	g_seekWidgetByName(self._root,"Button_disport",handler(self,self.openGame))
	self.Image_donate = g_seekWidgetByName(self._root,"Image_donate")
	self.Image_copy = g_seekWidgetByName(self._root,"Image_copy")
	self.Image_hall = g_seekWidgetByName(self._root,"Image_hall")
	self.Image_disport = g_seekWidgetByName(self._root,"Image_disport")
	self.Image_skill = g_seekWidgetByName(self._root,"Image_skill")
	self.Image_war = g_seekWidgetByName(self._root,"Image_war")
	self.Button_red = g_seekWidgetByName(self._root,"Button_red",handler(self,self.gotoRedPack),nil,1)

	-- self.Image_hero = g_seekWidgetByName(self._root,"Image_hero")
	g_seekWidgetByName(self._root,"Text_main_man")
	g_seekWidgetByName(self._root,"Text_main_act")
	self.Text_main_act_num = g_seekWidgetByName(self._root,"Text_main_act_num")
	self.Text_main_man_num = g_seekWidgetByName(self._root,"Text_main_man_num")
	self.Text_main_name = g_seekWidgetByName(self._root,"Text_main_name")
	self.Text_notice = g_seekWidgetByName(self._root,"Text_notice")
	self.Text_guild_lv = g_seekWidgetByName(self._root,"Text_guild_lv")
	
	-- PushManager.addPush(self.Button_red,PushManager.checkGuildRedPack,nil,nil,nil,"UIGuildHall")
	-- PushManager.addPush(self.Image_war,PushManager.checkGuildFightPush,nil,nil,nil,"UIGuildHall")
	-- PushManager.addPush(self.Image_skill,PushManager.checkGuildSkillUp,nil,nil,nil,"UIGuildHall")
	-- PushManager.addPush(self.Image_disport,PushManager.checkFindPikchuPush,nil,nil,nil,"UIGuildHall")
	-- PushManager.addPush(self.Image_donate,GuildCache.haveBuildCount,nil,nil,nil,"UIGuildHall")
	-- PushManager.addPush(self.Image_copy,GuildCache.haveCopyChangeCount,nil,nil,nil,"UIGuildHall")
	-- PushManager.addPush(self.Image_hall,PushManager.checkGuildHaveApplist,nil,nil,nil,"UIGuildHall")
	-- PushManager.checkPushs()
	self.lastTime = os.time()
	self.starttime = g_getAppointTimestamp(0, 0, 0) + g_tab('TAB_GlobleValue', 10328, 'Value')
	self.endtime = g_getAppointTimestamp(0, 0, 0) + g_tab('TAB_GlobleValue', 10329, 'Value')
	self.shopEndTime = g_getAppointTimestamp(0, 0, 0) + g_tab('TAB_GlobleValue',10347,'Value')
	if g_server_time >= self.shopEndTime then
		self.starttime = self.starttime + 24 * 60 * 60
	end
	self.ScrollView_1 = g_seekWidgetByName(self._root,"ScrollView_1",handler(self,self.turnView))
	-- self.ScrollView_1:scrollToPercentBothDirection(cc.p(50,0),0,false)

	g_seekWidgetByName(self._root,"Text_skill")
	g_seekWidgetByName(self._root,"Text_disport")
	g_seekWidgetByName(self._root,"Text_hall")
	g_seekWidgetByName(self._root,"Text_donate")
	g_seekWidgetByName(self._root,"Text_boss")
	g_seekWidgetByName(self._root,"Text_copy")
	g_seekWidgetByName(self._root,"Text_war")
	g_seekWidgetByName(self._root,"Text_shop")
	
	-- self.Panel_gray = g_seekWidgetByName(self._root,"Panel_gray",handler(self,self.hideGray)):hide()
	-- if GameUserDefault.getInteger(g_player.id .."firstEnterGuild") == 0 then
	-- 	self.Panel_gray = g_seekWidgetByName(self._root,"Panel_gray"):show()
	-- 	self.effect = g_playUIeffect(1251)
	-- 	self.effect:setPosition(self._root:getContentSize().width/2,self._root:getContentSize().height/2)
	-- 	self._root:addChild(self.effect)
	-- 	GameUserDefault.setInteger(g_player.id .."firstEnterGuild",1)
	-- end

	-----------------------------------new--------------------new------------------------------
	self.Button_journal = g_seekWidgetByName(self._root,"Button_journal",handler(self,self.openLog))
	self.Text_chairman_name = g_seekWidgetByName(self._root,"Text_chairman_name"):setString(GuildCache.myGuildData.chairmanname)

	print("___+_+_+_+_+_+_+_++++++___________name",GuildCache.myGuildData.chairmanname,GuildCache.myGuildData.authority)

	self.Button_change_guild_name = g_seekWidgetByName(self._root,"Button_change_guild_name",handler(self,self.guildName))
	self.Button_active = g_seekWidgetByName(self._root,"Button_active",handler(self,self.guildActive))
	self.Button_rank = g_seekWidgetByName(self._root,"Button_rank",handler(self,self.openRank))

	if GuildCache.myGuildData.id == 0 then
	else
		if GuildCache.myGuildData.curLevel then  --公会副本红点
			local reader = faction_pb.MSG_FACTION_LEVEL_LIST_REQ() 
			reader.levelid:append(GuildCache.myGuildData.curLevel)
		    NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_LEVEL_LIST_REQ,reader)
		end
		-- NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_LEVEL_LIST_REQ)
		NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_INFO_REQ)
		NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_REQUEST_LIST_REQ)
		NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_MEMBER_REQ)
		
		NetWorkManager.sendMsg(msg_pb.MSGID_GUILDWORLDBOSS_GET_STATUS_REQ)
	end
	-- dump(self._args.isShow)
	-- if self._args.isShow  and self._args.isShow == 0 then
	-- 	self.Button_change_manifesto:hide()
	-- 	self.Button_change_guild_name:hide()
	-- end
	for i,v in ipairs(g_tabSrc("TAB_GuildAuthority")) do
		if v.Authority == GuildCache.myGuildData.authority then
			if v.Name == 0 then
				self.Button_change_manifesto:hide()
				self.Button_change_guild_name:hide()
			end
		end
	end

	self:updateGuildOpen()
	self:updateGuildInfo()

	self:addReddot(self.__cname, self.nodes.Button_hall, -12, -10, GuildCache.reddotHall, 1)
	self:addReddot(self.__cname, self.nodes.Button_copy, -12, -10, GuildCache.reddotCopies, 1)
	self:addReddot(self.__cname, self.nodes.Button_donate, -12, -10, GuildCache.reddotDonate, 1)
	self:addReddot(self.__cname, self.nodes.Button_skill, -12, -10, GuildCache.reddotSkill, 1)
	self:addReddot(self.__cname, self.nodes.Button_active, -12, -10, GuildCache.reddotActive, 1)
	self:addReddot(self.__cname, self.nodes.Button_war, -12, -10, GuildCache.reddotWarMain, 1)
	self:addReddot(self.__cname, self.nodes.Button_red, -12, -10, GuildCache.reddotRedbag, 1)
	self:addReddot(self.__cname, self.nodes.Button_secret, -12, -10, GuildCache.reddotGuildBossFightNum, 1)
	self:showReddot()
end

function UIGuildHall:updateGuildOpen()
	local openData = {
		g_tab('TAB_Source', 4), --建设  Button_donate
		g_tab('TAB_Source', 5), --副本 Button_copy
		g_tab('TAB_Source', 52), --技能 Button_skill
		-- g_tab('TAB_Source', 53), --公会战 Button_war
		g_tab('TAB_Source', 73), --红包  Button_red
		g_tab('TAB_Source', 73) --首领  Button_secret
	}

	local btns = {self.Button_donate,self.Button_copy,self.Button_skill,self.Button_red,self.Button_secret}

	for i,v in ipairs(openData) do
		if btns[i].gray then
			btns[i].gray:removeFromParent()
			btns[i].gray = nil
		end
		if i~= 5 and g_player.lv >= v.NeedPlayerLv then
			-- g_disGray(btns[i])
			btns[i].open = true
		elseif i == 5 and GuildCache.myGuildData.lv >= g_tab('TAB_GlobleValue', 10331, 'Value') then
			btns[i].open = true
		else
			btns[i].gray = btns[i]:clone()
			btns[i].gray:addTo(btns[i])
			btns[i].gray:setAnchorPoint(cc.p(0, 0))
			btns[i].gray:setPosition(cc.p(0, 0))
			g_gray(btns[i].gray)
			self.nodes.Button_war.open = false
			btns[i].needLv = v.NeedPlayerLv
			if i == 5 then
				g_seekWidgetByName(btns[i].gray, 'Text_last_time'):hide()
			end
		end
	end
	self:refBtnWarState()
end

function UIGuildHall:update()
	if g_server_time <= self.starttime then
		self.nodes.Text_last_time:setString(string.format(g_getStrById(1045), g_getTimeLoadString(self.starttime - g_init_zone_time, nil, true)))
	elseif g_server_time <= self.endtime then
		self.nodes.Text_last_time:setString(g_getStrById(823) .. g_getTimeLoadString(self.endtime - g_init_zone_time, nil, true))
	elseif g_server_time <= self.shopEndTime then
		self.nodes.Text_last_time:setString(string.format(g_getStrById(4627), g_getTimeLoadString(self.shopEndTime - g_init_zone_time, nil, true)))
	else
		self.nodes.Text_last_time:setString(string.format(g_getStrById(4627), g_getTimeLoadString(self.starttime + 24 * 60 * 60 - g_init_zone_time, nil, true)))
	end
end

function UIGuildHall:refBtnWarState()
	if self.nodes.Button_war_0 then
		self.nodes.Button_war_0:removeFromParent()
		self.nodes.Button_war_0 = nil
	end

	if GuildCache.myGuildData and GuildCache.myGuildData.lv and GuildCache.myGuildData.lv >= g_tab('TAB_GlobleValue', 10072, 'Value') then
		self.nodes.Button_war.open = true
	else
		self.nodes.Button_war_0 = self.nodes.Button_war:clone()
		self.nodes.Button_war_0:addTo(self.nodes.Button_war)
		self.nodes.Button_war_0:setAnchorPoint(cc.p(0, 0))
		self.nodes.Button_war_0:setPosition(cc.p(0, 0))
		g_gray(self.nodes.Button_war_0)
		self.nodes.Button_war.open = false
	end
end

function UIGuildHall:openRank( )
	g_openDlgWithName("UIGuildRank",nil, 16)
end

function UIGuildHall:gotoRedPack( sender )
	if sender.open == true then
		g_openDlgWithName("UIGuildRed",DlgManager._ui)
	else
		g_openTips(string.format(g_getStrById(7), sender.needLv))
	end
end

function UIGuildHall:manifesto()
	if GuildCache.myGuildData.authority <=1 then
		g_showTipsById(493)
		return 
	end
	if  g_player.vipLv < g_tab("TAB_GlobleValue",10424,"Value") then
		g_openTips(string.format(g_getStrById(3204),g_tab("TAB_GlobleValue",10424,"Value")))
		return
	end
	g_openDlgWithName("UIGuildNotice",nil,{1})
end

function UIGuildHall:guildName()
	if GuildCache.myGuildData.authority <=1 then
		g_showTipsById(493)
		return 
	end
    if  g_player.vipLv < g_tab("TAB_GlobleValue",10424,"Value") then
		g_openTips(string.format(g_getStrById(3204),g_tab("TAB_GlobleValue",10424,"Value")))
		return
	end
	g_openDlgWithName("UIGuildRename")
end

function UIGuildHall:guildActive( ... )
	g_openDlgWithName("UIGuildActive",DlgManager._ui)
end

function UIGuildHall:hideGray()
	if os.time() -self.lastTime < 1.5 then
		return
	end
	if self.effect then
		self.effect:removeFromParent()
		self.effect = nil
		self.Panel_gray:hide()
	end
end

function UIGuildHall:turnView()
	if os.time() -self.lastTime < 1.5 then
		return
	end
	if self.effect then
		self.effect:removeFromParent()
		self.effect = nil
		self.Panel_gray:hide()
	end
end


function UIGuildHall:openGame()
	local needLv = g_tab("TAB_GlobleValue",271,"Value")
	if needLv > GuildCache.myGuildData.lv then
		g_openTips(string.format(g_getStrById(1486),needLv))
		return
	end
	g_openDlgWithName("UIGuildGame")
	-- g_openTips(g_getStrById(941))
end

function UIGuildHall:openLog()
	NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_LOG_REQ)
end

function UIGuildHall:openBoss()
	g_openTips(g_getStrById(941))
end

function UIGuildHall:openShop()
	g_openDlgWithName("UIShopCentre",DlgManager._ui,{2,nil,6})
end

function UIGuildHall:openGuildSkill(sender)
	-- local needLv = g_tab("TAB_GlobleValue",261,"Value")
	-- if needLv > GuildCache.myGuildData.lv then
	-- 	g_openTips(string.format(g_getStrById(1486),needLv))
	-- 	return
	-- end
	if sender.open == true then
		g_openDlgWithName("UIGuildSkill",DlgManager._ui)
	else
		g_openTips(string.format(g_getStrById(7), sender.needLv))
	end
end

function UIGuildHall:updateSkillR()
	self:addReddot(self.__cname, self.nodes.Button_skill, -12, -10, GuildCache.reddotSkill, 1)
end

function UIGuildHall:openWar(sender)
	if sender.open == true then
		if FightCache.battleData[GameConst.FIGHT_TYPE_4002] then
			if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_4002) then
				return
			end
			g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_4002,line_type = 1})
			return
		end	
		g_openDlgWithName("UIGuildWar",DlgManager._ui)
	else
		g_openTips(string.format(g_getStrById(369), g_tab("TAB_GlobleValue",10072,"Value")))
	end
end

function UIGuildHall:gotoGuilCopy(sender)
	if sender.open == true then
		if FightCache.battleData[GameConst.FIGHT_TYPE_4000] then
			if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_4000) then
				return
			end
			local cache = FightCache.battleData[GameConst.FIGHT_TYPE_4000]
			g_openDlgWithNameMore("UILine",DlgManager._ui,{_type = GameConst.FIGHT_TYPE_4000,line_type = 4,leveleid = cache.otherData.guildleveleid})
			return
		end	
		g_openDlgWithName("UIGuildCopies", DlgManager._ui)
	else
		g_openTips(string.format(g_getStrById(7), sender.needLv))
	end
end

function UIGuildHall:guildBuild(sender)
	if sender.open == true then
		g_openDlgWithName("UIGuildBuild")
	else
		g_openTips(string.format(g_getStrById(7), sender.needLv))
	end
end

function UIGuildHall:guildSecret(sender)
	if sender.open == true then
		if FightCache.battleData[GameConst.FIGHT_TYPE_4003] then
			if g_manager:findMore("UILine",GameConst.FIGHT_TYPE_4003) then
				return
			end
			g_openDlgWithNameMore("UILine",DlgManager._ui,{
				line_type = 1,
				_type = GameConst.FIGHT_TYPE_4003,
				rightname = g_getStrById(3758),
			})
			return
		end	
		g_openDlgWithName("UIGuildBoss",DlgManager._ui)
	else
		g_openTips(string.format(g_getStrById(369), g_tab("TAB_GlobleValue",10331,"Value")))
	end
end

function UIGuildHall:openMain()
	g_openDlgWithName("UIGuildMain",DlgManager._ui)
end

function UIGuildHall:onExit()
	if GAME_NAME == "xiyou" then
		g_main_home:show()
	else
		if g_main_home_title then
			g_main_home_title:show()
		end
	end
end

function UIGuildHall:updateGuildInfo()
	if not self.Text_main_name then
		return
	end
	if not GuildCache.myGuildData or not GuildCache.myGuildData.name then
		return
	end
	if not GuildCache.myGuildData.enliven then
		return
	end

	if not GuildCache.myGuildData.lv then
		return
	end	

	if GuildCache.myGuildData.lv == 0 then
		return
	end

	if not GuildCache.myGuildData.chairmanname then
		return
	end

	self.Text_guild_lv:setString("Lv"..GuildCache.myGuildData.lv)
	if FAXINGNAME == 'moya' or FAXINGNAME == "moya2" then
		self.Text_guild_lv:setString(g_getStrById(53)..GuildCache.myGuildData.lv)
	end
	self.Text_main_name:setString(g_name_decode( GuildCache.myGuildData.name))
	self.Text_main_act_num:setString(GuildCache.myGuildData.exp .. "/" ..g_tab("TAB_Guild",GuildCache.myGuildData.lv,"Exp"))
	self.Text_chairman_name:setString(g_name_decode( GuildCache.myGuildData.chairmanname))
	-- g_loadTextureByCode(self.Image_hero,"res/icon/UIGuild/guild_head_icon_".. GuildCache.myGuildData.icon .. ".png")
	if GuildCache.myGuildData.member then
		self.Text_main_man_num:setString(#GuildCache.myGuildData.member .. "/" .. GuildCache.myGuildData.max_member)
	else
		self.Text_main_man_num:setString(GuildCache.myGuildData.curr_member .. "/" .. GuildCache.myGuildData.max_member)
	end
	self.Text_notice:setString(g_decodeURI( GuildCache.myGuildData.notice))
	if GAME_NAME == "xiyou" then
		self.LoadingBar_exp  = g_seekWidgetByName(self._root,"LoadingBar_exp")
		self.LoadingBar_exp:setPercent(GuildCache.myGuildData.exp*100/g_tab("TAB_Guild",GuildCache.myGuildData.lv,"Exp"))
	end

	self:refBtnWarState()
end

function UIGuildHall:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_FACTION_EXIT_RESP then
		if reader.returncode == 0 then
			self:close()
			g_openDlgWithName("UIGuildCreate",DlgManager._ui)
		end
	elseif msgId == msg_pb.MSGID_FACTION_DESTORY_RESP then
		if reader.returncode == 0 then
			self:close()
			g_openDlgWithName("UIGuildCreate",DlgManager._ui)
		end
	elseif msgId == msg_pb.MSGID_PLAYER_UPDATE_RESP then
		self:updateGuildInfo()
	elseif msgId == msg_pb.MSGID_FACTION_CREATE_RESP then
		self:updateGuildInfo()
		self:updateGuildOpen()
	elseif msgId == msg_pb.MSGID_FACTION_INFO_RESP then
		self:updateGuildInfo()
		self:updateGuildOpen()
	elseif msgId == msg_pb.MSGID_FACTION_UPATE_BASE_RESP then
		self:updateGuildOpen()
	elseif msgId == msg_pb.MSGID_FACTION_BUILD_RESP then
		self:updateGuildOpen()
	elseif msgId == msg_pb.MSGID_FACTION_NOTICE_RESP then	
		self.Text_notice:setString(GuildCache.myGuildData.notice)
	elseif msgId == msg_pb.MSGID_FACTION_AUTHORITY_RESP then
		NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_INFO_REQ)
		-- self.Text_chairman_name:setString(GuildCache.myGuildData.chairmanname)
	elseif msgId == msg_pb.MSGID_FACTION_LOG_RESP then
		g_openDlgWithName("UIGuildLog")
	elseif msgId == msg_pb.MSGID_FACTION_REQUEST_LIST_RESP then
		-- self:showReddot()
	elseif msgId == msg_pb.MSGID_FACTION_INFO_RESP then
		for i,v in ipairs(g_tabSrc("TAB_GuildAuthority")) do
			if v.Authority == GuildCache.myGuildData.authority then
				if v.Name == 0 then
					self.Button_change_manifesto:hide()
					self.Button_change_guild_name:hide()
				end
			end
		end
	elseif msgId == msg_pb.MSGID_FACTION_LEVEL_LIST_RESP and reader.returncode == 0 then
		-- self:showReddot() --公会副本红点
	end 
end

return UIGuildHall