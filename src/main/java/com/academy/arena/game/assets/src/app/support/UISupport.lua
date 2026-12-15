local UISupport = class('UISupport', UIBase)

function UISupport:onInit()
	self.csbPath = 'res/ccs/UISupport.csb'
	self:createNode()
	-- self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_back, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_details, function() g_openDlgWithName("UIRule", nil, {34}) end) 
	self:addTouchEventListenerWithType(self.nodes.Button_box,function()
		NetWorkManager.sendMsg(msg_pb.MSGID_HEARTEN_EQUIP_DAILYREWARDS_REQ)
	end)
	self.nodes.Button_box:hide()
	self:addReddot(self.__cname,self.nodes.Button_box,-4,-4,HeartenCache.reddotdayBox,1)
	if HeartenCache.is_rewards and HeartenCache.is_rewards ~= 0 then
		self.nodes.Button_box:hide()
	end
	self.btns = {self.nodes.Button_made_friends, self.nodes.Button_group,self.nodes.Button_team,self.nodes.Button_equip, self.nodes.Button_overview}
	for i,v in ipairs(self.btns) do
		v:setLocalZOrder(#self.btns - i)
		self:addTouchEventListenerWithType(v, handler(self, self.showSupportPanel), nil, 1)
	end
	if g_player.lv < g_tab("TAB_GlobleValue",10449,"Value") or true then
		self.nodes.Button_team:hide()
		local width = self.nodes.Button_team:getContentSize().width / 2
		 self.nodes.Button_made_friends:setPositionX(self.nodes.Button_made_friends:getPositionX() + width)
		 self.nodes.Button_group:setPositionX(self.nodes.Button_group:getPositionX() + width)
		 self.nodes.Button_equip:setPositionX(self.nodes.Button_equip:getPositionX() - width)
		 self.nodes.Button_overview:setPositionX(self.nodes.Button_overview:getPositionX() - width)
	else
		self:addReddot(self.__cname, self.nodes.Button_team, -4, -4, HeartenCache.isCheckAssist,1)
	end
	self.heartenlist = HeartenCache.hearten
	self.free_time = HeartenCache.free_time
	self.free_count = HeartenCache.free_count
	local selectindex = self._args.selectPage or 1
	self:showSupportPanel(self.btns[selectindex])
	-- printLog(self.heartenlist)
	
	self:addReddot(self.__cname, self.nodes.Button_made_friends, -4, -4, HeartenCache.reddotSupportMain, 1)
	self:addReddot(self.__cname, self.nodes.Button_equip, -4, -4, HeartenCache.reddotHeartenEquip, 1)
	self:showReddot()
end

function UISupport:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_HEARTEN_UPDATE_RESP and reader.returncode == 0 then
		print('应援更新')
		printLog(reader.hearten)
		for i,v in pairs(self.heartenlist) do
			if v.configid == reader.hearten.configid then
				if self.heartenlist[i].lv ~= reader.hearten.lv then --升级
					g_openDlgWithName('UISupportLvUp', nil, {hearten = reader.hearten, curlv = self.heartenlist[i].lv, nxtlv = reader.hearten.lv})
				end
				self.heartenlist[i] = reader.hearten
				break
			end
		end
		self:showSupportPanel(self.touchsender)
		-- if self.touchsender then self:showSupportPanel(self.touchsender) end
	elseif msgid == msg_pb.MSGID_HEARTEN_FREE_RESP and reader.returncode == 0 then
		-- printLog(reader)
		self.free_time = reader.free_time
		self.free_count = reader.free_count
		HeartenCache.free_count = reader.free_count
		HeartenCache.free_time = reader.free_time
		self.nodes.Text_energy:setString(string.format(g_getStrById(1433), self.free_count, g_getVipCount(200001)))
		g_openDlgWithName('UISupportOneKey', nil, {add_exp = {reader.add_exp}, heartenid = {reader.heartenid}})
	elseif msgid == msg_pb.MSGID_HEARTEN_AUTO_RESP and reader.returncode == 0 then
		-- printLog(reader)
		self.free_time = reader.free_time
		self.free_count = reader.free_count
		HeartenCache.free_count = reader.free_count
		HeartenCache.free_time = reader.free_time
		self.nodes.Text_energy:setString(string.format(g_getStrById(1433), self.free_count, g_getVipCount(200001)))
		g_openDlgWithName('UISupportOneKey', nil, {add_exp = reader.add_exp, heartenid = reader.heartenid})
	elseif msgid == msg_pb.MSGID_HEARTEN_FREE_INFO_RESP and reader.returncode == 0 then
		self.free_time = reader.free_time
		self.free_count = reader.free_count
		self.nodes.Text_energy:setString(string.format(g_getStrById(1433), self.free_count, g_getVipCount(200001)))
	elseif msgid == msg_pb.MSGID_HEARTEN_EQUIP_LIST_RESP and reader.returncode == 0 then
		printLog(reader)
		if HeartenCache.is_rewards and HeartenCache.is_rewards ~= 0 then
			self.nodes.Button_box:hide()
		end
	elseif msgid == msg_pb.MSGID_HEARTEN_COMBINE_LIST_RESP and reader.returncode == 0 then
		printLog(reader)
		self:showSupportPanel(self.touchsender)
	elseif msgid == msg_pb.MSGID_HEARTEN_COMBINE_DISMISS_RESP and reader.returncode == 0 then
		-- self:showSupportPanel(self.touchsender)
	elseif msgid == msg_pb.MSGID_HEARTEN_COMBINE_RESP and reader.returncode == 0 then
		printLog(reader)
		self:showSupportPanel(self.touchsender)
	elseif msgid == msg_pb.MSGID_HEARTEN_EQUIP_DAILYREWARDS_RESP and reader.returncode == 0 then
		g_award(reader)
		NetWorkManager.sendMsg(msg_pb.MSGID_HEARTEN_EQUIP_LIST_REQ)
	end
end

function UISupport:showSupportPanel(sender)  
	self.touchsender = sender
	self.nodes.Panel_made:hide()
	self.nodes.Panel_group:hide()
	self.nodes.Panel_overview:hide()
	self.nodes.Panel_equip:hide()
	self.nodes.Panel_team:hide()
	for i,v in ipairs(self.btns) do
		if v == sender then
            v:setBright(false)
            v:getChildren()[1]:setColor(cc.c3b(113,49,11))
        else
        	v:setBright(true)
            v:getChildren()[1]:setColor(cc.c3b(242,226,176 ))
		end
	end
	if sender == self.nodes.Button_made_friends then
		self:showPanelMade()
	elseif sender == self.nodes.Button_group then
		self:showPanelGroup()
	elseif sender == self.nodes.Button_equip then
		self.isPlay = true
		self:showPanelequip()
	elseif sender == self.nodes.Button_overview then
		self:showPanelOverview()
	end
end

function UISupport:showPanelequip()
	dump(HeartenCache.calsuit())
	self.nodes.Panel_equip:show()
	self.Panel_dish = g_seekWidgetByName(self.nodes.Panel_equip,"Panel_dish")
	self.Image_dish = g_seekWidgetByName(self.nodes.Panel_equip,"Image_dish")
	g_seekWidgetByName(self.nodes.Panel_equip,"Button_handbook",handler(self,self.openhandbook))
	-- self.Panel_star_effect = g_seekWidgetByName(self.nodes.Panel_equip,"Panel_star_effect"):show()
	-- self.Panel_star_effect:removeAllChildren()
	-- local effect = GameEffect.createEffect(self,4,227,nil,false,false)
	-- effect:addTo(self.Panel_star_effect)
	-- effect:setPosition(cc.p(self.Panel_star_effect:getContentSize().width / 2,self.Panel_star_effect:getContentSize().height / 2))
	-- effect:setAnimation(0,'animation'..HeartenCache.calsuit(),true)
	self.Panel_pan_effect = g_seekWidgetByName(self.nodes.Panel_equip,"Panel_pan_effect")
	self.Panel_pan_effect:removeAllChildren()
	local effect1 = GameEffect.createEffect(self,4,229,nil,false,false)
	effect1:addTo(self.Panel_pan_effect)
	effect1:setPosition(cc.p(self.Panel_pan_effect:getContentSize().width / 2,self.Panel_pan_effect:getContentSize().height / 2))
	effect1:setAnimation(0,'animation',true)
	dump(HeartenCache.calsuit())
	self.equips = {}
	for i = 1,4 do
		local equip = g_seekWidgetByName(self.nodes.Panel_equip,"Button_equip_"..i)
		self:addReddot(self.__cname, equip, -50, -170, function ( ... )
			return HeartenCache.reddotHeartenEquipByPos(i)
		end, 1)
		equip:setScale(1.3)
		UIBase:addTouchEventListenerWithType(equip,handler(self,self.openEquipData),nil,1.35)
		-- if i == 1 then
		-- 	equip.starRote = 180
		-- elseif i == 2 then
		-- 	equip.starRote = 270
		-- elseif i == 3 then
		-- 	equip.starRote = 360
		-- elseif i == 4 then
		-- 	equip.starRote = 90
		-- end
		equip.action = action
		table.insert(self.equips,equip)
	end
	
	self:showReddot()
	self:runActionequips()
	dump(HeartenCache.HeartenEquip)
	local isShowBox = false
	for i,v in ipairs(self.equips) do
		v:setScale(1.3)
		local Image_equip = g_seekWidgetByName(v,"Image_equip")
		g_loadTextureByCode(Image_equip,"res/icon/Support/support_equip_"..i..".png",self)
		local Text_name = g_seekWidgetByName(v,"Text_name")
		local Text_duan = g_seekWidgetByName(v,"Text_duan")
		local Image_star_bg = g_seekWidgetByName(v,"Image_star_bg")
		v.pos = i
		local star = 0
		local configid = 0
		local maxStar = 0
		if HeartenCache.HeartenEquip then
			for _i,_v in ipairs(HeartenCache.HeartenEquip) do
				if i == _v.pos then
					star = _v.star
					configid = _v.configid
				end
			end
		end
		v.star = star
		v.configid = configid
		for _i,_v in ipairs(g_tabSrc("TAB_HeartenEquipComp")) do
			if _v.Position == i then
				if _v.Amount == star then
					Text_name:setString(g_tab("TAB_Item",_v.ItemID,"s_Name"))
				end
				maxStar = _v.Amount
			end
		end
		if star < maxStar and not isShowBox then
			isShowBox = true
		end
		Text_duan:setString(string.format(g_getStrById(3802),g_getStrById(3803 + star)))
		if star == 0 then
			Image_star_bg:hide()
			g_gray(Image_equip)
			Text_duan:hide()
		else
			Image_star_bg:show()
			Text_duan:show()
			g_disGray(Image_equip)
		end
		

		-- g_setStar(v,nil,star)
		-- for j=1,5 do
		-- 	local Image_star = g_seekWidgetByName(v,"Image_star_"..j)
		-- 	if star <= 5 then
		-- 		Image_star:loadTexture('star_1.png',1)
		-- 		if j <= star then
		-- 			g_disGray(Image_star)
		-- 		else
		-- 			g_gray(Image_star)
		-- 		end
		-- 	else
		-- 		Image_star:loadTexture('star_2.png',1)
		-- 		if j+5 <= star then
		-- 			g_disGray(Image_star)
		-- 		else
		-- 			g_gray(Image_star)
		-- 			if j + 5 == 10 then
		-- 				Image_star:hide()
		-- 			end
		-- 		end
		-- 	end
		-- end
	end
	if HeartenCache.is_rewards and HeartenCache.is_rewards == 0 then
		self.nodes.Button_box:setVisible(isShowBox)
	else
		self.nodes.Button_box:setVisible(false)
	end
end

function UISupport:runActionequips(sender)
	if not self.isPlay then
		return
	end
	local rot = cc.RotateBy:create(1, 5)
	local roteEnd = cc.CallFunc:create(function ()
	
	end)
	local seq = cc.Spawn:create(rot,roteEnd)
    local action_ = cc.RepeatForever:create(seq)
    self.Image_dish:runAction(action_)
    for i,v in ipairs(self.equips) do
    	v:setScale(1.3)
    	v:loadTextureNormal("ui_support_12.png",1)
    	local rote = cc.RotateBy:create(1, -5)
	    local action = cc.RepeatForever:create(rote)
    	v:runAction(action)
    end
end

function UISupport:openEquipData(sender)
	-- sender:loadTextureNormal("ui_support_13.png",1)
	sender:setScale(1.35)
	self.isPlay = false
	-- self.Image_dish:stopAllActions()
	-- local endrote =  -self.Image_dish:getRotation() % 360 - sender.starRote
	-- if math.abs(endrote) >= 180 then
	-- 	if endrote > 0 then
	-- 		endrote = endrote - 360
	-- 	else
	-- 		endrote = endrote + 360
	-- 	end
	-- end
	-- local rot = cc.RotateBy:create(math.abs(endrote / 360),endrote)
	local rot = cc.DelayTime:create(0.01)
	local call = cc.CallFunc:create(function ()
		self.Image_dish:stopAllActions()
		for i,v in ipairs(self.equips) do
			v:stopAllActions()
		end
		g_openDlgWithName("UITipsSupportEquip",nil,{pos = sender.pos})
	end)
	local action = cc.Sequence:create(rot,call)
	self.Image_dish:runAction(action)
	-- for i,v in ipairs(self.equips) do
	-- 	local eqrote = cc.RotateBy:create(math.abs(endrote / 360),-endrote)
	-- 	local eqaction = cc.Sequence:create(eqrote)
	-- 	v:runAction(eqaction)
	-- end
end

function UISupport:openhandbook()
	g_openDlgWithName("UISupportEquipList",nil)
end
--//应援--------------------------------
function UISupport:showPanelMade()
	self.nodes.Panel_made:show()
	self.nodes.ListView_list_made:removeAllChildren()
	local heartens = {}
	for i,v in pairs(self.heartenlist) do
		table.insert(heartens, v)
	end
	printLog(heartens)	table.sort(heartens, function(a, b)
		if a.configid ~= b.configid then
			return a.configid < b.configid
		end
	end)
	for i,hearten in ipairs(heartens) do
		local Panel_beauty = self.nodes.Panel_beauty:clone()
		local Image_nature = g_seekWidgetByName(Panel_beauty, 'Image_nature')
		g_loadTextureByCode(g_seekWidgetByName(Panel_beauty, 'Image_character'), 'res/icon/Support/support_light_'..g_tab('TAB_Hearten', hearten.configid, 'Icon')..'.png',self)
		g_seekWidgetByName(Panel_beauty, 'Text_name'):setString(g_tab('TAB_Hearten', hearten.configid, 's_Name'))
		g_loadTextureByCode(Image_nature, 'res/icon/Support/support_type_'..g_tab('TAB_Hearten', hearten.configid, 'Icon')..'.png',self)
		g_seekWidgetByName(Panel_beauty, 'Text_nature'):setString(LocalData.skillModel[g_tab('TAB_Hearten', hearten.configid, 'Skill')][hearten.skilllv].s_Name)
		g_loadTextureByCode(g_seekWidgetByName(Panel_beauty, 'Image_beauty_name'), 'res/icon/Support/support_nameshow_'..g_tab('TAB_Hearten', hearten.configid, 'Icon')..'.png',self)
		g_loadTextureByCode(g_seekWidgetByName(Panel_beauty, 'Image_stay'), 'res/icon/Support/support_residual_'..g_tab('TAB_Hearten', hearten.configid, 'Icon')..'.png',self)
		self.nodes.ListView_list_made:pushBackCustomItem(Panel_beauty)
		if false then --locked
			g_seekWidgetByName(Panel_beauty, 'Panel_att'):hide()
			g_seekWidgetByName(Panel_beauty, 'Panel_lock'):show()
			g_seekWidgetByName(Panel_beauty, 'Text_introduce'):setString(g_tab('TAB_Hearten', hearten.configid, 's_Des'))
		else
			g_seekWidgetByName(Panel_beauty, 'Panel_att'):show()
			g_seekWidgetByName(Panel_beauty, 'Panel_lock'):hide()
			g_seekWidgetByName(Panel_beauty, 'Text_date_lv'):setString(string.format(g_getStrById(361), hearten.lv))
			g_seekWidgetByName(Panel_beauty, 'Text_gift_lv'):setString(string.format(g_getStrById(361), hearten.sealcount))
			g_seekWidgetByName(Panel_beauty, 'Text_skill_lv'):setString(string.format(g_getStrById(361), hearten.skilllv))
			g_seekWidgetByName(Panel_beauty, 'Text_favour_lv'):setString(string.format(g_getStrById(361), hearten.refinelv)) 
		end
		Panel_beauty.data = hearten
		Image_nature.configid = hearten.configid
		Image_nature.skilllv = hearten.skilllv
		Image_nature.unlv = true
		self.heartencos = hearten
		self:addTouchEventListenerWithType(Panel_beauty, handler(self, self.openMade))
		self:addTouchEventListenerWithType(Image_nature, handler(self, self.openDescskill))
		self:addReddot(self.__cname, Panel_beauty, -25, -42, HeartenCache.reddotHeartenEach, 1, hearten.configid)
	end
	self:addReddot(self.__cname, self.nodes.Button_date, -5, -5, HeartenCache.reddotSupportFree, 1)
	self:showReddot()
	self.nodes.Text_energy:setString(string.format(g_getStrById(1433), self.free_count, g_getVipCount(200001)))
	self:addTouchEventListenerWithType(self.nodes.Button_date, handler(self, self.beautyMade))
	self.onekey = true
	self.nodes.CheckBox_choice:setSelected(true)
	self:addTouchEventListenerWithType(self.nodes.CheckBox_choice, handler(self, self.onekeyMade))
end 

function UISupport:update()
	if self.nodes.Panel_made:isVisible() then
		if HeartenCache.free_time + g_tab('TAB_GlobleValue', 10103, 'Value') - g_server_time <= 0 then
			if self.copytext then
				self.copytext:hide()
			else
				self.nodes.Text_countdown:hide()
			end
		else
			if self.copytext then
				self.copytext:show()
				self.copytext:setString(string.format(g_getStrById(1803), g_getLeaveTimeH(HeartenCache.free_time + g_init_zone_time + g_tab('TAB_GlobleValue', 10103, 'Value') - g_server_time)))
			else
				self.copytext = g_createRichLabelByCopy(self.nodes.Text_countdown, string.format(g_getStrById(1803), g_getLeaveTimeH(HeartenCache.free_time + g_init_zone_time + g_tab('TAB_GlobleValue', 10103, 'Value') - g_server_time)))
			end
		end
	end
end

function UISupport:beautyMade() --约会
	if self.free_count > 0 then
		local canup = false
		for k,hearten in pairs(HeartenCache.hearten) do
			for i,level in pairs(g_tabSrc('TAB_HeartenLevel')) do
				if level.HeartenID == hearten.configid and hearten.lv < level.Lv then
					canup = true
				end
			end
		end
		if canup then
			g_need_sync_heroinfo = true
			if self.onekey == true then
				NetWorkManager.sendMsg(msg_pb.MSGID_HEARTEN_AUTO_REQ)
			else
				NetWorkManager.sendMsg(msg_pb.MSGID_HEARTEN_FREE_REQ)
			end
		else
			g_showTipsById(3441)
		end
	else
		g_showTipsById(1720)
	end
end

function UISupport:onekeyMade()
	if self.onekey == false  then
		self.onekey = true        
	else
		self.onekey = false 
	end
end

function UISupport:openMade(sender)
	for i,v in pairs(self.heartenlist) do
		if v.configid == sender.data.configid then
			g_openDlgWithName('UISupportMain', DlgManager._ui, {support = v})
			break
		end
	end
end

function UISupport:openDescskill(sender)
	for i,v in ipairs(g_tabSrc('TAB_HeartenSkill')) do
		if v.GroupID == g_tab('TAB_Hearten', sender.configid, 'Skill') and v.Level == sender.skilllv then
			self.heartSkill = v
			break
		end
	end
	dump(LocalData.skillModel[self.heartSkill.GroupID][self.heartSkill.Level].id)
	if sender.unlv then
		g_openDlgWithName("UITipsSkill",DlgManager._border,{LocalData.skillModel[self.heartSkill.GroupID][self.heartSkill.Level].id, sender.skilllv})
	else
		g_openDlgWithName("UITipsSkill",DlgManager._border,{LocalData.skillModel[self.heartSkill.GroupID][self.heartSkill.Level].id, sender.skilllv, 999})
	end
end

--//后宅--------------------------------
function UISupport:showPanelGroup()
	self.nodes.Panel_group:show()
	self.nodes.ListView_show_made:removeAllChildren()
	for i,v in ipairs(g_tabSrc('TAB_Hearten')) do
		local havedone = false
		for ii,vv in pairs(self.heartenlist) do
			if vv.configid == v.id then
				havedone = true
				break
			end
		end
		if v.ActIcon == 1  or (table.indexOf(ActivityCache.gethandbookData(),v.id) and not havedone) then

		else
			local Panel_beauty = self.nodes.Panel_beauty:clone()
			local Image_nature = g_seekWidgetByName(Panel_beauty, 'Image_nature')
			if havedone then
				g_loadTextureByCode(g_seekWidgetByName(Panel_beauty, 'Image_character'), 'res/icon/Support/support_light_'..g_tab('TAB_Hearten', v.id, 'Icon')..'.png',self)
				g_loadTextureByCode(g_seekWidgetByName(Panel_beauty, 'Image_bg'), 'res/icon/Support/support_show_bg.png',self)
				g_loadTextureByCode(g_seekWidgetByName(Panel_beauty, 'Image_stay'), 'res/icon/Support/support_residual_'..g_tab('TAB_Hearten', v.id, 'Icon')..'.png',self)
			else
				g_loadTextureByCode(g_seekWidgetByName(Panel_beauty, 'Image_character'), 'res/icon/Support/support_'..g_tab('TAB_Hearten', v.id, 'Icon')..'.png',self)
				g_loadTextureByCode(g_seekWidgetByName(Panel_beauty, 'Image_bg'), 'res/icon/Support/support_show_mask.png',self)
				g_loadTextureByCode(g_seekWidgetByName(Panel_beauty, 'Image_stay'), 'res/icon/Support/support_residual_mask_'..g_tab('TAB_Hearten', v.id, 'Icon')..'.png',self)
			end
			g_loadTextureByCode(g_seekWidgetByName(Panel_beauty, 'Image_beauty_name'), 'res/icon/Support/support_nameshow_'..g_tab('TAB_Hearten', v.id, 'Icon')..'.png',self)
			g_seekWidgetByName(Panel_beauty, 'Text_name'):setString(g_tab('TAB_Hearten', v.id, 's_Name'))
			g_loadTextureByCode(Image_nature, 'res/icon/Support/support_type_'..g_tab('TAB_Hearten', v.id, 'Icon')..'.png',self)
			g_seekWidgetByName(Panel_beauty, 'Text_nature'):setString(LocalData.skillModel[g_tab('TAB_Hearten', v.id, 'Skill')][1].s_Name)
			g_seekWidgetByName(Panel_beauty, 'Panel_att'):hide()
			g_seekWidgetByName(Panel_beauty, 'Panel_lock'):show()
			g_seekWidgetByName(Panel_beauty, 'Text_access'):setString(string.format(g_getStrById(1436), v.s_Open))
			g_seekWidgetByName(Panel_beauty, 'Text_introduce'):setString(v.s_Des)
			Panel_beauty.configid = v.id
			Image_nature.configid = v.id
			local maxHeart = {}
			local sameid = false
			for m,n in ipairs(g_tabSrc('TAB_HeartenLevel')) do
				if n.HeartenID == v.id then
					maxHeart = n
					sameid = true
				elseif sameid then
					break
				end
			end
			Image_nature.skilllv = maxHeart.MaxSkillLv
			Image_nature.lock = 1
			self.nodes.ListView_show_made:pushBackCustomItem(Panel_beauty)
			self:addTouchEventListenerWithType(Panel_beauty, handler(self, self.openGroup))
			self:addTouchEventListenerWithType(Image_nature, handler(self, self.openDescskill))
		end
	end
	local waitModel = self.nodes.Panel_stay:clone()
	self:addTouchEventListenerWithType(waitModel, function()
		g_showTipsById(2352)
	end)
	self.nodes.ListView_show_made:pushBackCustomItem(waitModel)
end

function UISupport:openGroup(sender)
	-- print('======sender.configid=:', sender.configid)
	-- for i,v in pairs(self.heartenlist) do
	-- 	if v.configid == sender.configid then
			g_openDlgWithName('UISupportMain', DlgManager._ui, {support = {configid = sender.configid}, look = true})
	-- 		break
	-- 	end
	-- end
end

--//加成         --------------------------------
function UISupport:showPanelOverview()
	self.nodes.Panel_overview:show()
	local attrtotl = {}
	local baseattr 	= {}
	local upprattr 	= {}
	local upprattrTemp = {}
	local func1 = function(hearten)
		for i,v in pairs(g_tabSrc('TAB_HeartenLevel')) do
			if v.HeartenID == hearten.configid then
				if v.Lv == hearten.lv then 
					return v
				end
			end
		end
	end
	for i,hearten in pairs(self.heartenlist) do
		-- printLog(hearten)
		if hearten.configid ~= 999 then
			local heartenCfg = func1(hearten)
			local attribute = table.clone(heartenCfg.u_Attribute)
			
			-- dump(attribute)
			for i,v in ipairs(attribute) do
				attrtotl[v[1]] = attrtotl[v[1]] or 0
				attrtotl[v[1]] = attrtotl[v[1]] + v[2]
			end
			for j,k in ipairs(heartenCfg.u_GrowUpAttribute) do
				attrtotl[k[1]] = attrtotl[k[1]] or 0
				if #heartenCfg.u_Material == 0 then
					attrtotl[k[1]] = attrtotl[k[1]] + k[2]
				else
					attrtotl[k[1]] = attrtotl[k[1]] + math.floor(hearten.exp / heartenCfg.Exp * k[2])
				end
			end
			for i,v in ipairs(g_tabSrc('TAB_HeartenRefine')) do
				if v.HeartenID == hearten.configid and v.Lv <= hearten.refinelv then
					if #v.u_Attribute > 0 then
						upprattrTemp[v.u_Attribute[1]] = upprattrTemp[v.u_Attribute[1]] or 0
						upprattrTemp[v.u_Attribute[1]] = upprattrTemp[v.u_Attribute[1]] + v.u_Attribute[2] 
						-- dump(v.u_Attribute)
					end
				end
			end

			for i,hert in pairs(g_tabSrc('TAB_Hearten')) do
				if hert.id == hearten.configid then
					local skillAttr = g_tab("TAB_Item", hert.HolySeal, 'u_AttributeID')
					for i,v in ipairs(skillAttr) do
						attrtotl[v[1]] = attrtotl[v[1]] or 0
						attrtotl[v[1]] = attrtotl[v[1]] + v[2] * hearten.sealcount
					end
				end
			end
		end
	end
	local equipattri = {}
	if HeartenCache.HeartenEquip then
		for i,v in ipairs(HeartenCache.HeartenEquip) do
			for _i,_v in ipairs(g_tabSrc( "TAB_HeartenEquipComp")) do
				if v.configid == _v.ItemID and v.star == _v.Amount and _v.Amount ~= 0 then
					for k,m in ipairs(_v.u_Attributes) do
						equipattri[m[1]] = equipattri[m[1]] or 0
						equipattri[m[1]] = equipattri[m[1]] + m[2]
					end
				end
			end
		end
	end
	for i,v in ipairs(g_tabSrc("TAB_HeartenEquipSuite")) do
		if v.Amount == HeartenCache.calsuit() and #v.u_Attributes[1] > 0 then
			for _i,_v in ipairs(v.u_Attributes) do
				equipattri[_v[1]] = equipattri[_v[1]] or 0
				equipattri[_v[1]] = equipattri[_v[1]] + _v[2]
			end
		end
	end

	for k,v in pairs(attrtotl) do
		table.insert(baseattr, {k, v})
	end
	for k,v in pairs(upprattrTemp) do
		table.insert(upprattr, {k,v})
	end
	local equipSuit = 1
	local calequipSuit = 1
	if HeartenCache.calsuit() and HeartenCache.calsuit() ~= 0 then
		equipSuit = g_tab("TAB_HeartenEquipSuite",HeartenCache.calsuit(),"u_Appointment")[1]
		calequipSuit = (tonumber(equipSuit) / 10000) + 1
	end
	for i,v in ipairs(baseattr) do
		v[2] = v[2] * calequipSuit
	end
	local equiptotal = {}
	for i,v in pairs(equipattri) do
		local data = {}
		data[1] = data[1] or i
		data[2] = data[2] or v
		table.insert(equiptotal,data)
	end
	self:stopAllActions()
	self.nodes.ListView_base:removeAllChildren()
	self.nodes.ListView_likability:removeAllChildren()
	self.nodes.ListView_equip:removeAllChildren()
	g_createListViewItem(self, self.nodes.ListView_base, 3, baseattr, self.nodes.Panel_attribute, handler(self, self.drawattr), #baseattr)
	g_createListViewItem(self, self.nodes.ListView_likability, 3, upprattr, self.nodes.Panel_attribute, handler(self, self.drawattr), #upprattr)
	g_createListViewItem(self, self.nodes.ListView_equip, 3, equiptotal, self.nodes.Panel_attribute, handler(self, self.drawattr), #equiptotal)
end

function UISupport:drawattr(item)
	local v = item.data
	local Image_attribute = g_seekWidgetByName(item, 'Image_attribute')
	g_loadTextureByCode(Image_attribute,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",v[1],"Icon")..".png",self)
	local Text_attribute = g_seekWidgetByName(item, 'Text_attribute')
	local Text_attribute_num = g_seekWidgetByName(item, 'Text_attribute_num')
	Text_attribute:setString(g_tab("TAB_Attribute",v[1],"s_Describe"))
	-- local equipSuit = 1
	-- local calequipSuit = 1
	-- if HeartenCache.calsuit() and HeartenCache.calsuit() ~= 0 then
	-- 	equipSuit = g_tab("TAB_HeartenEquipSuite",HeartenCache.calsuit(),"u_Appointment")[1]
	-- 	calequipSuit = (tonumber(equipSuit) / 10000) + 1
	-- end
    if g_tab("TAB_Attribute",v[1],"Percent") == 2 then
        Text_attribute_num:setString("+"..(v[2]/100)   .."%")
    else
        Text_attribute_num:setString("+"..math.floor(v[2]) )    
    end
end

return UISupport