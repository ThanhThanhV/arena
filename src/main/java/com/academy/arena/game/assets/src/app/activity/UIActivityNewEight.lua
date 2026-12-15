 --8日登陆
local UIActivityNewEight = class('UIActivityNewEight', ActBase)

function UIActivityNewEight:uiInit()
	self.csbPath = 'res/ccs/UIActivityNewEight.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.closeUI))
	self:addTouchEventListenerWithType(self.nodes.Button_details, handler(self, self.showDetails))
	self:addTouchEventListenerWithType(self.nodes.Button_get, handler(self, self.getreward))
end

function UIActivityNewEight:drawUI()
	dump(self.gmid)
	g_not_show_act_reawrd = false
	local rewardindex = nil
	local firstZero = nil
	self.rewardday = nil
	self.Text__times_last = nil
	for i,v in ipairs(self.reader.rule) do
		local rule = self.reader.rule[i]
		if self.rewardday == nil and rule.rewardstatus == 0 and rule.progress >= rule.condition[1] then
			self.rewardday = rule.index
		end
		if not rewardindex and rule.progress < rule.condition[1] then
			rewardindex = i
		end
	end
	if not rewardindex then
		rewardindex = #self.reader.rule
	end
	if self.rewardday == nil then  --没有可领取的，则选中最后一个领取的状态
		self.rewardday = rewardindex
	end
	for i,v in ipairs(self.reader.rule) do
		print(i, v)
		local rule = self.reader.rule[i]
		local Panel_days = self.nodes['Panel_days_'..i]
		Panel_days:removeAllChildren()
		Panel_days.rule = rule
		Panel_days.index = i
		local Panel_goods = self.nodes.Panel_goods:clone()
		if g_is_ios_check then
		else
			if v.condition[1] == 2 or v.condition[1] == 8 then
				Panel_goods = self.nodes.Panel_hero:clone()
			end
		end
		local Image_bg = g_seekWidgetByName(Panel_goods, 'Image_bg')
		local Image_60 = g_seekWidgetByName(Panel_goods, 'Image_60')
		local Text_name = g_seekWidgetByName(Panel_goods, 'Text_name')
		local Image_hero_head = g_seekWidgetByName(Panel_goods, 'Image_hero_head')
		local Panel_star = g_seekWidgetByName(Panel_goods, 'Panel_star'):hide()
		local Panel_star_high = g_seekWidgetByName(Panel_goods, 'Panel_star_high'):hide()
		printLog( rule)
		dump(g_tab('TAB_Item', rule.award[1].configid, 's_Name'))
		print(tolua.isnull(Text_name))
		Text_name:setString(g_tab('TAB_Item', rule.award[1].configid, 's_Name'))
		local Panel_item = g_seekWidgetByName(Panel_goods, 'Panel_item')
		local Item = G_ItemAll:icon({configid = rule.award[1].configid, netData = rule.award[1]})
		Item:hidBack()
		Item:hideUse()
		Panel_item:addChild(Item)
		local localData = g_tab('TAB_Hero', rule.award[1].configid)
		
		if localData then
			Item:hide()
			self.nodes.Text_29:setString(g_tab('TAB_Hero', rule.award[1].configid, 's_Name'))
			local herodata = LocalData.getHeroBaseInfo(rule.condition[5], rule.condition[4])
			g_loadTextureByCode(Image_hero_head, 'res/icon/UIActivity/activity_head_'..herodata.PictureID..'.png',self)
			g_setStar(Panel_star, Panel_star_high, rule.condition[4])
		elseif i == 8 then
			g_loadTextureByCode(Image_hero_head, 'res/icon/UIActivity/activity_head_1.png',self)
		else
			Image_60:loadTexture("quality_bg_" .. g_tab('TAB_Item', rule.award[1].configid, 'Quality') .. ".png",1)
			Image_hero_head:hide()
		end
		if rule.index == self.rewardday and rule.rewardstatus == 0  then
			print("========================----------------------")
		else
			-- if localData then
			-- 	g_showItemTips(Image_hero_head, {configid = rule.award[1].configid, netData = rule.award[1]})
			-- else
			-- 	g_showItemTips(Panel_item, {configid = rule.award[1].configid, netData = rule.award[1]})
			-- end
		end
		local Image_times_last = g_seekWidgetByName(Panel_goods, 'Image_times_last')
		local Text__times_last = g_seekWidgetByName(Panel_goods, 'Text__times_last')
		local Image_days = g_seekWidgetByName(Panel_goods, 'Image_days')
		local Image_select = g_seekWidgetByName(Panel_goods, 'Image_select')
		local Text_days = g_seekWidgetByName(Panel_goods, 'Text_days')
		Text_days:setString(string.format(g_getStrById(1093), i))
		local Image_get = g_seekWidgetByName(Panel_goods, 'Image_gets')
		local Image_select_0 = g_seekWidgetByName(Panel_goods, 'Image_select_0'):hide()
		if rule.rewardstatus == 0 then
			Image_get:hide()
		end
		if firstZero == nil and rule.progress < rule.condition[1] then
			firstZero = rule.index --最近一天未达成，显示倒计时
		end

		if firstZero == nil or rule.index < firstZero then
			Image_days:show()
			Image_times_last:hide()
		-- elseif rule.index == firstZero then
			-- Image_days:hide()
			-- self.Text__times_last = Text__times_last
			-- Image_times_last:show()
		else
			Image_days:show()
			Text_days:setString(string.format(g_getStrById(1093), i))
			-- Text_days:setString(string.format(g_getStrById(1683), i - firstZero + 1))
			Image_times_last:hide()
		end

		local Panel_effect = g_seekWidgetByName(Panel_goods, 'Panel_effect')
		Panel_effect:removeAllChildren()
		local canreward = false
		if rule.rewardstatus == 0 and rule.progress >= rule.condition[1] then
			Text_days:setString(g_getStrById(138))
			Image_select:show()
			canreward = true
		end
		print('')
		print('rule.index', rule.index)
		print('rule.index', rule.index)
		print('rule.index', rule.index)
		print('')
		if canreward then
			Image_select_0:show()
			Text_days:setColor(g_convertColor('B8FF78'))
			Text__times_last:setColor(g_convertColor('B8FF78'))
			Text_name:setColor(g_convertColor('B8FF78'))
			-- Image_select:loadTexture('ui_activityneweight_'..(rule.index + 8)..'.png', 1)
		else
			Text_days:setColor(g_convertColor('ffffff'))
			Text__times_last:setColor(g_convertColor('ffffff'))
			Text_name:setColor(g_convertColor('FFFFFF'))
			-- Image_bg:loadTexture('ui_activityneweight_'..(rule.index + 0)..'.png', 1)
		end
		
		if rule.rewardstatus == 1 then
			rewardindex = rule.index
		end
		if g_tab('TAB_ActivityEightdays', i, 'effect') > 0 then
			local GameEffect = GameEffect:create(self,4, g_tab('TAB_ActivityEightdays', i, 'effect'), nil, nil, false, true)
			GameEffect:setPosition(cc.p(Panel_effect:getContentSize().width / 2, Panel_effect:getContentSize().height / 2))
			GameEffect:setAnimation(0,"animation",true)
			GameEffect:addTo(Panel_effect)
		end
		Panel_goods:setPosition(cc.p(0, 0))
		Panel_goods:setAnchorPoint(cc.p(0,0))
		Panel_days:addChild(Panel_goods)
		UIBase:addTouchEventListenerWithType(Panel_days, handler(self, self.selectDay))
	end
	local canrewardone = nil
	for i,rule in ipairs(self.reader.rule) do
		if rule.rewardstatus == 0 and rule.progress >= rule.condition[1] then
			canrewardone = true
		end
	end
	if canrewardone then
		g_disGray(self.nodes.Button_get)
		self.nodes.Text_get:setString(g_getStrById(126))
	elseif self.reader.rule[1].progress == #self.reader.rule then
		g_gray(self.nodes.Button_get)
		self.nodes.Text_get:setString(g_getStrById(846))
	else
		self.nodes.Text_get:setString(g_getStrById(3493))
		g_gray(self.nodes.Button_get)
	end
	self:selectDay(self.nodes['Panel_days_'..self.rewardday], true)
end

function UIActivityNewEight:getreward()
	for i,rule in ipairs(self.reader.rule) do
		if rule.rewardstatus == 0 and rule.progress >= rule.condition[1] then
			local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
			reader.gmid = self.gmid
			reader.index = rule.index
			reader.count = 1
			NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
			break
		end
	end
end

function UIActivityNewEight:update()
	if self.Text__times_last then 
		if g_getAppointTimestamp(59, 59, 23) > g_now_time() then
			self.Text__times_last:setString(g_getLeaveTimeH(g_getAppointTimestamp(59, 59, 23) - g_now_time()))
		else
			if not self._nextday then
				self._nextday = true
				for i,v in ipairs(self.reader.rule) do
					v.progress = v.progress + 1
				end
				self.Text__times_last = nil
				self:drawUI()
			end
		end
	end
	if self.reader.rule[1].rewardstatus > 0  and g_manager:find("UIWeakGuide") then
		g_main_task_id = 5083
		g_closeDlgWithName("UIWeakGuide")
		self.closeWeakGuide = true
	end	
end

function UIActivityNewEight:closeUI( ... )
	print(self.closeWeakGuide,"	print(self.closeWeakGuide)")
	local closeWeakGuide = self.closeWeakGuide
	self:close()
	if closeWeakGuide then
		-- if g_manager:find("UICity") then
		-- 	g_manager:find("UICity"):drawTask()
		-- end
		print("===========")
		g_cheackNeedWeekGuide()	
	end	
end

function UIActivityNewEight:selectDay(sender, auto)
	if auto then
		for i=1,8 do
			local panelday = self.nodes['Panel_days_'..i]
			local Image_select_0 = g_seekWidgetByName(panelday, 'Image_get')
			if i == sender.index then
				Image_select_0:show()
			else
				Image_select_0:hide()
			end
		end
	end

	
	if sender.rule.index > self.rewardday and sender.rule.progress >= sender.rule.condition[1] and sender.rule.rewardstatus == 0 then
		
		-- return g_showTipsById(741)
	end
	local nogetAward = true
	if not auto and sender.rule.index == self.rewardday and sender.rule.rewardstatus == 0 then
		local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
		reader.gmid = self.gmid
		reader.index = sender.rule.index
		reader.count = 1
		-- NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
		-- nogetAward = false
	end
	self.nodes.Text_everyday:setString(string.format(g_getStrById(1422), sender.rule.condition[3]))
	if auto then
		self.nodes.Text_type:setString(sender.rule.describe)
	end
	self.nodes.Button_details:hide()
	local herodata = LocalData.getHeroBaseInfo(sender.rule.condition[5], sender.rule.condition[4])
	self.herodata = herodata
	--print('heroid:', sender.rule.condition[5], 'star:', sender.rule.condition[4])
	if auto then
		if sender.index <= 2 then
			--print('herodata.PictureID:', herodata.PictureID)
			self.nodes.Button_details:show()
			g_loadTextureByCode(self.nodes.Image_days_hero, 'res/icon/UIActivity/activity_body_'..herodata.PictureID..'.png',self)
			g_loadTextureByCode(self.nodes.Image_days, 'res/icon/UIActivity/activtiy_eight_'..herodata.PictureID..'.png',self)
		else
			print('sender.rule.condition[5]', sender.rule.condition[5])
			g_loadTextureByCode(self.nodes.Image_days_hero, 'res/icon/UIActivity/activity_body_2.png',self)
			g_loadTextureByCode(self.nodes.Image_days, 'res/icon/UIActivity/activtiy_eight_2.png',self)
		end
		if sender.index <= 2 then
			self.nodes.Image_hero_name:show()
			self.nodes.Image_hero_bg:loadTexture("ui_activityneweight_13.png",1)
		else
			self.nodes.Image_hero_name:hide()
			self.nodes.Image_hero_bg:loadTexture("ui_activityneweight_14.png",1)
		end
	end
	-- if	g_manager:find("UIWeakGuide") and not auto then
	-- 	g_checkWeakGuideOver(true)
	-- end	
	if not auto and nogetAward then
		g_openDlgWithName("UITipsItem",DlgManager._border,{configid = sender.rule.award[1].configid})
	end
end

function UIActivityNewEight:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_ACTIVITY_ONREWARD_RESP and reader.returncode == 0 then
		for i,v in ipairs(self.reader.rule) do
			if v.index == reader.index then
				v.rewardstatus = reader.rewardstatus
				self:drawUI()
				if	g_manager:find("UIWeakGuide") then
					g_checkWeakGuideOver(true)
				end	
				break
			end
		end
	end
end

function UIActivityNewEight:showDetails()
	
	g_openDlgWithName("UIHandbook",nil,{single = true, selectRaceType = 1, starMod = self.herodata, isHide = true, allDatas = {self.herodata}})
end

return UIActivityNewEight