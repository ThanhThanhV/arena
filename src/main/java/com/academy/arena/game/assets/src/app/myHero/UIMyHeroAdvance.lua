local UIMyHeroAdvance = class("UIMyHeroAdvance",UIBase)

function UIMyHeroAdvance:onInit()
	self.csbPath = "res/ccs/UIMyHeroAdvance.csb"
	self:createNode()
	self.heroData = self._args.heroData
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))
	g_seekWidgetByName(self._root,"Button_advance",handler(self,self.advance))
	g_seekWidgetByName(self._root,"Text_title")
	g_seekWidgetByName(self._root,"Text_advance")
	g_seekWidgetByName(self._root,"Text_lock_skill")
	self.Text_no_lock = g_seekWidgetByName(self._root,"Text_no_lock")
	g_loadTextureByCode(self.nodes.Image_3,"res/icon/UITitle/title_1.png",self)
	self.Panel_lock_skill = g_seekWidgetByName(self._root,"Panel_lock_skill"):hide()
	self.Text_coin_num = g_seekWidgetByName(self._root,"Text_coin_num")
	self.Text_item_num = g_seekWidgetByName(self._root,"Text_item_num")
	self.Panel_att = g_seekWidgetByName(self._root,"Panel_attribute")
	self.Text_coin_num:setString(0)
	self.Text_item_num:setString(0)
	self.ListView_att = g_seekWidgetByName(self._root,"ListView_att")
	self.Text_lv_now = g_seekWidgetByName(self._root,"Text_lv_now")
	self.Text_next = g_seekWidgetByName(self._root,"Text_next")

	local reader = hero_pb.MSG_HERO_PREBREAK_REQ()
	reader.heroid = self.heroData.id	
	NetWorkManager.sendMsg(msg_pb.MSGID_HERO_PREBREAK_REQ,reader)

end

function UIMyHeroAdvance:closeUI( ... )
	self.ListView_att:removeAllItems()
	self:close()
end

function UIMyHeroAdvance:updateNextInfo()
	local breakId = g_tab("TAB_Hero",self.heroData.configid,"BreakID")
	local data = {}
	data.id = 999
	data._now = LocalData.getHeroBreakInfo(breakId,self.heroData.breaklv).MaxLevel
	data._next = LocalData.getHeroBreakInfo(breakId,self.heroData.breaklv+1).MaxLevel
	if data._next == 999 then
		data._next = LocalData.starModel[self.heroData.configid][self.heroData.star].Level
	end
	dump(data._next)
	if GAME_NAME == "xiyou" then
		self.Text_lv_now:setString(data._now)
		self.Text_next:setString(data._next)
	else
		table.insert(self.breakInfo,data)
	end

	for i,v in ipairs(self.breakInfo) do
		local Panel_attr = self.Panel_att:clone()
		local Text_att = g_seekWidgetByName(Panel_attr,"Text_attribute_name")
		local Text_att_now = g_seekWidgetByName(Panel_attr,"Text_attribute_num_now")
		local Text_att_next = g_seekWidgetByName(Panel_attr,"Text_attribute_num_next")
		local Image_attribute_icon = g_seekWidgetByName(Panel_attr,"Image_attribute_icon")

		local attData = g_tab("TAB_Attribute",v.id)
        g_loadTextureByCode(Image_attribute_icon,"res/icon/UIAttribute/attribute_" .. attData.Icon ..".png",self)
		Text_att:setString(attData.s_Describe)
		if v.id == 999 then
			Text_att_now:setString(v._now)
			Text_att_next:setString(v._next)
		else
			Text_att_now:setString(HeroCache.getHeroAttValue(self.heroData,v.id))
			Text_att_next:setString(v.value)
		end
		self.ListView_att:pushBackCustomItem(Panel_attr)
	end
	local breakinfo = LocalData.getHeroBreakInfo(breakId,self.heroData.breaklv + 1)
	if not breakinfo then
		self.Panel_lock_skill:hide()
		self.Text_no_lock:show()
	elseif breakinfo.Unlock == 0 then
		self.Panel_lock_skill:hide()
		self.Text_no_lock:show()
	else
		local u_SkillID = g_tab("TAB_Hero",self.heroData.configid,"u_SkillID")
		-- dump(u_SkillID)
		dump(self.heroData.fixed_skill)
		local skillGroup = u_SkillID[breakinfo.Unlock]
		if not self.heroData.fixed_skill[breakinfo.Unlock] then
			self.Panel_lock_skill:hide()
			self.Text_no_lock:show()
		else
			local skillInfo = LocalData.skillModel[skillGroup][self.heroData.fixed_skill[breakinfo.Unlock].lv]
			if not skillInfo then
				self.Panel_lock_skill:hide()
				self.Text_no_lock:show()
				print("SkillModel不存在 skillGroup, self.heroData.fixed_skill[breakinfo.Unlock].lv, breakinfo.Unlock", skillGroup, self.heroData.fixed_skill[breakinfo.Unlock].lv, breakinfo.Unlock)
			else
				local icon = skillInfo.Icon
				local Quality = skillInfo.Quality
				local Image_bg = g_seekWidgetByName(self._root,"Image_bg")
				local Image_icon = g_seekWidgetByName(self._root,"Image_icon")
				local Text_lv = g_seekWidgetByName(self._root,"Text_lv")
				local Text_skill_name = g_seekWidgetByName(self._root,"Text_skill_name")
				UIBase:addTouchEventListenerWithType(Image_icon,function()
					g_openDlgWithName("UITipsSkill",DlgManager._border,{skillInfo.GroupID,self.heroData.fixed_skill[breakinfo.Unlock].lv,0})
				end)
				g_loadTextureByCode(Image_icon,"res/icon/Skill/skill_"..icon ..".png",self)
				if GAME_NAME == "xiyou" then
				else
					Image_bg:loadTexture("quality_bg_" .. Quality .. ".png",1)
				end
				Text_lv:setString(self.heroData.fixed_skill[breakinfo.Unlock].lv)
				Text_skill_name:setString(skillInfo.s_Name)
				self.Panel_lock_skill:show()
				self.Text_no_lock:hide()
				self.skillInfo = skillInfo
			end
		end
	end

	
	local breakinfo = LocalData.getHeroBreakInfo(breakId,self.heroData.breaklv)
	
	local coinNum = 0
	local itemNum = 0
	local itemId = 0
	for i,v in ipairs(breakinfo.u_NeedItem) do
		if v[1] == 8001 then
			coinNum = v[2]
		else
			itemId = v[1]
			itemNum = v[2]
		end
	end
	self.Text_coin_num:setString(g_getBigNumString(g_player.gold).."/"..g_getBigNumString(coinNum))
	self.Text_coin_num:setColor(cc.c3b(49,218,104))
	if g_player.gold < coinNum then
		self.Text_coin_num:setColor(cc.c3b(255,96,96))
	end
	self.Text_item_num:setString(g_getBigNumString(ItemCache.getItemCount(itemId)).."/"..g_getBigNumString(itemNum))
	self.Text_item_num:setColor(cc.c3b(49,218,104))
	if ItemCache.getItemCount(itemId) < itemNum then
		self.Text_item_num:setColor(cc.c3b(255,96,96))
	end
end


function UIMyHeroAdvance:advance( ... )
	if g_manager:find("UIWeakGuide") then
		-- g_checkWeakGuideOver(true)
		-- g_main_task_id = 0
		-- g_closeWeekGuide()
	end
	local breakId = g_tab("TAB_Hero",self.heroData.configid,"BreakID")
	local breakinfo = LocalData.getHeroBreakInfo(breakId,self.heroData.breaklv)
	-- if not ItemCache.checkItemEnough(breakinfo.u_NeedItem) then
	-- 	-- print("道具不足")
	-- 	return
	-- end

	for i,v in ipairs(breakinfo.u_NeedItem) do
		local id = v[1]
		local needNum = v[2]
		local have = ItemCache.getItemCount(id) or 0
		if have < needNum then
			g_showItemNotEnough(id)
			return
		end
	end
	self.lastHeroData = table.clone(self.heroData)
	local reader = hero_pb.MSG_HERO_BREAK_REQ()
	reader.hero_id = self.heroData.id	
	NetWorkManager.sendMsg(msg_pb.MSGID_HERO_BREAK_REQ,reader)	
end

function UIMyHeroAdvance:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_HERO_PREBREAK_RESP then
		if reader.returncode == 0 then
			self.breakInfo = {}
			for i,v in ipairs(reader.attribute) do
				local data = {}
				data.id = v.id
				data.value = v.value
				table.insert(self.breakInfo,data)
			end
			self:updateNextInfo()
		end
	elseif msgId == msg_pb.MSGID_HERO_BREAK_RESP then
		if reader.returncode == 0 then
			g_openDlgWithName("UIMyHeroAdvanceSuccess",nil,{newHeroData = self.heroData,lastHeroData = self.lastHeroData ,breakinfo = self.breakInfo,skillInfo = self.skillInfo})
			if self.close then
				self:close()
			end	
		end
	end
end

return UIMyHeroAdvance