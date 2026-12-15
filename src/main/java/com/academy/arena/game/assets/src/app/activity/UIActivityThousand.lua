local UIActivityThousand = class("UIActivityThousand",ActBase)

function UIActivityThousand:uiInit()
	self.csbPath = 'res/ccs/UIActivityThousand.csb'
    self:createNode()
    self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
    self:addTouchEventListenerWithType(self.nodes.Button_ques, function()
    	g_openDlgWithName("UIRule",nil,{91})
	end)
	self:addTouchEventListenerWithType(self.nodes.Button_probability,handler(self,self.openProbability))
    self.reader 		= ActivityCache.datacaches[self.gmid]
    self.thousanddata = {}
	self.thousanddata.lvindex = self.reader.lvindex
	self.thousanddata.cardconfigid = {}
	for i,v in ipairs(self.reader.cardconfigid) do
		table.insert(self.thousanddata.cardconfigid, v)
	end
	self.thousanddata.indexState = {}
	for i,v in ipairs(self.reader.indexState) do
		table.insert(self.thousanddata.indexState, v)
	end
	self.isJump = false
	if GameUserDefault.getString('thousand_jp_'..g_player.id) ~= "" and GameUserDefault.getString('thousand_jp_'..g_player.id) == "1" then
        self.isJump = true
    end
    self.CheckBox_skip = g_seekWidgetByName(self._root,"CheckBox_skip",handler(self,self.jumpAction))
    self.CheckBox_skip:setSelected(self.isJump)
	self:drawAcUI()
end

function UIActivityThousand:openProbability()
	g_openDlgWithName("UIProbability",nil,{chooseType = 6008})
end

function UIActivityThousand:jumpAction()
	self.isJump = not self.isJump
    if self.isJump then
        GameUserDefault.setString('thousand_jp_'..g_player.id,"1")
    else
        GameUserDefault.setString('thousand_jp_'..g_player.id,"0")    
    end
end

function UIActivityThousand:playWindowsActions()
	for i=1,3 do
		self.nodes['Panel_draw_'..i].initx = self.nodes['Panel_draw_'..i]:getPositionX()
	end
	if self._actions and self.needPlayUIAction then
		self._actions:play("windows_action",false)
	end
end

function UIActivityThousand:drawAcUI()
	self.nodes.Text_tips:setString(string.format(g_getStrById(3467), self.thousanddata.lvindex))
	if g_player.lv < self.thousanddata.lvindex then
		self.nodes.Text_tips_1:setString(string.format('(%s)', g_getStrById(1877)))
		self.nodes.Text_tips_1:setColor(g_convertColor('EC634A'))
	else
		self.nodes.Text_tips_1:setString(string.format('(%s)', g_getStrById(561)))
		self.nodes.Text_tips_1:setColor(g_convertColor('00D300'))
	end
	local lotnum = 0
	for i,v in ipairs(self.thousanddata.indexState) do
		if v > 0 then
			lotnum = lotnum + 1
		end
	end
	self.lotnum = lotnum
	for i,v in ipairs(g_tabSrc('TAB_Thousand')) do
		if v.Level == self.thousanddata.lvindex then
			self.nodes.text_lun:setString(i)
			self.nodes.text_chou:setString(1020 - (i - 1) * 30 - lotnum * 10)
			break
		end
	end
	self.nodes.Image_text_3:setPositionX(20 + self.nodes.text_chou:getPositionX() + self.nodes.text_chou:getContentSize().width + self.nodes.Image_text_3:getContentSize().width / 2)
	for i,v in ipairs(self.thousanddata.indexState) do
		local Panel_draw = self.nodes.Panel_draw:clone()
		local Text_info = g_seekWidgetByName(Panel_draw, 'Text_info')
		local Button_draw = g_seekWidgetByName(Panel_draw, 'Button_draw')
		local Panel_card = g_seekWidgetByName(Panel_draw, 'Panel_card')
		local Button_get = g_seekWidgetByName(Panel_draw, 'Button_get')
		local Button_can_draw = g_seekWidgetByName(Panel_draw, 'Button_can_draw')
		local Text_get = g_seekWidgetByName(Panel_draw, 'Text_get')
		local Panel_draw_effect = g_seekWidgetByName(Panel_draw, 'Panel_draw_effect')
		local Image_more = g_seekWidgetByName(Panel_draw, 'Image_more'):hide()
		Panel_draw_effect:removeAllChildren()
		Button_get.index = i
		Button_get:setName("Button_get_"..i)
		Button_can_draw.index = i
		if v > 0 then
			Text_info:show()
			Text_info.index = i
			self:addTouchEventListenerWithType(Text_info, handler(self, self.showHeroInfo))
			Panel_card:show()
			Panel_card.index = i
			self:addTouchEventListenerWithType(Panel_card, handler(self, self.showTenInfo))
			for j=1+(i-1) * 10, i*10 do
				if self.thousanddata.cardconfigid[j] and self.thousanddata.cardconfigid[j] > 0 then
					local heroinfo = g_tab("TAB_Hero", self.thousanddata.cardconfigid[j])
					if heroinfo.InitialStar == 5 then
						if heroinfo.IsCoreHero == 1 then
							Image_more:show()
						end
						local Image_race_type = g_seekWidgetByName(Panel_card, 'Image_race_type')
						Image_race_type:loadTexture("common_"..(heroinfo.HeroRace + 32)..".png",1)
						local Image_hero = g_seekWidgetByName(Panel_card, 'Image_hero')
						g_loadTextureByCode(Image_hero,"res/icon/HeroRewardHead/herorewardhead_"..LocalData.getHeroBaseInfo(self.thousanddata.cardconfigid[j],heroinfo.InitialStar).PictureID..".png",self)
						local Text_hero_name = g_seekWidgetByName(Panel_card, 'Text_hero_name')
						Text_hero_name:setString(heroinfo.s_Name)
						Text_info.configid = self.thousanddata.cardconfigid[j]
					end
				end
			end
			if g_player.lv < self.thousanddata.lvindex then
				Button_can_draw:show()
				Button_get:hide()

				self:addTouchEventListenerWithType(Button_can_draw, handler(self, self.getReward))
			else
				Button_get:show()
				Button_can_draw:hide()
				Text_get:setString(g_getStrById(138))
				if g_manager:find("UIWeakGuide") and i ==1 then
					g_closeDlgWithName("UIWeakGuide")
					g_main_task_id = 0
				end
				self:remReddot(Button_get)
				if lotnum == 3 then
					self:addReddot(self.__cname, Button_get, -10, -10, nil, 1, nil, nil, 'noinsert')
				end
				self:addTouchEventListenerWithType(Button_get, handler(self, self.getReward))
			end
			local effectid = 3
			if Image_more:isVisible() then
				effectid = 201
			end
			local effect = GameEffect.createEffect(self,4, effectid, nil, nil, false, true)
			effect:setPosition(cc.p(Panel_draw_effect:getContentSize().width / 2, Panel_draw_effect:getContentSize().height / 2))
			effect:setAnimation(0,"animation",true)
			effect:addTo(Panel_draw_effect)
		else
			Text_info:hide()
			Panel_card:hide()
			Button_get:show()
			Text_get:setString(g_getStrById(3491))
			Button_can_draw:hide()

			self:remReddot(Button_get)
			self:addReddot(self.__cname, Button_get, -10, -10, nil, 1, nil, nil, 'noinsert')
			self:addTouchEventListenerWithType(Button_get, handler(self, self.getReward))
			local effect = GameEffect.createEffect(self,4, 202, nil, nil, false, true)
			effect:setPosition(cc.p(Panel_draw_effect:getContentSize().width / 2, Panel_draw_effect:getContentSize().height / 2))
			effect:setAnimation(0,"animation",true)
			effect:addTo(Panel_draw_effect)
		end
		self.nodes['Panel_draw_'..i]:removeAllChildren()
		Panel_draw:setPosition(cc.p(0, Panel_draw:getContentSize().height))
		self.nodes['Panel_draw_'..i]:addChild(Panel_draw)
	end
	self.nodes.Panel_back_effect:removeAllChildren()
	local effect = GameEffect.createEffect(self,4, 204, nil, nil, false, true)
	effect:setPosition(cc.p(self.nodes.Panel_back_effect:getContentSize().width / 2, self.nodes.Panel_back_effect:getContentSize().height / 2))
	effect:setAnimation(0,"animation_2",true)
	effect:addTo(self.nodes.Panel_back_effect)
	if self.canplay then
		self.canplay = nil
		self:playCardFadein()
	end
end

function UIActivityThousand:playCardFadein()
	for i=1,3 do
		self.nodes['Panel_draw_'..i]:setPositionX(self.nodes['Panel_draw_'..i].initx)
		self.nodes['Panel_draw_'..i]:setOpacity(0)
		self.nodes['Panel_draw_'..i]:runAction(cc.Spawn:create(
				cc.FadeIn:create(0.2),
				cc.MoveBy:create(0.2, cc.p(1880, 0))
			))
	end
end

function UIActivityThousand:getReward(sender)
	if self.thousanddata.indexState[sender.index] == 0 then
		local reader = activity_pb.MSG_ACTIVITY_THOUSAND_CARD_REQ()
		reader.cardindex = sender.index
		NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_THOUSAND_CARD_REQ, reader)
	else
		if g_player.lv < self.thousanddata.lvindex then
			g_openTips(string.format(g_getStrById(3470), self.thousanddata.lvindex))
		elseif self.lotnum == 3 then
			local reader = activity_pb.MSG_ACTIVITY_AWAREDT_THOUSAND_REQ()
			reader.cardindex = sender.index
			NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_AWAREDT_THOUSAND_REQ, reader)
		else
			g_showTipsById(3472)
		end
	end
end

function UIActivityThousand:actionsCallBackEventBase(frame)
	local eventName = frame:getEvent()  
    if eventName == "end" then
    	self:playCardFadein()
    end
end

function UIActivityThousand:showHeroInfo(sender)
 	local heroData = LocalData.getHeroBaseInfo(sender.configid, 5)
    g_openDlgWithName("UIHandbook",DlgManager._tips,{single = true, selectRaceType = heroData.HeroRace, starMod = heroData, isHide = true, allDatas = {heroData}})
end

function UIActivityThousand:showTenInfo(sender)
	local configid = {}
	for j=1+(sender.index-1) * 10, sender.index*10 do
		table.insert(configid, self.thousanddata.cardconfigid[j])
	end
	g_openDlgWithName("UIObtain",nil,{thousand = self.thousanddata.lvindex, index= 0,_type = 10,configid = configid, notnew = true})
end

function UIActivityThousand:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_ACTIVITY_THOUSANDAINING_RESP and reader.returncode == 0 then
		self.thousanddata = {}
		self.thousanddata.lvindex = reader.lvindex
		self.thousanddata.cardconfigid = {}
		for i,v in ipairs(reader.cardconfigid) do
			self.reader.cardconfigid[i] = v
			table.insert(self.thousanddata.cardconfigid, v)
		end
		self.thousanddata.indexState = {}
		for i,v in ipairs(reader.indexState) do
			self.reader.indexState[i] = v
			table.insert(self.thousanddata.indexState, v)
		end
		if reader.sinfo.status ~= 1 then
   			g_city_activity:drawEventsAct()
    		g_closeActivityView()
		else
			self:drawAcUI()
			dump(self.thousanddata)
		end

	elseif msgid == msg_pb.MSGID_ACTIVITY_THOUSAND_CARD_RESP and reader.returncode == 0 then
		self.thousanddata.cardconfigid = {}
		for i,v in ipairs(reader.cardconfigid) do
			self.reader.cardconfigid[i] = v
			table.insert(self.thousanddata.cardconfigid, v)
		end
		self.thousanddata.indexState = {}
		for i,v in ipairs(reader.indexState) do
			self.reader.indexState[i] = v
			table.insert(self.thousanddata.indexState, v)
		end
		self:drawAcUI()
		printLog(self.thousanddata)

		local configid = {}
		for j=1+(reader.cardindex-1) * 10, reader.cardindex*10 do
			table.insert(configid, self.thousanddata.cardconfigid[j])
		end
		dump(configid)
		g_openDlgWithName("UIObtain",nil,{thousand = self.thousanddata.lvindex, index= 0,_type = 10,configid = configid})

	elseif msgid == msg_pb.MSGID_ACTIVITY_AWAREDT_THOUSAND_RESP and reader.returncode == 0 then
		self.thousanddata.cardconfigid = {}
		for i,v in ipairs(reader.cardconfigid) do
			self.reader.cardconfigid[i] = v
			table.insert(self.thousanddata.cardconfigid, v)
		end
		self.thousanddata.indexState = {}
		for i,v in ipairs(reader.indexState) do
			self.reader.indexState[i] = v
			table.insert(self.thousanddata.indexState, v)
		end
		self:drawAcUI()
		dump(self.thousanddata)

		local award = {}
		for j=1+(reader.cardindex-1) * 10, reader.cardindex*10 do
			table.insert(award, {
				configid = self.thousanddata.cardconfigid[j],
				count = 1,
				id = 0
			})
		end
		dump(award)
		g_award({award = award})

		self.canplay = true
		NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_THOUSANDAINING_REQ)
	end
end

function UIActivityThousand:onExit()
	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_THOUSANDAINING_REQ)
end

return UIActivityThousand

