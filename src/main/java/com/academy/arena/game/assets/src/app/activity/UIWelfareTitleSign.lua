--每日签到
local UIWelfareTitleSign = class('UIWelfareTitleSign', ActBase)

function UIWelfareTitleSign:uiInit()
	self.csbPath = 'res/ccs/UIWelfareTitleSign.csb'
	self:createNode()
	
	self:addTouchEventListenerWithType(self.nodes.Button_tips, handler(self, self.showRules))
	self.nodes.Text_residuals:setString(g_getStrById(1679))
	g_loadTextureByCode(self.nodes.Image_activity_show,"res/icon/UIActivity/activtiy_pub_6.png",self)
end

function UIWelfareTitleSign:drawUI()
	-- if self.notRef == true then
	-- 	self.notRef = nil
	-- 	return
	-- end
	self:stopAllActions()
	self.nodes.ListView_days:removeAllChildren()
	self.showrule = {}
	local dayindex = 1
	for i,v in ipairs(self.reader.rule) do
		local rule = {}
		rule.rewardstatus = v.rewardstatus
		rule.ruletype = v.ruletype
		rule.condition = v.condition
		rule.progress = v.progress
		rule.subid = v.subid
		rule.index = v.index
		rule.describe = v.describe
		rule.award = v.award
		rule.cost = v.cost
		if v.ruletype == ActBase.CHARGE_1001 then
			rule.dayindex = 1
			self.chargerule = rule
		elseif v.ruletype == ActBase.CHARGE_1003 then
			rule.dayindex = 1
			self.chargerule = rule
		else
			rule.dayindex = dayindex
			table.insert(self.showrule, rule)
			dayindex = dayindex + 1
		end
	end
	if self.chargerule and self.chargerule.progress and self.chargerule.progress >= self.chargerule.condition[1] then
		self.chargeenough = true
	end
	g_createListViewItem(self, self.nodes.ListView_days, 5, self.showrule, self.nodes.Panel_item_show, handler(self,self.drawItem), #self.showrule)
end


function UIWelfareTitleSign:drawItem(item)
	-- print('self.rewardindex == item.data.index', self.rewardindex , item.data.index)
	if item.data.ruletype ~= ActBase.CHARGE_1001 then
		local Panel_item = g_seekWidgetByName(item, 'Panel_item')
		if not Panel_item then
			Panel_item = g_seekWidgetByName(item, 'Panel_item_'..item.index)
		end
		-- print('index:', item.index, '#item.data.award', #item.data.award)
		if item.data.award and #item.data.award > 0 then
			Panel_item:addChild(G_ItemAll:icon({configid = item.data.award[1].configid, netData = item.data.award[1]}))
		end
		local Text_nowdays = g_seekWidgetByName(item, 'Text_nowdays')
		Text_nowdays:setString(string.format(g_getStrById(1093), item.data.condition[1]))
		local Text_6 = g_seekWidgetByName(item, 'Text_6')
		Text_6:setString(string.format(g_getStrById(1093), item.data.condition[1]))
		local Image_reclaim = g_seekWidgetByName(item, 'Image_reclaim')
		Image_reclaim:hide()
		local Image_get = g_seekWidgetByName(item, 'Image_gets')
		Image_get:hide()
		if item.data.progress == item.data.dayindex then
			g_seekWidgetByName(item, 'Image_nowday'):show()
			g_seekWidgetByName(item, 'Text_6'):hide()
		else
			g_seekWidgetByName(item, 'Image_nowday'):hide()
			g_seekWidgetByName(item, 'Text_6'):show()
		end
		if item.data.progress == item.data.dayindex and item.data.rewardstatus == 1  then
			-- if self.chargeenough then
			-- else
				Image_reclaim:show()
			-- end
		end
		if item.data.progress == item.data.dayindex then
			if item.data.rewardstatus == 1 then
				if self.chargeenough then
					Image_get:hide()
				elseif not Image_reclaim:isVisible() then
					Image_get:show()
				end
			elseif item.data.rewardstatus == 2 then
				Image_get:show()
			end
		elseif item.data.rewardstatus > 0 then
			Image_get:show()
		end
		Panel_item:setName('Panel_item_'..item.index)
		Panel_item.rewardstatus = item.data.rewardstatus
		Panel_item.dayindex = item.data.dayindex
		Panel_item.rule = item.data
		Panel_item.data = item.data.award[1]
		if item.data.rewardstatus == 0 or g_manager:find("UIGuildTask")  then
			self:addTouchEventListenerWithType(Panel_item, handler(self, self.rewardItem))
		elseif item.data.progress == item.data.dayindex and item.data.rewardstatus == 1  then
			self:addTouchEventListenerWithType(Panel_item, handler(self, self.rewardItem))
		else
			g_showItemTips(Panel_item, item.data.award[1])
		end

		local Panel_effect_get = g_seekWidgetByName(item, 'Panel_effect_get')
		Panel_effect_get:removeAllChildren()
		if item.data.rewardstatus == 0 and item.data.progress >= item.data.condition[1] then
			local effect = GameEffect.createEffect(self,4,39,nil,nil,false, true)
		    effect:setPosition(Panel_effect_get:getContentSize().width/2,Panel_effect_get:getContentSize().height/2)
		    effect:setAnimation(0,"animation",true)
		    effect:addTo(Panel_effect_get)
		end
	end
end

function UIWelfareTitleSign:rewardItem(sender)
	if	g_manager:find("UIGuildTask") then
		g_checkLearnTaskEnd(true)
	end	
	if sender.dayindex > sender.rule.progress then
		g_showTipsById(1406)
		local itemData = g_tab("TAB_Item",sender.data.configid)  
        local d = table.clone( itemData)
        d.configid = sender.data.configid
        d.nogetway = sender.data.nogetway
        if	not g_manager:find("UIGuildTask") then
			g_openDlgWithName("UITipsItem",DlgManager._tips,d)
		end	
	elseif sender.rule.progress == sender.dayindex and sender.rule.rewardstatus == 1 then
		if self.chargeenough then
			local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
			reader.gmid = self.gmid
			reader.index = sender.rule.index
			reader.count = 1
			NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
		else
			g_openDlgWithName("UISureAgain"):setData(g_getStrById(1095),function ()
				local aviewbase = self.aviewbase
				g_closeActivityView()
	  			-- g_openDlgWithName("UIRechargeTitle",DlgManager._ui,{selectPage = 3, aviewbase = aviewbase},9999)
	  			g_checkActivityOpenJump(ActBase.RULE_1033)
			end)
		end
	else
		self.notRef = true
		local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
		reader.gmid = self.gmid
		reader.index = sender.rule.index
		reader.count = 1
		NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
	end
end

function UIWelfareTitleSign:updateItem(reader)
	-- for i,v in ipairs(self.nodes.ListView_days.cells) do
	-- 	if v.data.index == reader.index then
	-- 		self.rewardindex = reader.index + 1
	-- 		v.data.rewardstatus = reader.rewardstatus
	-- 		self:drawItem(v)
	-- 		if self.nodes.ListView_days.cells[i+1] then
	-- 			self:drawItem(self.nodes.ListView_days.cells[i+1])
	-- 		end
	-- 		break
	-- 	end
	-- end
end

function UIWelfareTitleSign:showRules()
	g_openDlgWithName("UIRule",nil,{42})
end

return UIWelfareTitleSign
