local UISupportSkill = class('UISupportSkill', UIBase)

function UISupportSkill:onInit()
	self.csbPath = 'res/ccs/UISupportSkill.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self.Button_reset = g_seekWidgetByName(self._root,"Button_reset",handler(self,self.skillReset))
	self:drawUI(self._args.support)
	g_showItemTips(self.nodes.Image_flower, {configid = self.heartSkill.u_Material[1]})
	g_showItemTips(self.nodes.Image_coin, {configid = self.heartSkill.u_Consume[1][1]})
	self.voiceGroup = {}
	for i,v in ipairs(g_tabSrc('TAB_HeartenVoice')) do
		if v.SceneType == 3 and v.HeartenID == self._args.support.configid then
			table.insert(self.voiceGroup, v)
		end
	end

end

function UISupportSkill:skillReset()
	--
	g_openDlgWithName("UISureAgain",nil,{_type = 1}):setData(string.format(g_getStrById(4264),8002, g_tab("TAB_GlobleValue",10394,"Value") ),function ()
		if ItemCache.getItemCount(8002) < g_tab("TAB_GlobleValue",10013,"Value") then
			return g_showItemNotEnough(8002)
		end	
       	local reader = hearten_pb.MSG_HEARTEN_RESETSKILL_REQ()
		reader.configid = self._args.support.configid
		NetWorkManager.sendMsg(msg_pb.MSGID_HEARTEN_RESETSKILL_REQ, reader)
	end,nil,1)
	
end

function UISupportSkill:getNextskillLv()
	local nextLv = 0
	for i,v in pairs(g_tabSrc('TAB_HeartenLevel')) do
		if v.HeartenID == self._args.support.configid then
			if math.min( self._args.support.skilllv + 1,self.MaxSkillLv) == v.MaxSkillLv then
				nextLv = v.Lv
				break
			end
		end
	end
	return nextLv
end

function UISupportSkill:drawUI(heartten)
	-- printLog(heartten)
	self.heartCfg = nil
	self.heartSkill = nil
	for i,v in pairs(g_tabSrc('TAB_HeartenLevel')) do
		if v.HeartenID == heartten.configid then
			if v.Lv == heartten.lv then 
				self.heartCfg = v
			end
			self.MaxSkillLv = v.MaxSkillLv
		end
	end
	for i,v in ipairs(g_tabSrc('TAB_HeartenSkill')) do
		if v.GroupID == g_tab('TAB_Hearten', heartten.configid, 'Skill') and v.Level == heartten.skilllv then
			self.heartSkill = v
			break
		end
	end
	self.skillCfg = LocalData.skillModel[self.heartSkill.GroupID][self.heartSkill.Level]
	self.nodes.Text_type:setString(self.skillCfg.s_Name)
	self.nodes.Text_now_lv:setString(string.format(g_getStrById(1440), heartten.skilllv))
	if heartten.skilllv <=1 then
		self.Button_reset:hide()
	else
		if self._args.look then
			self.Button_reset:hide()
		else
			self.Button_reset:show()
		end
	end	
	g_loadTextureByCode(self.nodes.Image_head, 'res/icon/Skill/skill_'..self.skillCfg.Icon..'.png',self)
	if self._args.look or self._args.maxsup.skilllv == heartten.skilllv then
		self.nodes.Panel_go:hide()
		self.nodes.Text_max:show()
		self.nodes.Panel_skill_max:show()
		self.nodes.Panel_skill_up:hide()
		self.nodes.Text_skill_des_max:setString(self.skillCfg.s_Describe)
		self.nodes.Text_des:hide()
	else
		self.nodes.Panel_go:show()
		self.nodes.Text_max:hide()
		self.nodes.Panel_skill_max:hide()
		self.nodes.Panel_skill_up:show()
		self.nodes.Text_skill_des_1:setString(self.skillCfg.s_Describe)
		if LocalData.skillModel[self.heartSkill.GroupID][self.heartSkill.Level + 1] then
			self.nodes.Text_skill_des_2:setString(LocalData.skillModel[self.heartSkill.GroupID][self.heartSkill.Level + 1].s_Describe)
		else
			self.nodes.Text_skill_des_2:setString(g_getStrById(1735))
		end
		self:addTouchEventListenerWithType(self.nodes.Button_date, handler(self, self.handlerSkillUp))
		if self.heartCfg.MaxSkillLv == self._args.support.skilllv then
			self.nodes.Text_des:show()
			self.nodes.Text_des:setString(string.format( g_getStrById(4269),self:getNextskillLv()))
			g_gray(self.nodes.Button_date)
		else
			self.nodes.Text_des:hide()
			g_disGray(self.nodes.Button_date)
		end

		g_loadTextureByCode(self.nodes.Image_flower, 'res/icon/Item/item_'..g_tab("TAB_Item", self.heartSkill.u_Material[1], 'Icon')..'.png',self)
		g_seekWidgetByName(self.nodes.Image_flower_bg, 'Text_num'):setString(string.format(g_getStrById(1264), g_getBigNumString(ItemCache.getItemCount(self.heartSkill.u_Material[1])), g_getBigNumString(self.heartSkill.u_Material[2])))
		g_seekWidgetByName(self.nodes.Image_flower_bg, 'Text_num'):setColor(cc.c3b(0,255,5))
		if ItemCache.getItemCount(self.heartSkill.u_Material[1]) < self.heartSkill.u_Material[2] then
			g_seekWidgetByName(self.nodes.Image_flower_bg, 'Text_num'):setColor(g_convertColor('#FF221D'))
		end
		g_loadTextureByCode(self.nodes.Image_coin, 'res/icon/Item/item_'..g_tab("TAB_Item", self.heartSkill.u_Consume[1][1], 'Icon')..'.png',self)
		g_seekWidgetByName(self.nodes.Image_coin_bg, 'Text_num'):setString(string.format(g_getStrById(1264), g_getBigNumString(g_player.gold), g_getBigNumString(self.heartSkill.u_Consume[1][2])))
		g_seekWidgetByName(self.nodes.Image_coin_bg, 'Text_num'):setColor(cc.c3b(0,255,5))
		if ItemCache.getItemCount(self.heartSkill.u_Consume[1][1]) < self.heartSkill.u_Consume[1][2] then
			g_seekWidgetByName(self.nodes.Image_coin_bg, 'Text_num'):setColor(g_convertColor('#FF221D'))
		end
	end
end

function UISupportSkill:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_HEARTEN_UPDATE_RESP and reader.returncode == 0 then

		if reader.hearten.skilllv ~= self._args.support.skilllv then
			AudioUtils.stopEffect()
			AudioUtils.playEffect(self.voiceGroup[math.random(#self.voiceGroup)].s_VoiceId, nil, true)
			self._args.support = reader.hearten
			self:drawUI(self._args.support)
			-- self:showReddot()
		end
	elseif msgid == msg_pb.MSGID_HEARTEN_SKILL_RESP and reader.returncode == 0 then
		g_showTipsById(1759)
	elseif (msgid == msg_pb.MSGID_ITEM_UPDATE_RESP or msgid == msg_pb.MSGID_ITEM_DELETE_RESP) and reader.returncode == 0 then
		g_seekWidgetByName(self.nodes.Image_flower_bg, 'Text_num'):setString(string.format(g_getStrById(1264), g_getBigNumString(ItemCache.getItemCount(self.heartSkill.u_Material[1])), g_getBigNumString(self.heartSkill.u_Material[2])))
		g_seekWidgetByName(self.nodes.Image_flower_bg, 'Text_num'):setColor(cc.c3b(0,255,5))
		if ItemCache.getItemCount(self.heartSkill.u_Material[1]) < self.heartSkill.u_Material[2] then
			g_seekWidgetByName(self.nodes.Image_flower_bg, 'Text_num'):setColor(g_convertColor('#FF221D'))
		end
		g_seekWidgetByName(self.nodes.Image_coin_bg, 'Text_num'):setString(string.format(g_getStrById(1264), g_getBigNumString(g_player.gold), g_getBigNumString(self.heartSkill.u_Consume[1][2])))
		g_seekWidgetByName(self.nodes.Image_coin_bg, 'Text_num'):setColor(cc.c3b(0,255,5))
		if ItemCache.getItemCount(self.heartSkill.u_Consume[1][1]) < self.heartSkill.u_Consume[1][2] then
			g_seekWidgetByName(self.nodes.Image_coin_bg, 'Text_num'):setColor(g_convertColor('#FF221D'))
		end
	end
end

function UISupportSkill:handlerSkillUp()
	if self.heartCfg.MaxSkillLv == self._args.support.skilllv then
		return g_showTipsById(1735)
	end
	if ItemCache.getItemCount(self.heartSkill.u_Material[1]) < self.heartSkill.u_Material[2] then
		return g_openDlgWithName('UIGetAway', nil, {self.heartSkill.u_Material[1]})
	end
	if ItemCache.getItemCount(self.heartSkill.u_Consume[1][1]) < self.heartSkill.u_Consume[1][2] then
		return g_openDlgWithName('UIGetAway', nil, {self.heartSkill.u_Consume[1][1]})
	end
	local reader = hearten_pb.MSG_HEARTEN_SKILL_REQ()
	reader.configid = self._args.support.configid
	NetWorkManager.sendMsg(msg_pb.MSGID_HEARTEN_SKILL_REQ, reader)
end

return UISupportSkill