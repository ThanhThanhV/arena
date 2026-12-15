--
-- Author: lxx
-- Date: 2019-03-05 17:09:22
-- 神兽试炼
local UIMythBoss = class("UIMythBoss", UIBase)


function UIMythBoss:onInit()
	NetWorkManager.sendMsg(msg_pb.MSGID_BOSS_INFO_REQ)  -- 请求boss

	if g_main_home_title then
		g_main_home_title:hide()
	end

	self.csbPath = "res/ccs/UIMythBoss.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Text_title")
	g_seekWidgetByName(self._root,"Text_challenge")
	g_seekWidgetByName(self._root,"Text_info")
	g_seekWidgetByName(self._root,"Text_noplayer")
	g_seekWidgetByName(self._root,"Text_shop")


	g_seekWidgetByName(self._root, "Button_back", handler(self, self.closeFunc))
	self.Image_bg = g_seekWidgetByName(self._root, "Image_bg")
	self.Image_hero_icon = g_seekWidgetByName(self._root, "Image_hero_icon")
	self.Image_defeat = g_seekWidgetByName(self._root, "Image_defeat")
	self.Button_fight = g_seekWidgetByName(self._root, "Button_fight", handler(self, self.fightFunc))

	self.Button_info = g_seekWidgetByName(self._root, "Button_info", handler(self, self.openInfoFunc))
	self.Panel_effect_hero = g_seekWidgetByName(self._root,"Panel_effect_hero")
	self.Panel_goods_item = g_seekWidgetByName(self._root, "Panel_goods_item")
	self.ListView_reward = g_seekWidgetByName(self._root, "ListView_reward")

	self.btn = {}
	self.btn[1] = g_seekWidgetByName(self._root, "Panel_easy", handler(self, self.chooseType))
	self.btn[1].Image = g_seekWidgetByName(self.btn[1], "Image_Easy")
	self.btn[1].Image_lock = g_seekWidgetByName(self.btn[1], "Image_Easylock")
	self.btn[1].Text = g_seekWidgetByName(self.btn[1], "Text_Easy")

	self.btn[2] = g_seekWidgetByName(self._root, "Panel_hard", handler(self, self.chooseType))
	self.btn[2].Image = g_seekWidgetByName(self.btn[2], "Image_Hard")
	self.btn[2].Image_lock = g_seekWidgetByName(self.btn[2], "Image_Hardlock")
	self.btn[2].Text = g_seekWidgetByName(self.btn[2], "Text_Hard")


	self.btn[3] = g_seekWidgetByName(self._root,"Panel_nightmare",handler(self,self.chooseType))
	self.btn[3].Image = g_seekWidgetByName(self.btn[3], "Image_nightmare")
	self.btn[3].Image_lock = g_seekWidgetByName(self.btn[3], "Image_nightmarelock")
	self.btn[3].Text = g_seekWidgetByName(self.btn[3], "Text_nightmare")

	self.Image_hero_icon = g_seekWidgetByName(self._root, "Image_hero_icon"):hide()
	self.Image_defeat = g_seekWidgetByName(self._root, "Image_defeat"):hide()
	self.Text_reward = g_seekWidgetByName(self._root, "Text_reward")
	self.Text_open_level = g_seekWidgetByName(self._root, "Text_open_level")
	self.Text_fight = g_seekWidgetByName(self._root, "Text_fight")
	self.Text_Endtime = g_seekWidgetByName(self._root, "Text_Endtime")
	self.Panel_effect_ground = g_seekWidgetByName(self._root, "Panel_effect_ground")
	self.Panel_effect_bg = g_seekWidgetByName(self._root, "Panel_effect_bg")
	self.Image_rule = g_seekWidgetByName(self._root, "Image_rule", handler(self, self.ruleFunc))
	self.Button_shop = g_seekWidgetByName(self._root, "Button_shop", handler(self, self.toShopFunc))
	self.Image_lock = g_seekWidgetByName(self.btn[2], "Image_lock")
	self.Image_lock:setVisible(not g_checkFuncOpen(85, false))

	self.Image_lock = g_seekWidgetByName(self.btn[3], "Image_lock")
	self.Image_lock:setVisible(not g_checkFuncOpen(89, false))
	self.Button_indent = g_seekWidgetByName(self._root,"Button_indent", handler(self, self.showInfo))
	self.Image_indent = g_seekWidgetByName(self._root,"Image_indent")
	self.Image_headBg = g_seekWidgetByName(self._root, "Image_headBg", handler(self, self.openInfoFunc))
	self.Image_item_bg = g_seekWidgetByName(self._root, "Image_item_bg", handler(self, self.openInfoFunc))
	self.Image_noplayer = g_seekWidgetByName(self._root, "Image_noplayer")
	self.Text_clear_tips  =g_seekWidgetByName(self._root,"Text_clear_tips")

end

function UIMythBoss:showInfo()
	if self.Image_indent:getScaleX() == -1 then
		self._actions:play("hide_info",false)
		self.Image_indent:setScaleX(1)
	else
		self._actions:play("show_info",false)
		self.Image_indent:setScaleX(-1)
	end
end

function UIMythBoss:ruleFunc( ... )
	g_openDlgWithName("UIGuildRule", nil, {2})
end

function UIMythBoss:toShopFunc()
	g_openDlgWithName("UIShop",nil,{8})
end

function UIMythBoss:chooseType(sender)
	if sender:getName() == "Panel_easy" then
		self.btn[1].Image:show()
		self.btn[1].Image_lock:hide()
		self.btn[1].Text:setColor(cc.c3b(255,255,255))
		self.btn[2].Image:hide()
		self.btn[2].Image_lock:show()
		self.btn[2].Text:setColor(cc.c3b(61,65,76))

		self.btn[3].Image:hide()
		self.btn[3].Image_lock:show()
		self.btn[3].Text:setColor(cc.c3b(61,65,76))

		self.isDifficulty = 1

		self:updateUI(self.easyBossIndex)
		self.Panel_effect_ground:removeAllChildren()
		self.Panel_effect_bg:removeAllChildren()
	elseif sender:getName() == "Panel_hard" then
		if not g_checkFuncOpen(85) then
			return
		end

		self.btn[1].Image:hide()
		self.btn[1].Image_lock:show()
		self.btn[1].Text:setColor(cc.c3b(61,65,76))
		self.btn[2].Image:show()
		self.btn[2].Image_lock:hide()
		self.btn[2].Text:setColor(cc.c3b(255,255,255))

		self.btn[3].Image:hide()
		self.btn[3].Image_lock:show()
		self.btn[3].Text:setColor(cc.c3b(61,65,76))

		self.isDifficulty = 2
		
		self:updateUI(self.hardBossIndex)
		self.Panel_effect_ground:removeAllChildren()
		local effect = g_playUIeffect(1131, nil, nil, true, -1)
		effect:setPosition(self.Panel_effect_ground:getContentSize().width/2, self.Panel_effect_ground:getContentSize().height/2)
		self.Panel_effect_ground:addChild(effect)

		self.Panel_effect_bg:removeAllChildren()
		local effect = g_playUIeffect(1182, nil, nil, true, -1)
		effect:setPosition(self.Panel_effect_bg:getContentSize().width/2, self.Panel_effect_bg:getContentSize().height/2)
		self.Panel_effect_bg:addChild(effect)

	elseif sender:getName() == "Panel_nightmare" then
		if not g_checkFuncOpen(89) then
			return
		end

		self.btn[1].Image:hide()
		self.btn[1].Image_lock:show()
		self.btn[1].Text:setColor(cc.c3b(61,65,76))

		self.btn[2].Image:hide()
		self.btn[2].Image_lock:show()
		self.btn[2].Text:setColor(cc.c3b(61,65,76))
		self.btn[3].Image:show()
		self.btn[3].Image_lock:hide()
		self.btn[3].Text:setColor(cc.c3b(255,255,255))

		self.isDifficulty = 3
		self:updateUI(self.nightmareBossIndex)
		self.Panel_effect_ground:removeAllChildren()
		local effect = g_playUIeffect(1131, nil, nil, true, -1)
		effect:setPosition(self.Panel_effect_ground:getContentSize().width/2, self.Panel_effect_ground:getContentSize().height/2)
		self.Panel_effect_ground:addChild(effect)

		self.Panel_effect_bg:removeAllChildren()
		local effect = g_playUIeffect(1182, nil, nil, true, -1)
		effect:setPosition(self.Panel_effect_bg:getContentSize().width/2, self.Panel_effect_bg:getContentSize().height/2)
		self.Panel_effect_bg:addChild(effect)
	end
end

function UIMythBoss:fightFunc()
	print("发起挑战")
	g_openDlgWithName("UILineup", nil, {6, self.curBossIndex})
	-- NetWorkManager.sendMsg(msg_pb.MSGID_BOSS_CHALLENGE_REQ)
end

function UIMythBoss:returnUI()
	--重新请求
	NetWorkManager.sendMsg(msg_pb.MSGID_BOSS_INFO_REQ)
end

function UIMythBoss:updateUI(bossIndex)
	self.curBossIndex = bossIndex
	local bossData = g_tab("TAB_MythBoss", bossIndex)
    if not g_isFileExist("res/body/body_".. bossData.ShowMonster ..".csb") then
		g_loadTextureByCode(self.Image_hero_icon,string.format("res/icon/hero/hero_body_%d.png", bossData.ShowMonster),self)
		self.Image_hero_icon:ignoreContentAdaptWithSize(true)
 		self.Image_hero_icon:show()
    	self.Panel_effect_hero:hide()
    else
 		self.Image_hero_icon:hide()
 		self.Panel_effect_hero:show()
 		self.Panel_effect_hero:removeAllChildren()
 		local size = self.Panel_effect_hero:getContentSize()
		self.Panel_effect_hero.bodyEffect = g_playBodyAni(bossData.ShowMonster)
		self.Panel_effect_hero.bodyEffect:setAnchorPoint(0.5,0.5)
		self.Panel_effect_hero.bodyEffect:setPosition(cc.p(size.width/2,0))
		self.Panel_effect_hero:addChild(self.Panel_effect_hero.bodyEffect)
    end

    self.Text_clear_tips:setString(bossData.s_TipS)
	
	self.process = g_player.boss_process

	self.Text_open_level:hide()
	local outColor1 = cc.c3b(58,58,58)
	local outColor2 = cc.c3b(139,105,20)
	if self.isDifficulty == 2 then--困难模式
		self.Text_reward:setString(g_getStrById(837))
		if self.process >= 2 then
			g_gray(self.Image_hero_icon)
			self.Image_defeat:show()
			self.Text_fight:setString(g_getStrById(764))

			self.Button_fight:setBright(false)
			self.Button_fight:setTouchEnabled(false)
			-- self.Text_fight:enableOutline(outColor1,1)
		else
			g_disGray(self.Image_hero_icon)
			self.Image_defeat:hide()
			if self.process >= 1 then
				self.Text_fight:setString(g_getStrById(689))
				self.Button_fight:setBright(true)
				self.Button_fight:setTouchEnabled(true)
				-- self.Text_fight:enableOutline(outColor2,1)
			else
				self.Text_open_level:show()
				self.Text_open_level:setString(g_getStrById(690))
				self.Text_fight:setString(g_getStrById(689))
				self.Button_fight:setBright(false)
				self.Button_fight:setTouchEnabled(false)
				-- self.Text_fight:enableOutline(outColor1,1)
			end
		end

		table.sort( self.hardBossNote, function( a,b )
			return a.power < b.power
		end )
		local playerInfo = self.hardBossNote[1]
		if playerInfo then
			self.Image_headBg:show()
			self.Image_noplayer:hide()
			local Image_head = g_seekWidgetByName(self.Image_headBg, "Image_head")
			local Text_lv = g_seekWidgetByName(self.Image_headBg, "Text_lv")
			local Text_playername = g_seekWidgetByName(self.Image_headBg, "Text_playername")
			g_setPlayerIcon(self,Image_head, playerInfo.configid, playerInfo.headframe)
			Text_lv:setString(playerInfo.lv)
			Text_playername:setString(playerInfo.name)
		else
			self.Image_headBg:hide()
			self.Image_noplayer:show()
		end

	elseif self.isDifficulty == 1 then--简单模式
		self.Text_open_level:hide()
		self.Text_reward:setString(g_getStrById(836))
		if self.process >= 1 then
			g_gray(self.Image_hero_icon)
			self.Image_defeat:show()
			self.Text_fight:setString(g_getStrById(764))
			self.Button_fight:setBright(false)
			self.Button_fight:setTouchEnabled(false)
			-- self.Text_fight:enableOutline(outColor1,1)
		else
			g_disGray(self.Image_hero_icon)
			self.Image_defeat:hide()
			self.Text_fight:setString(g_getStrById(689))
			self.Button_fight:setBright(true)
			self.Button_fight:setTouchEnabled(true)
			-- self.Text_fight:enableOutline(outColor2,1)
		end

		table.sort( self.easyBossNote, function( a,b )
			return a.power < b.power
		end )
		local playerInfo = self.easyBossNote[1]
		if playerInfo then
			self.Image_headBg:show()
			self.Image_noplayer:hide()
			local Image_head = g_seekWidgetByName(self.Image_headBg, "Image_head")
			local Text_lv = g_seekWidgetByName(self.Image_headBg, "Text_lv")
			local Text_playername = g_seekWidgetByName(self.Image_headBg, "Text_playername")
			g_setPlayerIcon(self,Image_head, playerInfo.configid, playerInfo.headframe)
			Text_lv:setString(playerInfo.lv)
			Text_playername:setString(playerInfo.name)
		else
			self.Image_headBg:hide()
			self.Image_noplayer:show()
		end
	elseif self.isDifficulty == 3 then--噩梦模式
		self.Text_open_level:hide()
		self.Text_reward:setString(g_getStrById(1536))
		if self.process >= 3 then
			g_gray(self.Image_hero_icon)
			self.Image_defeat:show()
			self.Text_fight:setString(g_getStrById(764))
			self.Button_fight:setBright(false)
			self.Button_fight:setTouchEnabled(false)
			-- self.Text_fight:enableOutline(outColor1,1)
		else
			g_disGray(self.Image_hero_icon)
			self.Image_defeat:hide()
			if self.process >= 2 then
				self.Text_fight:setString(g_getStrById(689))
				self.Button_fight:setBright(true)
				self.Button_fight:setTouchEnabled(true)
				-- self.Text_fight:enableOutline(outColor2,1)
			else
				self.Text_open_level:show()
				self.Text_open_level:setString(g_getStrById(1535))
				self.Text_fight:setString(g_getStrById(689))
				self.Button_fight:setBright(false)
				self.Button_fight:setTouchEnabled(false)
				-- self.Text_fight:enableOutline(outColor1,1)
			end
		end

		table.sort( self.nightmareBossNote, function( a,b )
			return a.power < b.power
		end )
		local playerInfo = self.nightmareBossNote[1]
		if playerInfo then
			self.Image_headBg:show()
			self.Image_noplayer:hide()
			local Image_head = g_seekWidgetByName(self.Image_headBg, "Image_head")
			local Text_lv = g_seekWidgetByName(self.Image_headBg, "Text_lv")
			local Text_playername = g_seekWidgetByName(self.Image_headBg, "Text_playername")
			g_setPlayerIcon(self,Image_head, playerInfo.configid, playerInfo.headframe)
			Text_lv:setString(playerInfo.lv)
			Text_playername:setString(playerInfo.name)
		else
			self.Image_headBg:hide()
			self.Image_noplayer:show()
		end
	end

	--奖励
	self.ListView_reward:removeAllItems()
	for k,v in pairs(bossData.u_ShowDrop) do
		local item = self.Panel_goods_item:clone()
		g_creatItem(nil, item, v[1])
		local Text_num = g_seekWidgetByName(item, "Text_num")
		Text_num:setString(v[2])
		self.ListView_reward:pushBackCustomItem(item)
	end

end


function UIMythBoss:openInfoFunc()--攻略
	print("攻略",self.curBossIndex)
	if self.curBossIndex == self.easyBossIndex then
		g_openDlgWithName("UIMythBosslist", nil, {bossIndex = self.easyBossIndex, note = self.easyBossNote, isEasy = 1})
	elseif self.curBossIndex == self.hardBossIndex then
		g_openDlgWithName("UIMythBosslist", nil, {bossIndex = self.hardBossIndex, note = self.hardBossNote, isEasy = 2})
	else
		g_openDlgWithName("UIMythBosslist", nil, {bossIndex = self.nightmareBossIndex, note = self.nightmareBossNote, isEasy = 3})
	end	
end


function UIMythBoss:update()
	if self.reset_time then
		local time = g_getTimeLoadString(self.reset_time)
		self.Text_Endtime:setString(g_getStrById(356)..time)
	else
		self.Text_Endtime:setString("")
	end
	
end


function UIMythBoss:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_BOSS_INFO_RESP then
		if reader.returncode == 0 then
			printLog(reader)
			self.Image_hero_icon:show()
			self.easyBossIndex = nil
			self.hardBossIndex = nil
			-- printLog(reader.boss)
			for i,v in ipairs(reader.boss) do
				local bossId = v.configid
				local bossNote = v.note
				if g_tab("TAB_MythBoss", bossId, "Difficulty") == 1 then
					self.easyBossIndex = bossId
					self.easyBossNote = bossNote or {}
				elseif g_tab("TAB_MythBoss", bossId, "Difficulty") == 2 then
					self.hardBossIndex = bossId
					self.hardBossNote = bossNote or {}
				elseif g_tab("TAB_MythBoss", bossId, "Difficulty") == 3 then
					self.nightmareBossIndex = bossId
					self.nightmareBossNote = bossNote or {}
				end
			end

			if self.curBossIndex then
				self:updateUI(self.curBossIndex)
			else
				if g_player.boss_process == 2 and g_checkFuncOpen(89,false) then
					self:chooseType(self.btn[3]) 
				elseif g_player.boss_process == 1 and g_checkFuncOpen(85,false) then
					self:chooseType(self.btn[2]) 
				else
					self:chooseType(self.btn[1])  
				end
			end

			self.reset_time = reader.reset_time

		end
	
	elseif msgid == msg_pb.MSGID_BOSS_CHALLENGE_RESP then
		if reader.returncode == 0 then
			local fightdes = g_getStrById(578)
			local args = {
				battteData = {reader.data},
				parentUI = self,
				isReplay = false,
				award = reader.award,
				fightDes = fightdes,
				otherReward = otherReward,
				otherData = otherData
			}

			g_showFightUI(args)
		end
	end

end


function UIMythBoss:closeFunc( )
	self:close()
	if g_main_home_title then
		g_main_home:show()
		g_main_home_title:show()
	end	
end


return UIMythBoss