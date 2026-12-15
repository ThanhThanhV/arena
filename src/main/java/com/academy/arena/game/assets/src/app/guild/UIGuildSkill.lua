local UIGuildSkill = class("UIGuildSkill",UIBase)

function UIGuildSkill:onInit()
	self.csbPath = "res/ccs/UIGuildSkill.csb"
	self:createNode()
	self.Button_back = g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
	self._type = self._args._type
	self.race = self._args._race
	self.btns = {}
    if GuildCache.monday ~= "1" then 
		g_showTipsById(4447)
		GuildCache.monday = "1"
        GameUserDefault.setString("reddotSkillShow"..g_serverid.."_"..g_player.id, "1")
    end
	for i=1,4 do
		local btn = g_seekWidgetByName(self._root,"Button_skill"..i,handler(self,self.changeType),nil,1)
		btn.index = i
		table.insert( self.btns,btn )
		
		if i == 4 then
			self:addReddot(self.__cname, btn, -85, -15, GuildCache.reddotSkillType, 1, {skilltype = 0, selectPage = i})
		else
			self:addReddot(self.__cname, btn, -10, -15, GuildCache.reddotSkillType, 1, {skilltype = 0, selectPage = i})
		end
	end
	self:showReddot()
	-- 

	self.Panel_routine = g_seekWidgetByName(self._root,"Panel_routine")
	self.Panel_pvp = g_seekWidgetByName(self._root,"Panel_pvp")
	self.Button_routine = g_seekWidgetByName(self._root,"Button_routine",handler(self,self.routine))
	self.Button_pvp = g_seekWidgetByName(self._root,"Button_pvp",handler(self,self.pvp))
	self.Button_reset = g_seekWidgetByName(self._root,"Button_reset",handler(self,self.reset)):hide()
	self.Button_account = g_seekWidgetByName(self._root,"Button_account",handler(self,self.rule))
	self.Panel_over_effect = g_seekWidgetByName(self._root,"Panel_over_effect")
	self.Image_typeon_show = g_seekWidgetByName(self._root,"Image_typeon_show")
	g_seekWidgetByName(self._root,"Text_routine")
	g_seekWidgetByName(self._root,"Text_pvp")
	g_seekWidgetByName(self._root,"Text_reset")
	-- self.Panel_att = g_seekWidgetByName(self._root,"Panel_att")
	self.Image_equip_bg = g_seekWidgetByName(self._root,"Image_equip_bg")
	self.isCanLeUp = true
	self.isFirstIn = true
	self.isSelect = true
	self.selectPage = self._args.selectPage or 1
	self:routine()
	self.skillData = g_tabSrc("TAB_GuildSkill")
	self.pvpData = g_tabSrc("TAB_GuildPvpSkill")

	self.Button_activate = g_seekWidgetByName(self.Panel_routine,"Button_activate",handler(self,self.levelUp))
	self.Button_activate_2 = g_seekWidgetByName(self.Panel_pvp,"Button_activate",handler(self,self.levelUp))

	self:changeType({index = self.selectPage})

end

function UIGuildSkill:rule( ... )
    g_openDlgWithName("UIRule",DlgManager._border,{15})
end

function UIGuildSkill:onExit()
	if g_manager:find("UIGuildHall") then
	    g_manager:find("UIGuildHall"):updateSkillR()
	end
end

function UIGuildSkill:routine()
	self.skilltype = 0
	self.Panel_routine:show()
	self.Panel_pvp:hide()
	g_loadTextureByCode(self.Image_equip_bg,"res/images/UIGuildSkill/guildskill_bg_1.png",self)
	self.isSelect = true
end

function UIGuildSkill:pvp()
	self.skilltype = 1
	self.Panel_pvp:show()
	self.Panel_routine:hide()
	self.isSelect = true
	g_loadTextureByCode(self.Image_equip_bg,"res/images/UIGuildSkill/guildskill_bg_2.png",self)
end

function UIGuildSkill:reset()
	-- NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_TRICKRESET_REQ)
	local data = {}
	if self.skilltype == 1 then
		data = self.pvpCureData
	else
		data = self.routineData	
	end
	g_openDlgWithName("UIGuildSkillReset",DlgManager._border,{self.selectPage,data,self.skilltype})
end

function UIGuildSkill:drawRoutine()
	self.Button_reset:hide()
	local  skillPanel = {}
	local skillData = {}
	for i,v in ipairs(GuildCache.myGuildData.skill[self.selectPage]) do
		if v.skilltype == 0 then
			table.insert( skillData,v )
		end
	end
	local pos = 1
	for i=1,5 do
		if skillData[i].lv ~= skillData[i+1].lv then
			pos = skillData[i+1].pos
			print(pos)
			break
		end
	end
	self.pos = pos 
	print(self.pos,"______________")
	if pos == 1 then
		if not self.isSelect then
			local effect  = GameEffect.createEffect(self,4,42,nil,nil)
			effect:addTo(self.Panel_over_effect)
			effect:setPosition(self.Panel_over_effect:getContentSize().width/2,self.Panel_over_effect:getContentSize().height/2)
			effect.effect:setAnimation(0,"animation_"..self.selectPage,false)
		end
		
	end
	for i=1,6 do
		local skill = g_seekWidgetByName(self.Panel_routine,"Panel_skill_"..i)
		skill.index = i
		local Panel_effect_select = g_seekWidgetByName(skill,"Panel_effect_select")
		Panel_effect_select:removeAllChildren()
		local effect  = GameEffect.createEffect(self,4,49,nil,nil,false,false)
		effect:addTo(Panel_effect_select)
		effect:setPosition(Panel_effect_select:getContentSize().width/2,Panel_effect_select:getContentSize().height/2)
		effect.effect:setAnimation(0,"animation",true)
		table.insert( skillPanel,skill )
	end
	for i,v in ipairs(skillPanel) do
		local item = v
		local Image_skill_icon = g_seekWidgetByName(item,"Image_skill_icon")
		local Text_skill_lv = g_seekWidgetByName(item,"Text_skill_lv")
		local Image_select = g_seekWidgetByName(item,"Image_select"):hide()
		local Panel_effect_select = g_seekWidgetByName(item,"Panel_effect_select"):hide()
		local Panel_effect_activate = g_seekWidgetByName(item,"Panel_effect_activate")
		local data = skillData[i]
		item.data = data
		-- dump(data)
		if data.lv >0 then
			self.Button_reset:show()
		end
		Text_skill_lv:setString(math.min(data.lv+1,#self.skillTypeData[pos]))
		local icon
		for k,p in ipairs(self.skillTypeData[pos]) do
			if p.Lv == data.lv + 1 and p.Sequence == i   then
				-- dump(p)
				icon = p.Icon
			end
		end
		-- dump(icon)
		-- if not icon then
		-- 	-- dump(data)
		-- else
			-- print("res/icon/UIGuild/guildskill_"..icon..".png",i)
			g_loadTextureByCode(Image_skill_icon,"res/icon/UIGuild/guildskill_"..i..".png",self)
		-- end
		local a = pos - 1
		if a==0 then
			a=6
		end
		if i<pos then
			Text_skill_lv:setString(math.min(data.lv,#self.skillTypeData[pos])  )
		end
		if i == a then
			if not self.isSelect then
				local effect  = GameEffect.createEffect(self,4,41,nil,nil)
				effect:addTo(Panel_effect_activate)
				effect:setPosition(Panel_effect_activate:getContentSize().width/2,Panel_effect_activate:getContentSize().height/2)
				effect.effect:setAnimation(0,"animation_1",false)
			end
			
		end
		if i == pos then
			-- Image_select:show()
			Panel_effect_select:show()
			-- local effect  = GameEffect.createEffect(self,4,41,nil,nil)
			-- effect:addTo(Panel_effect_select)
			-- effect:setPosition(Panel_effect_select:getContentSize().width/2,Panel_effect_select:getContentSize().height/2)
			-- effect.effect:setAnimation(0,"animation_1",false)
		end
		
		if i<pos then
			g_disGray(Image_skill_icon)
		else
			g_gray(Image_skill_icon)
		end
		if tonumber(data.lv) >= #self.skillTypeData[i] then
			g_disGray(Image_skill_icon)
		end
	end

	local Text_grade = g_seekWidgetByName(self.Panel_routine,"Text_grade")
	local Text_now_att = g_seekWidgetByName(self.Panel_routine,"Text_now_att")
	local Text_now_att_num = g_seekWidgetByName(self.Panel_routine,"Text_now_att_num")
	local cureData = {}
	local nextData = {}
	for i,v in ipairs(self.skillTypeData[pos]) do
		if skillData[pos].profession == v.Profession and v.Sequence == pos then
			
			if skillData[pos].lv + 1  == v.Lv then
				cureData = v
			end
			-- if skillData[pos].lv + 1 == v.Lv then
			-- 	nextData = {}
			-- end 
		end
	end
	local str = {
		625,626,627,628
	}
	self.routineData = cureData
	dump(cureData)
	-- dump(self.routineData)
	-- local lv = 0
	-- if cureData.Lv then
	-- 	lv = cureData.Lv-1
	-- end
	
	local Text_max = g_seekWidgetByName(self.Panel_routine,"Text_max"):hide()
	g_seekWidgetByName(self.Panel_routine,"Panel_lv_up"):show()
	if not  next(cureData) then
		for i,v in ipairs(self.skillTypeData[pos]) do
			if skillData[pos].profession == v.Profession and v.Sequence == pos then
				
				if skillData[pos].lv   == v.Lv then
					cureData = v
				end 
			end
		end
		Text_max:show()
		g_seekWidgetByName(self.Panel_routine,"Panel_lv_up"):hide()
	end
	if self.tt then
		self.tt:removeFromParent()
	end
	self.tt = g_createRichLabelByCopy(Text_grade,string.format( g_getStrById(str[self.selectPage]),"("..cureData.Lv .."/"..#self.skillTypeData[pos] ..")" ))

	local ListView_att = g_seekWidgetByName(self.Panel_routine,"ListView_att")
	ListView_att:removeAllChildren()
	local Panel_att = g_seekWidgetByName(self.Panel_routine,"Panel_att")
	local Panel_lv_up = g_seekWidgetByName(self.Panel_routine,"Panel_lv_up")
	local Image_devotion = g_seekWidgetByName(self.Panel_routine,"Image_devotion")
	local Text_devotion_num = g_seekWidgetByName(self.Panel_routine,"Text_devotion_num")
	local Image_coin = g_seekWidgetByName(self.Panel_routine,"Image_coin")
	local Text_coin_num = g_seekWidgetByName(self.Panel_routine,"Text_coin_num")
	self.Button_activate.index = 1
	-- Button_activate.data = 
	g_seekWidgetByName(self.Panel_routine,"Text_activate")

	-- if #nextData == 0 then
		
	-- else
		Text_now_att:setString(g_tab("TAB_Attribute",cureData.u_Attribute[1],"s_Describe"))
		if g_tab("TAB_Attribute",cureData.u_Attribute[1],"Percent") == 2 then
			Text_now_att_num:setString("+"..cureData.u_Attribute[2]/100 .."%")
		else
			Text_now_att_num:setString("+"..cureData.u_Attribute[2])	
		end	
	-- end

	g_loadTextureByCode(Image_devotion,"res/icon/Item/item_"..cureData.u_NeedItem[1][1]..".png",self)
	g_showItemTips(Image_devotion,{configid = cureData.u_NeedItem[1][1]})
	g_showItemTips(Image_coin,{configid = cureData.u_NeedItem[2][1]})
	Text_devotion_num:setString(g_getBigNumString(ItemCache.getItemCount(cureData.u_NeedItem[1][1])).."/"..g_getBigNumString(cureData.u_NeedItem[1][2]))
	if ItemCache.getItemCount(cureData.u_NeedItem[1][1]) < cureData.u_NeedItem[1][2] then
		Text_devotion_num:setColor(cc.c3b(255,0,0))
	else
		Text_devotion_num:setColor(cc.c3b(255,255,255))	
	end
	g_loadTextureByCode(Image_coin,"res/icon/Item/item_"..cureData.u_NeedItem[2][1]..".png",self)
	Text_coin_num:setString(g_getBigNumString(ItemCache.getItemCount(cureData.u_NeedItem[2][1])).."/"..g_getBigNumString(cureData.u_NeedItem[2][2]))
	if ItemCache.getItemCount(cureData.u_NeedItem[2][1]) < cureData.u_NeedItem[2][2] then
		Text_coin_num:setColor(cc.c3b(255,0,0))
	else
		Text_coin_num:setColor(cc.c3b(255,255,255))	
	end
	local skillAtt = {}
	for z=1,#self.skillTypeData do
		for i,v in ipairs(self.skillTypeData[z]) do
			for k,p in ipairs(skillData) do
				if v.Sequence == p.pos	and v.Lv == p.lv + 1 then
					local data = {}
					data.att = v.u_Attribute[1]
					data.lv = p.lv
					data.num = v.u_Attribute[2]
					table.insert( skillAtt,data )
				end
			end
		end
	end
	if cureData.Lv >70 and #skillAtt ~= 6 then
		skillAtt = {}
		for z=1,#self.skillTypeData do
			for i,v in ipairs(self.skillTypeData[z]) do
				for k,p in ipairs(skillData) do
					if v.Sequence == p.pos	and v.Lv == p.lv  then
						local data = {}
						data.att = v.u_Attribute[1]
						data.lv = p.lv
						data.num = v.u_Attribute[2]
						table.insert( skillAtt,data )
					end
				end
			end
		end
	end
	
	local num = 3
	-- dump(self.data)
	local layout = nil
    local boder = 0
    local itemWidth = Panel_att:getContentSize().width
    local itemHeight = Panel_att:getContentSize().height
    local listViewWidth = ListView_att:getContentSize().width
	dump(skillAtt)
	for i,v in ipairs(skillAtt) do
		local item = Panel_att:clone()
		local Text_att_num_add = g_seekWidgetByName(item,"Text_att_num_add")
		local Image_att_icon = g_seekWidgetByName(item,"Image_att_icon")
		local att = g_tab("TAB_Attribute",v.att)
		g_loadTextureByCode(Image_att_icon,"res/icon/UIAttribute/attribute_"..att.Icon..".png",self)

		local numatt = self:addAttNum(self.selectPage,i,v.lv)

		print(numatt,v.lv,"00000")
		if v.lv == 0 then
			if att.Percent == 2 then
				Text_att_num_add:setString(att.s_Describe.."+".. 0 .."%")
			else
				Text_att_num_add:setString(att.s_Describe.."+".. 0 )	
			end	
		else	
			if att.Percent == 2 then
				Text_att_num_add:setString(att.s_Describe.."+"..numatt/100 .."%")
			else
				Text_att_num_add:setString(att.s_Describe.."+"..numatt)
			end	
		end
		g_setLabelScale(Text_att_num_add)
		if boder == 0 then
			boder = (listViewWidth - num*itemWidth) / (num )
		end
		if i % num  == 1 then
			layout = ccui.Layout:create()
			layout:setContentSize(listViewWidth,itemHeight)
		end

		local index = i%num
		if i % num == 0 then
			index = num
		end
		local addX = (itemWidth - item:getContentSize().width)/2 - 1
		local addY = (itemHeight - item:getContentSize().height)/2 + 1
		item:setPosition((index-1)*(itemWidth+ boder )+ addX,addY)
		layout:addChild(item)
		if not layout:getParent() then
			ListView_att:pushBackCustomItem(layout)
		end
	end

end


function UIGuildSkill:levelUp()
	if not self.isCanLeUp then
		return 
	end
	if not self:checkLevelUp(self.skilltype, self.routineData.NeedOtherEmp, self.pvpCureData.u_NeedAllSkill, self.selectPage, true) then
		print("00")
		return 
	end
	if ItemCache.getItemCount(self.routineData.u_NeedItem[1][1])< self.routineData.u_NeedItem[1][2] then
		g_showItemNotEnough(self.routineData.u_NeedItem[1][1])
		return 
	end
	if ItemCache.getItemCount(self.routineData.u_NeedItem[2][1])< self.routineData.u_NeedItem[2][2] then
		g_showItemNotEnough(self.routineData.u_NeedItem[2][1])
		return 
	end
	print(self.pos,self.lastPost,self.selectPage,self.lastPage)
	if self.lastPost and self.pos == self.lastPost and self.selectPage == self.lastPage then
		return 
	end
	local reader = player_pb.MSG_PLAYER_TRICK_REQ()
	reader.profession = self.selectPage
	reader.pos = self.pos
	reader.skilltype = self.skilltype
	-- print(self.pos,"++++++++++++++++++++++++++++++")
	dump(self.pos)
	g_need_sync_heroinfo = true
	NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_TRICK_REQ,reader)
	self.isCanLeUp = false
	self.isSelect = false
	self.lastPost = self.pos
	self.lastPage = self.selectPage
end

function UIGuildSkill:drawPvp()
	
	local  skillPanel = {}

	local skillData = {}
	for i,v in ipairs(GuildCache.myGuildData.pveSkill[self.selectPage]) do
		if v.skilltype == 1 then
			table.insert( skillData,v )
		end
	end
	local pos = 1
	for i=1,3 do
		if skillData[i].lv ~= skillData[i+1].lv then
			pos = skillData[i+1].pos
			print(pos)
			break
		end
	end
	self.pos = pos
	if pos == 1 then
		if not self.isSelect then
			local effect  = GameEffect.createEffect(self,4,42,nil,nil)
			effect:addTo(self.Panel_over_effect)
			effect:setPosition(self.Panel_over_effect:getContentSize().width/2,self.Panel_over_effect:getContentSize().height/2)
			effect.effect:setAnimation(0,"animation_"..self.selectPage,false)
		end
		
	end
	for i=1,4 do
		local skill = g_seekWidgetByName(self.Panel_pvp,"Panel_giftskill_"..i)
		skill.index = i
		local Panel_effect_select = g_seekWidgetByName(skill,"Panel_effect_select")
		Panel_effect_select:removeAllChildren()
		local effect  = GameEffect.createEffect(self,4,49,nil,nil,false,false)
		effect:addTo(Panel_effect_select)
		effect:setPosition(Panel_effect_select:getContentSize().width/2,Panel_effect_select:getContentSize().height/2)
		effect.effect:setAnimation(0,"animation",true)
		table.insert( skillPanel,skill )
	end

	for i,v in ipairs(skillPanel) do
		local item = v
		local Image_skill_icon = g_seekWidgetByName(item,"Image_skill_icon")
		local Text_skill_lv = g_seekWidgetByName(item,"Text_skill_lv")
		local Image_select = g_seekWidgetByName(item,"Image_select"):hide()
		local Panel_effect_select = g_seekWidgetByName(item,"Panel_effect_select"):hide()
		local Panel_effect_activate = g_seekWidgetByName(item,"Panel_effect_activate")
		-- Panel_effect_select:removeAllChildren()
		local data = skillData[i]
		item.data = data
		Text_skill_lv:setString(data.lv+1 )
		local icon
		for k,p in ipairs(self.pvpTypeData) do
			if p.Lv == data.lv and p.Sequence == data.pos  then
				icon = p.Icon
			end
		end
		if not icon then
			-- dump(data)
		else
			g_loadTextureByCode(Image_skill_icon,"res/icon/UIGuild/guildskill_"..icon..".png",self)
		end
		local a = pos - 1
		if a==0 then
			a=4
		end
		-- if i<pos then
		-- 	Text_skill_lv:setString(data.lv - 1)
		-- end
		if i == a then
			if not self.isSelect then
				local effect  = GameEffect.createEffect(self,4,41,nil,nil)
				effect:addTo(Panel_effect_activate)
				effect:setPosition(Panel_effect_activate:getContentSize().width/2,Panel_effect_activate:getContentSize().height/2)
				effect.effect:setAnimation(0,"animation_1",false)
			end
			
		end
		if i == pos then
			-- Image_select:show()
			Panel_effect_select:show()
			-- local effect  = GameEffect.createEffect(self,4,49,nil,nil)
			-- effect:addTo(Panel_effect_select)
			-- effect:setPosition(Panel_effect_select:getContentSize().width/2,Panel_effect_select:getContentSize().height/2)
			-- effect.effect:setAnimation(0,"animation",true)
		end
		if i<pos then
			g_disGray(Image_skill_icon)
		else
			g_gray(Image_skill_icon)
		end
	end
	local Panel_giftskill_5 = g_seekWidgetByName(self.Panel_pvp,"Panel_giftskill_5",handler(self,self.showSkill))
	Panel_giftskill_5.data = skillData[5]
	local Image_lock = g_seekWidgetByName(Panel_giftskill_5,"Image_lock")
	local Image_select = g_seekWidgetByName(Panel_giftskill_5,"Image_select"):hide()
	local Text_giftskill_name = g_seekWidgetByName(Panel_giftskill_5,"Text_giftskill_name")
	local Text_skill_lv = g_seekWidgetByName(Panel_giftskill_5,"Text_skill_lv")
	local Image_skill_icon = g_seekWidgetByName(Panel_giftskill_5,"Image_skill_icon")
	local sData = skillData[5]
	if sData.lv > 0 then
		Image_lock:hide()
		g_disGray(Image_skill_icon)
	else
		g_gray(Image_skill_icon)	
	end
	local showSkillData = sData
	-- showSkillData.index = self.selectPage
	Text_skill_lv:setString(sData.lv+1)
	Text_giftskill_name:hide()
	local Text_gift_att = g_seekWidgetByName(self.Panel_pvp,"Text_gift_att")
	local Text_gift_att_num = g_seekWidgetByName(self.Panel_pvp,"Text_gift_att_num")
	local ListView_gift_att = g_seekWidgetByName(self.Panel_pvp,"ListView_gift_att")
	local Text_max_0 = g_seekWidgetByName(self.Panel_pvp,"Text_max_0")
	if self.tt2 then
		self.tt2:removeFromParent()
	end
	self.tt2 =  g_createRichLabelByCopy(Text_max_0,g_getStrById(511))
	local Panel_lv_up = g_seekWidgetByName(self.Panel_pvp,"Panel_lv_up")
	local Image_devotion = g_seekWidgetByName(self.Panel_pvp,"Image_devotion")
	local Text_devotion_num = g_seekWidgetByName(self.Panel_pvp,"Text_devotion_num")
	local  Image_book = g_seekWidgetByName(self.Panel_pvp,"Image_book")
	local Text_book_num = g_seekWidgetByName(self.Panel_pvp,"Text_book_num")
	self.Button_activate_2.index = 2
	g_seekWidgetByName(self._root,"Text_activate")
	local Text_max = g_seekWidgetByName(self.Panel_pvp,"Text_max"):hide()
	local Text_grade_0 = g_seekWidgetByName(self.Panel_pvp,"Text_grade_0")
	local Text_grade_0_0 = g_seekWidgetByName(self.Panel_pvp,"Text_grade_0_0")
	local Text_grade = g_seekWidgetByName(self.Panel_pvp,"Text_grade")

	local fightValue = 0	
	local allLv = 0
	for i,v in ipairs(skillData) do
		if i~=5 then
			allLv = allLv + v.lv
		end
		if v.lv ~= 0 then
			for k,p in ipairs(self.pvpData) do
				if p.Lv == v.lv and p.Sequence == v.pos then
					fightValue = fightValue + g_tab("TAB_Skill",p.Skillid,"FightAdd")
				end
				 
			end
		end
	end
	if self.tt3 then
		self.tt3:removeFromParent()
	end
	local num = 0
	for i,v in ipairs(g_tabSrc("TAB_GuildPvpSkill")) do
		if v.Sequence ~= 5 and v.Profession == self.selectPage then
			num = num + 1
		end
	end	
	self.tt3 =  g_createRichLabelByCopy(Text_grade,g_getStrById(512).."("..allLv.."/"..num ..")")

	Text_grade_0_0:setString(fightValue)
	local Panel_att = g_seekWidgetByName(self.Panel_pvp,"Panel_att")
	local cureData = {}
	for i,v in ipairs(self.pvpTypeData[pos]) do
		if skillData[pos].profession == v.Profession and v.Sequence == pos then
			print(skillData[pos].lv,v.Lv)
			if skillData[pos].lv    == v.Lv  then
				cureData = v
			end
		end
	end
	self.pvpCureData = cureData
	if cureData and cureData.u_NeedItem  and cureData.u_NeedItem[1] and #cureData.u_NeedItem[1]~=0 then
		g_loadTextureByCode(Image_devotion,"res/icon/Item/item_"..cureData.u_NeedItem[1][1]..".png",self)
		g_showItemTips(Image_devotion,{configid = cureData.u_NeedItem[1][1]})
		Text_devotion_num:setString(g_getBigNumString(ItemCache.getItemCount(cureData.u_NeedItem[1][1])).."/"..cureData.u_NeedItem[1][2])
		if ItemCache.getItemCount(cureData.u_NeedItem[1][1]) < cureData.u_NeedItem[1][2] then
			Text_devotion_num:setColor(cc.c3b(255,0,0))
		else
			Text_devotion_num:setColor(cc.c3b(255,255,255))	
		end
		g_loadTextureByCode(Image_book,"res/icon/Item/item_"..cureData.u_NeedItem[2][1]..".png",self)
		g_showItemTips(Image_book,{configid = cureData.u_NeedItem[1][1]})
		Text_book_num:setString(g_getBigNumString(ItemCache.getItemCount(cureData.u_NeedItem[2][1])).."/"..cureData.u_NeedItem[2][2])
		if ItemCache.getItemCount(cureData.u_NeedItem[2][1]) < cureData.u_NeedItem[2][2] then
			Text_book_num:setColor(cc.c3b(255,0,0))
		else
			Text_book_num:setColor(cc.c3b(255,255,255))	
		end
	end
	
	local skillAtt = {}
	for z=1,5 do
		for i,v in ipairs(self.pvpTypeData[z]) do
			for k,p in ipairs(skillData) do
				if v.Sequence == p.pos	and v.Lv == p.lv  then
					local data = {}
					data.Icon = v.Icon
					data.name = v.s_Name
					data.lv = p.lv
					table.insert( skillAtt,data )
				end
			end
		end
	end
	
	local num = 2
	local layout = nil
    local boder = 0
    local itemWidth = Panel_att:getContentSize().width
    local itemHeight = Panel_att:getContentSize().height
    local listViewWidth = ListView_gift_att:getContentSize().width
	for i=1,4 do
		local v = skillAtt[i]
		local item = Panel_att:clone()
		local Text_att_num_add = g_seekWidgetByName(item,"Text_att_num_add")
		local Image_att_icon = g_seekWidgetByName(item,"Image_att_icon")
		-- local att = g_tab("TAB_Skill",v.Skillid)
		-- dump(att)
		local att = string.split(v.name,"|")
		g_loadTextureByCode(Image_att_icon,"res/icon/UIAttribute/attribute_"..att[1]..".png",self)
		-- if v.lv == 0 then
			Text_att_num_add:setString(att[2])
		-- else	
			-- Text_att_num_add:setString(att.s_Describe)
		-- end
		if boder == 0 then
			boder = (listViewWidth - num*itemWidth) / (num )
		end
		if i % num  == 1 then
			layout = ccui.Layout:create()
			layout:setContentSize(listViewWidth,itemHeight)
		end

		local index = i%num
		if i % num == 0 then
			index = num
		end
		local addX = (itemWidth - item:getContentSize().width)/2 - 1
		local addY = (itemHeight - item:getContentSize().height)/2 + 1
		item:setPosition((index-1)*(itemWidth+ boder )+ addX,addY)
		layout:addChild(item)
		if not layout:getParent() then
			ListView_gift_att:pushBackCustomItem(layout)
		end
	end
end

function UIGuildSkill:showSkill(sender)
	g_openDlgWithName("UIGuildSkillUp",nil,sender.data)
end

function UIGuildSkill:changeType(sender)
	if self.isFirstIn then
	else
		if self.selectPage == sender.index then
			return
		end
    end
    self.isFirstIn = false
	self.selectPage = sender.index 
	self:updatePageBtns()
	self.skillTypeData = {}
	for i,v in ipairs(self.skillData) do
		if self.selectPage == v.Profession then
			self.skillTypeData[v.Sequence] = self.skillTypeData[v.Sequence] or{}
			table.insert( self.skillTypeData[v.Sequence],v )
		end
	end
	self.pvpTypeData = {}
	for i,v in ipairs(self.pvpData) do
		if self.selectPage == v.Profession then
			self.pvpTypeData[v.Sequence] = self.pvpTypeData[v.Sequence] or{}
			table.insert( self.pvpTypeData[v.Sequence],v )
			-- table.insert( self.pvpTypeData,v )
		end
	end
	-- dump(#self.pvpTypeData)
	self.Image_typeon_show:loadTexture("ui_guild_"..self.selectPage..".png",1)
	self.isSelect = true
	self:drawUI()
end

function UIGuildSkill:drawUI()
	self:drawPvp()
	self:drawRoutine()
end

function UIGuildSkill:updatePageBtns()
	for i,v in ipairs(self.btns) do
		if i == self.selectPage then
            v:setBright(false)
            g_seekWidgetByName(v,"text_name"):setColor(cc.c3b(113,49,11 ))
		else
            v:setBright(true)
            g_seekWidgetByName(v,"text_name"):setColor(cc.c3b(242,226,176 ))
		end
	end
end

function UIGuildSkill:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_PLAYER_TRICK_RESP then
		printLog(reader)
		self.isCanLeUp = true
		if reader.returncode == 0 then
			g_showTipsById(1104)

			if self.skilltype == 0 then
				self:drawRoutine()
			else
				self:drawPvp()	
			end
		end
	elseif msgId == msg_pb.MSGID_PLAYER_TRICKRESET_RESP	then
		if reader.returncode == 0 then
			printLog(reader)
			self.lastPost = nil
			self.lastPage = nil
			if reader.skilltype == 0 then
				dump(GuildCache.myGuildData.skill[reader.profession])
				for i,v in ipairs(GuildCache.myGuildData.skill[reader.profession]) do
					v.lv = 0
				end
				self:drawRoutine()
			else
				for i,v in ipairs(GuildCache.myGuildData.pveSkill[reader.profession]) do
					v.lv = 0
				end
				self:drawPvp()	
			end
			
		end
	end	
end

-- 改全局
function UIGuildSkill:checkLevelUp(skilltype, lv, lvArray, selectPage, _P)
	local data = {}
	-- lv = lv + 1
	-- dump(lv)
	if not skilltype or not lv or not lvArray or not selectPage or not _P  then
		return false
	end
	for i=1,4 do
		local typeData = {}
		for i,v in ipairs(GuildCache.myGuildData.skill[i]) do
			if v.skilltype == skilltype then
				table.insert( typeData,v )
			end
		end
		table.insert( data,typeData )
	end
	
	if skilltype == 0 then
		local count = {}
		for i=1,4 do
			for i_,v_ in ipairs(data[i]) do
				-- print(v_.lv,lv,"======",i_)
				if v_.lv and  v_.lv <lv then
					
					table.insert( count, v_ )
				end
			end
		end
		dump(#count)
		-- if #count >3 then
		if next(count) then
			if _P then
				g_openTips(string.format( g_getStrById(1107),lv ))
			end
			return false
		end
		
	else
		local count = {}
		for i=1,4 do
			if selectPage == i then
				lv = lvArray[1]
				for i,v in ipairs(data[i]) do
					if v.lv <lv then
						return false
					end
				end
			else
				lv = lvArray[2]
				for i_,v_ in ipairs(data[i]) do
					if v_.lv <lv then
						-- count[i_] = count[i_] or {}
						-- table.insert( count[i_], v_ )
						table.insert( count, v_ )
					end
				end
			end
			
		end	
		-- dump(count)
		if next(count) then
			if _P then
				g_openTips(string.format( g_getStrById(1107),#lvArray ))
			end
			return false
		end
	end
	
	return true
	
end

function UIGuildSkill:addAttNum(profession,pos,lv)
	local num = 0
	for i,v in ipairs(g_tabSrc("TAB_GuildSkill")) do
		if profession == v.Profession and pos ==v.Sequence  and lv >= v.Lv then
			num = num + v.u_Attribute[2]
		end
	end
	return num
end

function UIGuildSkill:skillAllLv(profession,pos)
	local num = {}
	if self.skilltype == 0 then
		for i,v in ipairs(g_tabSrc("TAB_GuildSkill")) do
			if profession == v.Profession and pos ==v.Sequence  then
				table.insert(num,v )
			end
		end
	else
		for i,v in ipairs(g_tabSrc("TAB_GuildPvpSkill")) do
			if profession == v.Profession and pos ==v.Sequence  then
				table.insert(num,v )
			end
		end	
	end
	dump(num)
	return #num
end

return UIGuildSkill