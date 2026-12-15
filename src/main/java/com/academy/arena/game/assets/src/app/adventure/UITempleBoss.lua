local UITempleBoss = class('UITempleBoss', UIBase)

function UITempleBoss:onInit()
	self.csbPath = 'res/ccs/UITempleBoss.csb'
	self:createNode()
	
	self:addTouchEventListenerWithType(self.nodes.Button_tips, handler(self, self.showRecord))
	self:addTouchEventListenerWithType(self.nodes.CheckBox_one, handler(self, self.checkboxTouch))
	self:addTouchEventListenerWithType(self.nodes.CheckBox_five, handler(self, self.checkboxTouch))
	self:addTouchEventListenerWithType(self.nodes.CheckBox_ten, handler(self, self.checkboxTouch))
	self:addTouchEventListenerWithType(self.nodes.Button_challenge, handler(self, self.challengeBoss))
	self:addTouchEventListenerWithType(self.nodes.Button_goto, handler(self, self.gotoArena))
	self:addTouchEventListenerWithType(self.nodes.Button_back, handler(self, self.close))

	self.checkstate = {true, false, false}
	self.checkcount = {1, 10, 50}
	self:hide()

	local reader = temple_pb.MSG_TEMPLE_BOSSINFO_REQ()
	reader.pos = self._args.boss.pos
	NetWorkManager.sendMsg(msg_pb.MSGID_TEMPLE_BOSSINFO_REQ,reader)
end

function UITempleBoss:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_TEMPLE_BOSSINFO_RESP and reader.returncode == 0 then
		self.bossinfo = reader.bossdata
		local temple = g_tab('TAB_Temple', reader.pos)
		if self.bossinfo.info.id == 0 then
			self.bossinfo.info.lv = 1
			self.bossinfo.info.name = temple.s_DefName
			self.bossinfo.info.titleid = temple.GetTitle
		end
		self.tempconfigid = temple.u_Show[1][1]
		self:show()
		self:drawUI()
	end
end

function UITempleBoss:drawUI()
	local temple = g_tab('TAB_Temple', self._args.boss.pos)
	local effect = GameEffect.createEffect(self,0, g_Modelid(self.tempconfigid), nil, nil, false, true)
	effect:setScale(0.5)
	effect:setPosition(cc.p(self.nodes.Panel_hero:getContentSize().width / 2, 0))
	effect:setAnimation(0,"holdon",true)
	effect:addTo(self.nodes.Panel_hero)
	g_loadTextureByCode(self.nodes.Image_7,"res/icon/Honor/honor_".. g_tab('TAB_RoleTitle', temple.GetTitle, 'TitlesIcon') ..".png",self)
	if self.bossinfo.info.id == 0 then
		self.nodes.Text_now_have:hide()
		self.nodes.Panel_player:hide()
		g_createRichLabelByCopy(self.nodes.Text_boss_name, string.format(g_getStrById(706), self.bossinfo.evolutioncount))
	else
		self.nodes.Text_now_have:show()
		self.nodes.Panel_player:show()
		if GAME_NAME == "xiyou" then
			g_setPlayerIcon(self,self.nodes.Image_player_hero, self.bossinfo.info.headid, self.bossinfo.info.headframe,nil,nil,nil,true)
		else
			g_setPlayerIcon(self,self.nodes.Image_player_hero, self.bossinfo.info.headid, self.bossinfo.info.headframe)
		end

		if self.haveNoAllRes then
	        return
	    end

		self.nodes.Text_player_lv:setString(self.bossinfo.info.lv)
		self.nodes.Text_player_lv:setZOrder(1)
		g_seekWidgetByName(self.nodes.Panel_player, 'Text_player_name'):setString(self.bossinfo.info.name)
		g_createRichLabelByCopy(self.nodes.Text_boss_name, string.format(g_getStrById(706), self.bossinfo.evolutioncount))
		self:addTouchEventListenerWithType(self.nodes.Image_player_hero, handler(self, self.openInfo))
	end
	for i,v in ipairs(temple.u_Show[2]) do
		local skill = self.nodes.Panel_skill:clone()
		local icon = g_seekWidgetByName(skill, 'Image_star_skill_icon')
		local lv = g_seekWidgetByName(skill, 'Text_star_skill_lv')
		local skillData = g_tab("TAB_Skill", v)
		g_loadTextureByCode(icon,"res/icon/Skill/skill_".. skillData.Icon ..".png",self)
		if self.haveNoAllRes then
	        return
	    end

		lv:setString(skillData.Level)
		skill.id = v
		skill.lv = skillData.Level
		self:addTouchEventListenerWithType(skill, handler(self, self.skillInfo))
		self.nodes.ListView_initiative_skill:addChild(skill)
	end
	for i,v in ipairs(temple.u_Show[3]) do
		local skill = self.nodes.Panel_skill:clone()
		local icon = g_seekWidgetByName(skill, 'Image_star_skill_icon')
		local Text_star_skill_lv = g_seekWidgetByName(skill, 'Text_star_skill_lv')
		local skillinfo = g_tab("TAB_Skill", v)
		g_loadTextureByCode(icon,"res/icon/Skill/skill_".. g_tab("TAB_Skill", v, 'Icon') ..".png",self)
		if self.haveNoAllRes then
	        return
	    end

		Text_star_skill_lv:setString(skillinfo.Level)
		skill.id = v
		skill.lv = skillinfo.Level
		self:addTouchEventListenerWithType(skill, handler(self, self.skillInfo))
		self.nodes.ListView_passivity_skill:addChild(skill)
	end
	local roletitle = g_tab("TAB_RoleTitle", temple.GetTitle)
	self.nodes.ListView_att_add:removeAllChildren()
	g_createListViewItem(self, self.nodes.ListView_att_add, 2, roletitle.u_AddAttribute, self.nodes.Panel_titles_att, handler(self, self.drawItem), #roletitle.u_AddAttribute)
	self.nodes.Text_one:setString(string.format(g_getStrById(710), self.checkcount[1]))
	self.nodes.Text_five:setString(string.format(g_getStrById(710), self.checkcount[2]))
	self.nodes.Text_ten:setString(string.format(g_getStrById(710), self.checkcount[3]))
	if #roletitle.u_AddAttribute > 0 then
		self.nodes.Text_no:hide()
	else
		self.nodes.Text_noL:show()
	end
	if g_player.id == self.bossinfo.info.id then
		self.nodes.Button_challenge:hide()
		self.nodes.Text_occupation:show()
		if GAME_NAME == "xiyou" then
			self.nodes.Text_notice:hide()
		end
	else
		self.nodes.Button_challenge:show()
		self.nodes.Text_occupation:hide()
		if GAME_NAME == "xiyou" then
			self.nodes.Text_notice:show()
		end
	end
	self.nodes.Text_notice:setString(string.format(g_getStrById(713), temple.NeedArena, self._args.arenarank))
end

function UITempleBoss:openInfo()
	g_look_other_player({playerid = self.bossinfo.info.id})
end

function UITempleBoss:skillInfo(sender)
	g_openDlgWithName("UITipsSkill",DlgManager._border,{sender.id,sender.lv})
end

function UITempleBoss:drawItem(title)
	local icon = g_seekWidgetByName(title, 'Image_rank_num')
	local num = g_seekWidgetByName(title, 'Text_player_name')
	g_loadTextureByCode(icon,"res/icon/UIAttribute/attribute_".. g_tab("TAB_Attribute",title.data[1],"Icon") ..".png",self)
	if self.haveNoAllRes then
		return
	end
	num:setString(g_tab('TAB_Attribute', title.data[1], 's_Describe')..'+'..(title.data[2] / 100)..'%')
end

function UITempleBoss:showRecord()
	g_openDlgWithName('UITempleRecords', nil, self.bossinfo.loglist)
end

function UITempleBoss:challengeBoss()
	local temple = g_tab('TAB_Temple', self.bossinfo.pos)
	if self._args.arenarank > temple.NeedArena then
		return g_openTips(string.format(g_getStrById(915), temple.NeedArena))
	end
	if self._args.faildtime + g_init_zone_time + temple.CdTime > g_server_time then
		return g_openTips(string.format(g_getStrById(719), g_getTimeLoadString(self._args.faildtime + temple.CdTime)))
	end
	if not self:checkboxCount() then
		return g_showTipsById(923)
	end
	local ishastitle = false
	for i,v in ipairs(self._args.list) do
		if v.info.id == g_player.id then
			ishastitle = true
			break
		end
	end
	if ishastitle then
		g_openDlgWithName('UISureAgain'):setData(g_getStrById(720), function()
			g_openDlgWithNameMore("UILine",DlgManager._ui,{
				_type = GameConst.FIGHT_TYPE_3003, 
				line_type = 1, 
				args = {
					pos = self.bossinfo.pos,  
					count = self:checkboxCount(), 
					rightname = self.bossinfo.info.name, 
					bosslv = math.floor((self.bossinfo.evolutioncount + self:checkboxCount()) * 0.5 + g_tab("TAB_GlobleValue", 10186, 'Value'))
				}
			})
			self:close()
		end, nil, 1)
	else
		g_openDlgWithNameMore("UILine",DlgManager._ui,{
			_type = GameConst.FIGHT_TYPE_3003, 
			line_type = 1, 
			args = {
				pos = self.bossinfo.pos,  
				count = self:checkboxCount(), 
				rightname = self.bossinfo.info.name,
				bosslv = math.floor((self.bossinfo.evolutioncount + self:checkboxCount()) * 0.5 + g_tab("TAB_GlobleValue", 10186, 'Value'))
			}
		})
		self:close()
	end
end

function UITempleBoss:gotoArena()
	g_openDlgWithName("UIArena", DlgManager._ui)
	self:close()
end

function UITempleBoss:checkboxTouch(sender)
	local checkbox = {self.nodes.CheckBox_one, self.nodes.CheckBox_five, self.nodes.CheckBox_ten}
	for i,v in ipairs(checkbox) do
		if sender ~= v then
			v:setSelected(false)
			self.checkstate[i] = false
		else
			if self.checkstate[i] == true then
				self.checkstate[i] = false
			else
				self.checkstate[i] = true
			end
		end
	end
end

function UITempleBoss:checkboxCount()
	for i,v in ipairs(self.checkstate) do
		if v == true then
			return self.checkcount[i]
		end
	end
end

return UITempleBoss