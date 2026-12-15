local UISupportLine = class('UISupportLine', UIBase)

function UISupportLine:onInit()
	self.csbPath = 'res/ccs/UISupportLine.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close ))
	self.heartenlist = HeartenCache.hearten
	self.tabsrc = {}
	for i,v in ipairs(g_tabSrc('TAB_Hearten')) do
		local havedone = false
		for ii,vv in pairs(self.heartenlist) do
			if vv.configid == v.id then
				havedone = true
				break
			end
		end
		if v.ActIcon == 1 or (table.indexOf(ActivityCache.gethandbookData(),v.id) and not havedone) then

		else
			table.insert(self.tabsrc, v)
		end
	end
	self.nodes.ListView_show:removeAllChildren()
	g_createListViewItem(self, self.nodes.ListView_show, 1, self.tabsrc, self.nodes.Panel_show, handler(self, self.drawItem), #self.tabsrc)
end

function UISupportLine:drawItem(item)
	local Hearten = item.data
	local Data = {skilllv = 1}
	for i,v in pairs(self.heartenlist) do
		if v.configid == Hearten.id then
			Data = v
			break
		end
	end
	local Skill = LocalData.skillModel[Hearten.Skill][Data.skilllv]
	local Text_type = g_seekWidgetByName(item, 'Text_type')
	Text_type:setString(Skill.s_Name..string.format(g_getStrById(361), Data.skilllv))
	local Text_skill_des_max = g_seekWidgetByName(item, 'Text_skill_des_max')
	Text_skill_des_max:setString(Skill.s_Describe)
	local Image_head = g_seekWidgetByName(item, 'Image_head')
	g_loadTextureByCode(Image_head, 'res/icon/Support/support_head_'..g_tab('TAB_Hearten', Hearten.id, 'Icon')..'.png',self)
	local Text_max = g_seekWidgetByName(item, 'Text_max'):hide()
	local Button_cancel_help = g_seekWidgetByName(item, 'Button_cancel_help'):hide()
	local Button_date = g_seekWidgetByName(item, 'Button_date'):hide()
	local Image_line_num = g_seekWidgetByName(item,"Image_line_num"):hide()
	local Panel_pet = g_seekWidgetByName(item,"Panel_pet"):hide()
	local Image_pet = g_seekWidgetByName(Panel_pet,"Image_pet")
	local Text_pet_level = g_seekWidgetByName(Panel_pet,"Text_pet_level")
	if Data.configid ~= nil then
		Panel_pet:show()
		local spriteData = {}
		for i,v in ipairs(g_tabSrc("TAB_HeartenSprite")) do
			if v.HeartenID == Hearten.id and HeartenCache.hearten[Hearten.id].achivesprite == v.id then
				spriteData.s_Name = v.s_Name
				spriteData.Skill = v.Skill
				spriteData.Icon = v.Icon
				spriteData.Draw = v.Draw
				spriteData.id = v.id
				spriteData.Star = v.Star
				break
			end
		end
		if next(spriteData) then
			g_loadTextureByCode(Image_pet,"res/icon/Support/support_pet_"..spriteData.Icon..".png")
		else
			Panel_pet:hide()
		end
		if HeartenCache.hearten[Hearten.id].achivesprite ~= 0 then
			Text_pet_level:setString(string.format(g_getStrById(3759),spriteData.Star))
		else
			Text_pet_level:setString(string.format(g_getStrById(3759),0))
		end
		UIBase:addTouchEventListenerWithType(Panel_pet,function()
			g_openDlgWithName("UITipsSkill",DlgManager._border,{spriteData.Skill,0,nil,nil,true})
		end)
		if Data.configid == self._args.heartenid then
			Button_cancel_help:show()
			Button_cancel_help.configid = 0
			self:addTouchEventListenerWithType(Button_cancel_help, handler(self, self.setLineup))
		else
			Button_date:show()
			Button_date.configid = Data.configid
			self:addTouchEventListenerWithType(Button_date, handler(self, self.setLineup))
		end
	else
		Text_max:show()
	end
	if self._args.lineroot._type == GameConst.FIGHT_TYPE_5004 or self._args.lineroot.line_type == 32 or self._args.lineroot._type == GameConst.FIGHT_TYPE_2004 then
        for i,line in ipairs(self._args.lineroot.lineups) do
            if self._args.lineroot.line_index ~= line.index + 1 and line.heartenid == Hearten.id then
                g_loadTextureByCode(Image_line_num, 'res/icon/UIFight/line_team_'..(line.index + 1)..'.png',self)
                Image_line_num:show()
                Button_cancel_help:hide()
                Button_date:hide()
            end
        end
    end
end

function UISupportLine:setLineup(sender)
	if self._args.lineroot._type == GameConst.FIGHT_TYPE_5004 or self._args.lineroot.line_type == 32 or self._args.lineroot._type == GameConst.FIGHT_TYPE_2004 or self._args.lineroot._type == GameConst.FIGHT_TYPE_19000 then
		if sender.configid ~= 0 then
			for i,v in ipairs(self._args.lineroot.lineups) do
	            if  v.heartenid == sender.configid then
	                return g_showTipsById(2857)
	            end
	        end
        end
        self._args.lineroot:setTempLineupHearten(sender.configid)
        self:close()
	else
		self._args.heartenid = sender.configid
		local templineup = g_player.lineups[self._args.lineroot.line_type][self._args.lineroot.line_index]
		if self:ishasHero(templineup) then
			templineup = self._args.lineroot.lineups[self._args.lineroot.line_index]
		end
		local lineup = templineup
	    local reader = lineup_pb.MSG_LINEUP_SAVE_REQ()
	    reader.index = self._args.lineroot.line_index - 1
	    reader.lineuptype = lineup.lineuptype
	    reader.formationid = lineup.formationid
	    reader.weaponid = lineup.weaponid
	    reader.heartenid = sender.configid
	    reader.relieferid = lineup.relieferid
	    if not templineup then
	    	return
		end
	    for i,v in ipairs(templineup.heroid) do
	        reader.heroid:append(v)
	    end
		for i,v in ipairs(lineup.cards) do
			reader.cards:append(v)
		end
		NetWorkManager.sendMsg(msg_pb.MSGID_LINEUP_SAVE_REQ,reader)
	end
end

function UISupportLine:ishasHero(lineups)
    local notHero = true
    for i,v in ipairs(lineups.heroid) do
        if v ~= 0 then
            notHero = false
        end 
    end
    return notHero
end

function UISupportLine:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_LINEUP_SAVE_RESP and reader.returncode == 0 then
		self._args.lineroot:setTempLineupHearten(self._args.heartenid)
		if self._args.heartenid == 0 then
			g_createListViewItem(self, self.nodes.ListView_show, 1, self.tabsrc, self.nodes.Panel_show, handler(self, self.drawItem), #self.tabsrc)
		else
			self:close()
		end
	end

end

return UISupportLine