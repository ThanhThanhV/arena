local UISupportFavor = class('UISupportFavor', UIBase)

function UISupportFavor:onInit()
	self.csbPath = 'res/ccs/UISupportFavor.csb'
	self:createNode()
	g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_plus, function()
		g_openDlgWithName('UISupportFavorGift')
	end)
	self:addTouchEventListenerWithType(self.nodes.Image_gift, function()
		if HeartenCache.daily_awarded == 1 then
			return g_showTipsById(1528)
		end
		NetWorkManager.sendMsg(msg_pb.MSGID_HEARTEN_DAILY_REQ)
	end)
	self:addTouchEventListenerWithType(self.nodes.Button_ques, function()
		g_openDlgWithName("UIRule", nil, {95})
	end)
	self.nodes.Panel_move:hide()
	self.callEffect = GameEffect.createEffect(self,4,91,nil,function(event)
		if event.animation == 'animation_1' then
		elseif self.clickhandler then
			self.clickhandler = nil
			self.nodes.Image_bubble:hide()
			self.callEffect:setAnimation(0,"animation_1",true)
		else
			self.nodes.Image_bubble:hide()
			self.callEffect:setAnimation(0,"animation_1",true)
			NetWorkManager.sendMsg(msg_pb.MSGID_HEARTEN_MOLEST_REQ)
		end
	end,false,true)	
    self.callEffect:addTo(self.nodes.Panel_beauty_effect)
    self.callEffect:setPosition(self.nodes.Panel_beauty_effect:getContentSize().width/2,self.nodes.Panel_beauty_effect:getContentSize().height/2)
	self.callEffect:setAnimation(0,"animation_1",true)
	self.callEffect:setScale(0.5)
	self:addTouchEventListenerWithType(self.nodes.Panel_action, handler(self, self.clickAimiliya))
	self:addTouchEventListenerWithType(self.nodes.Button_action, handler(self, self.actionHandler))
	self:addTouchEventListenerWithType(self.nodes.Button_max, handler(self, self.actionHandler))
	self:addReddot(self.__cname, self.nodes.Button_action, -35, -40, HeartenCache.redddotGoFavor, 1)
	self:addReddot(self.__cname, self.nodes.Button_max, -35, -40, HeartenCache.redddotGoFavor, 1)
	self:addReddot(self.__cname, self.nodes.Image_gift, -18, -16, HeartenCache.reddotDailyReward, 1)
	self.nodes.Button_action:hide()
	NetWorkManager.sendMsg(msg_pb.MSGID_HEARTEN_NEW_LIST_REQ)
end 

function UISupportFavor:clickAimiliya()
	self.nodes.Image_bubble:show()
	self.clickhandler = true
	local voiceGroup = {}
	for i,v in ipairs(g_tabSrc('TAB_HeartenVoice')) do
		if v.SceneType == 1 and v.HeartenID == 101 then
			table.insert(voiceGroup, v)
		end
	end
	local voiceId = math.random(#voiceGroup)
	while true do 
		local id = math.random(#voiceGroup)
		if id ~= voiceId then
			voiceId = id
			break
		end
	end
	self.nodes.Text_chat:setString(voiceGroup[voiceId].s_Voice)
	AudioUtils.stopEffect()
	AudioUtils.playEffect(voiceGroup[voiceId].s_VoiceId, nil, true)
end

function UISupportFavor:drawUI()
	if not self.prefavor then
		self.prefavor = HeartenCache.favor
	end
	local tab_open = g_tabSrc('TAB_HeartenOpen')
	if self.prefavor ~= HeartenCache.favor then
		local aindex = 0
		local bindex = 0
		for i,v in ipairs(tab_open) do
			if self.prefavor > v.Favor then
				aindex = i
			end
			if HeartenCache.favor >= v.Favor then
				bindex = i
			end
		end
		print(aindex, bindex)
		local added = HeartenCache.favor - self.prefavor
		if aindex ~= bindex then
			local effect = GameEffect.createEffect(self,4,122,nil,function(event)
				for i=aindex + 1,bindex do
					local Panel_love_effect = g_seekWidgetByName(self._root, 'Panel_love_effect_'..i)
					local aeffect = GameEffect.createEffect(self,4,213,nil,function(event)
						if i == bindex then
							self.nodes.Text_love_num:setString(math.min(HeartenCache.favor, tab_open[#tab_open].Favor)..'/'..tab_open[#tab_open].Favor)
							if HeartenCache.favor >= tab_open[#tab_open].Favor then
								self.nodes.Text_love_num:setString('MAX')
							end
							self.nodes.LoadingBar_love:setPercent(math.min(100, HeartenCache.favor/tab_open[#tab_open].Favor * 100))
						else
							self.nodes.Text_love_num:setString(math.min(tab_open[i].Favor, tab_open[#tab_open].Favor)..'/'..tab_open[#tab_open].Favor)
							self.nodes.LoadingBar_love:setPercent(math.min(100, tab_open[i].Favor/tab_open[#tab_open].Favor * 100))
						end
						if i == bindex then
							g_openTips(string.format(g_getStrById(3594), added))
							self:setActionView(true)
							self:afterHandler()
						end
					end)	
				    aeffect:addTo(Panel_love_effect)
				    aeffect:setPosition(Panel_love_effect:getContentSize().width,Panel_love_effect:getContentSize().height/2)
					aeffect:setAnimation(0,"animation",true)
				end
			end)	
		    effect:addTo(self.nodes.Panel_love_effect)
		    effect:setPosition(self.nodes.Panel_love_effect:getContentSize().width/2,self.nodes.Panel_love_effect:getContentSize().height/2)
			effect:setAnimation(0,"animation",true)
		else
			local effect = GameEffect.createEffect(self,4,122,nil,function(event)
				g_openTips(string.format(g_getStrById(3594), added))
				self:setActionView(true)
				self:afterHandler()
				self.nodes.Text_love_num:setString(math.min(HeartenCache.favor, tab_open[#tab_open].Favor)..'/'..tab_open[#tab_open].Favor)
				if HeartenCache.favor >= tab_open[#tab_open].Favor then
					self.nodes.Text_love_num:setString('MAX')
				end
				self.nodes.LoadingBar_love:setPercent(math.min(100, HeartenCache.favor/tab_open[#tab_open].Favor * 100))
			end)	
		    effect:addTo(self.nodes.Panel_love_effect)
		    effect:setPosition(self.nodes.Panel_love_effect:getContentSize().width/2,self.nodes.Panel_love_effect:getContentSize().height/2)
			effect:setAnimation(0,"animation",true)
		end
	else
		self.nodes.Text_love_num:setString(math.min(HeartenCache.favor, tab_open[#tab_open].Favor)..'/'..tab_open[#tab_open].Favor)
		if HeartenCache.favor >= tab_open[#tab_open].Favor then
			self.nodes.Text_love_num:setString('MAX')
			self.nodes.Button_plus:hide()
		end
		self.nodes.LoadingBar_love:setPercent(math.min(100, HeartenCache.favor/tab_open[#tab_open].Favor * 100))
		self:afterHandler()
	end

	self:showReddot()
end

function UISupportFavor:afterHandler()
	local tab_open = g_tabSrc('TAB_HeartenOpen')
	self.prefavor = HeartenCache.favor
	for i,v in ipairs(tab_open) do
		if HeartenCache.favor >= v.Favor then
			g_seekWidgetByName(self.nodes['Image_love_bg_'..i], 'Image_love'):show()
			self.nowFavorindex = i
		else
			g_seekWidgetByName(self.nodes['Image_love_bg_'..i], 'Image_love'):hide()
		end
	end
	self.maxnum = g_tab("TAB_GlobleValue", 10308, 'Value')
	if g_player.lv >= g_tab("TAB_GlobleValue", 10307, 'Value') then
		self.nodes.Text_level_tips:setString('')
		self.nodes.Panel_time:show()
		g_disGray(self.nodes.Button_action)
		self.nodes.Text_vigour:setString(HeartenCache.active..'/'..g_tab("TAB_GlobleValue", 10308, 'Value'))
		if HeartenCache.active > 0 then
			self.nodes.Text_vigour:setColor(cc.c3b(0,255,5))
		else
			self.nodes.Text_vigour:setColor(g_convertColor('#FF221D'))
		end
		if HeartenCache.active >= g_tab("TAB_GlobleValue", 10308, 'Value') then
			self.nodes.Text_time_num:setString(g_getLeaveTimeH(0))
		else
			self.nodes.Text_time_num:setString(g_getTimeLoadString(HeartenCache.nfree_time, nil, true))
		end
		self.nodes.Panel_move:show()
		self.nodes.Image_tips_bg:hide()
	else
		self.nodes.Text_level_tips:setString(string.format(g_getStrById(3591), g_tab("TAB_GlobleValue", 10307, 'Value')))
		self.nodes.Panel_time:hide()
		self.nodes.Panel_move:hide()
		self.nodes.Image_tips_bg:show()
		g_gray(self.nodes.Button_action)
	end
	self.nodes.Image_bubble:hide()
	self.gotoopera = nil
	for i,v in ipairs(tab_open) do
		if HeartenCache.favor >= v.Favor and HeartenCache.rewarded[i] == 0 then
			self.gotoopera = true
		end 
	end
	if g_player.lv >= g_tab("TAB_GlobleValue", 10307, 'Value') then
		if self.gotoopera then
			self.nodes.Text_action:setString(g_getStrById(1516))
		else
			self.nodes.Text_action:setString(g_getStrById(3629))
		end
	else
		self.nodes.Text_action:setString(string.format(g_getStrById(3638), g_tab("TAB_GlobleValue", 10307, 'Value')))
	end
	self.activenow = true
	for i,v in ipairs(tab_open) do
		if HeartenCache.rewarded[i] == 0 then
			self.activenow = false
		end
	end
	if self.activenow then
		self.nodes.Text_level_tips:hide()
		self.nodes.Panel_time:hide()
		self.nodes.Button_max:show()
		self.nodes.Button_action:hide()
	else
		self.nodes.Button_action:show()
		self.nodes.Button_max:hide()
	end
	self.nodes.Image_got:hide()
	self.nodes.Button_gift:show()
	if HeartenCache.daily_awarded == 1 then
		self.nodes.Image_got:hide()
		self.nodes.Button_gift:hide()
	else
		self.nodes.Panel_gift_effect:removeAllChildren()
		local eff = GameEffect.createEffect(self,4,203,nil,nil,false)
		eff:setAnimation(0,"animation_1",true)
		eff:setPosition(cc.p(self.nodes.Panel_gift_effect:getContentSize().width/2, self.nodes.Panel_gift_effect:getContentSize().height/2))
		eff:addTo(self.nodes.Panel_gift_effect)
	end
end

function UISupportFavor:actionHandler()
	if self.activenow then
		g_openDlgWithName('UISupportFinish', nil, {StoryGroup = 0})
		self:close()
	elseif self.gotoopera then
		g_openDlgWithName("UISupportPlotMain")
	else
		if HeartenCache.active == 0 then
			return g_showTipsById(3593)
		end
		local totoweight = 0
		for i,v in ipairs(g_tabSrc('TAB_HeartenInteraction')) do
			totoweight = totoweight + v.RandomWeight
		end
		local hitscore = math.random(totoweight)
		local addweight = 0
		for i,v in ipairs(g_tabSrc('TAB_HeartenInteraction')) do
			addweight = addweight + v.RandomWeight
			if hitscore <= addweight then
				local instory
				for ii,vv in ipairs(g_tabSrc('TAB_HeartenStory')) do
					if vv.StoryGroup == v.InteractionStory then
						instory = vv
						break
					end
				end
				dump(instory)
				self:setActionView(false)
				if instory.Type == 3 then
					self.clickhandler = nil
					self.nodes.Image_bubble:show()
					self.callEffect:setAnimation(0,instory.s_Des2,false)
					self.nodes.Text_chat:setString(instory.s_Des1)
				elseif instory.Type == 4 then
					self.nodes.Panel_pet_effect:removeAllChildren()
					local eff = GameEffect.createEffect(self,4,214,nil,function(event)
						if event.animation == 'animation_2' then
							self.nodes.Image_bubble:hide()
							self.nodes.Panel_float:hide()
							NetWorkManager.sendMsg(msg_pb.MSGID_HEARTEN_MOLEST_REQ)
						end
					end,false)
					eff:setAnimation(0,"animation_1",true)
					eff:setPosition(cc.p(self.nodes.Panel_pet_effect:getContentSize().width/2, self.nodes.Panel_pet_effect:getContentSize().height/2))
					eff:addTo(self.nodes.Panel_pet_effect)
					self.nodes.Text_chat:setString(instory.s_Des1)
					self.nodes.Image_bubble:show()
					local randomx = math.random(self.nodes.Panel_click:getPositionX() + self.nodes.Panel_click:getContentSize().width-self.nodes.Panel_float:getContentSize().width)
					local randomy = math.random(self.nodes.Panel_click:getPositionY() + self.nodes.Panel_click:getContentSize().height-self.nodes.Panel_float:getContentSize().height)
					self.nodes.Panel_float:setPosition(cc.p(randomx, randomy))
					self.nodes.Panel_float:show()
					self:addTouchEventListenerWithType(self.nodes.Panel_float, function()
						eff:setAnimation(0,"animation_2",false)
						self.nodes.Panel_float:stopAllActions()
					end)
					self.line = math.random(4)
					self.speed = 500
					self:petMove()
				else
					g_openDlgWithName('UISupportFinish', nil, {StoryGroup = v.InteractionStory, supportimp = true, callfunc = function()
						
					end})
				end
				break
			end
		end
	end
end

function UISupportFavor:setActionView(view)
	if view then
		self.nodes.Button_back:show()
		self.nodes.Panel_time:show()
		self.nodes.Button_action:show()
	else
		self.nodes.Button_back:hide()
		self.nodes.Panel_time:hide()
		self.nodes.Button_action:hide()
	end
	self.nodes.Button_action:setTouchEnabled(view)
	self.nodes.Panel_action:setTouchEnabled(view)
end

function UISupportFavor:petMove()
	local posx = self.nodes.Panel_float:getPositionX()
	local posy = self.nodes.Panel_float:getPositionY()
	local tab = {1,2,3,4}
	local rtab = {}
	for i,v in ipairs(tab) do
		if v == self.line then
		else
			table.insert(rtab, v)
		end
	end
	self.line = rtab[math.random(#rtab)]
	local rect = {self.nodes.Panel_click:getPositionX(), self.nodes.Panel_click:getPositionY(), self.nodes.Panel_click:getContentSize().width, self.nodes.Panel_click:getContentSize().height}
	local randomx = 0
	local randomy = 0
	if self.line == 1 then
		randomx = rect[1] + math.random(rect[3])
		randomy = rect[2] + rect[4]
	elseif self.line == 2 then
		randomx = rect[1] + math.random(rect[3])
		randomy = rect[2]
	elseif self.line == 3 then
		randomx = rect[1]
		randomy = rect[2] + math.random(rect[4])
	elseif self.line == 4 then
		randomx = rect[1] + rect[3]
		randomy = rect[2] + math.random(rect[4])
	end
	local distance = math.sqrt(math.pow((posx - randomx), 2) + math.pow((posy - randomy), 2))
	self.speed = self.speed + (math.random() - 0.5) * 160
	self.nodes.Panel_float:runAction(cc.Sequence:create(
		cc.MoveTo:create(distance/(math.max(300, self.speed)), cc.p(randomx, randomy)),
		cc.CallFunc:create(function ()
			self:petMove()
		end)
	))
end

function UISupportFavor:update()
	if self.maxnum and HeartenCache.active < self.maxnum and not self.updating and HeartenCache.nfree_time <= g_server_time then
		self.updating = true
		NetWorkManager.sendMsg(msg_pb.MSGID_HEARTEN_NEW_LIST_REQ)
	end
	if self.maxnum and HeartenCache.active < self.maxnum then
		self.nodes.Text_time_num:setString(g_getTimeLoadString(HeartenCache.nfree_time, nil, true))
	end
end

function UISupportFavor:onMessage(msgid,reader)
	if msgid == msg_pb.MSGID_HEARTEN_NEW_LIST_RESP and reader.returncode == 0 then
		self.updating = nil
		HeartenCache.favor = reader.favor
		HeartenCache.active = reader.active
		HeartenCache.nfree_time = reader.free_time + g_init_zone_time
		self:drawUI()
	elseif msgid == msg_pb.MSGID_HEARTEN_DAILY_RESP and reader.returncode == 0 then
		HeartenCache.daily_awarded = 1
		g_award(reader)
		self:drawUI()
	elseif msgid == msg_pb.MSGID_HEARTEN_REWARD_RESP and reader.returncode == 0 then
		self:drawUI()
	end
end

return UISupportFavor