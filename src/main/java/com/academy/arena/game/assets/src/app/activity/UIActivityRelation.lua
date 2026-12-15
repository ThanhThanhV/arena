local UIActivityRelation = class("UIActivityRelation",ActBase)

function UIActivityRelation:uiInit()
	self.csbPath = "res/ccs/UIActivityRelation.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
	self.Image_role_1 = g_seekWidgetByName(self._root,"Image_role_1")
	self.Image_role_2 = g_seekWidgetByName(self._root,"Image_role_2")
	self.Button_get = g_seekWidgetByName(self._root,"Button_get",handler(self,self.getSkin))
	g_seekWidgetByName(self._root,"Button_go"):hide()
end

function UIActivityRelation:drawUI()
	dump(self.data)
	self.nodes.Text_mission:setString(string.format( g_getStrById(4137),g_tab("TAB_Item",self.data.rule[1].condition[2],"s_Name"),g_tab("TAB_Item",self.data.rule[2].condition[2],"s_Name")))
	for i,v in ipairs(self.data.rule) do
		if v.ruletype ==  1058 then
			if v.index == 1 then
				self.nodes.Text_tips_1:setString(v.describe)
				self.Image_role_1.data = v
				self.nodes.Panel_role_effect_1:removeAllChildren()
				UIBase:addTouchEventListenerWithType(self.Image_role_1,handler(self,self.getAward))
			else
				self.Image_role_2.data = v
				self.nodes.Text_tips_2:setString(v.describe)
				self.nodes.Panel_role_effect_2:removeAllChildren()
				UIBase:addTouchEventListenerWithType(self.Image_role_2,handler(self,self.getAward))
			end
			if v.progress >= v.condition[1] and v.rewardstatus == 0 then
				if v.index == 1 then
					g_loadTextureByCode(self.Image_role_1,"res/icon/ActivityRelation/activityrelation_1_2.png",self)
					
					local effect = GameEffect.createEffect(self,4, 250, nil, nil, false, true)
					effect:setPosition(0, 0)
					effect:setAnimation(0,"animation_1",true)
					effect:setScale(0.6)
					effect:addTo(self.nodes.Panel_role_effect_1)
				else
					g_loadTextureByCode(self.Image_role_2,"res/icon/ActivityRelation/activityrelation_1_4.png",self)
					
					local effect = GameEffect.createEffect(self,4, 250, nil, nil, false, true)
					effect:setScale(0.6)
					effect:setAnimation(0,"animation_2",true)
					effect:addTo(self.nodes.Panel_role_effect_2)
				end

			else
				if v.progress < v.condition[1] and v.rewardstatus == 0  then
					if v.index == 1 then
						g_loadTextureByCode(self.Image_role_1,"res/icon/ActivityRelation/activityrelation_1_2.png",self)
						self.Image_role_1.notgetAward = true
					else
						g_loadTextureByCode(self.Image_role_2,"res/icon/ActivityRelation/activityrelation_1_4.png",self)
						self.Image_role_2.notgetAward = true
					end
				else

					if v.index == 1 then
						self.nodes.Text_tips_1:hide()
						self.Image_role_1.hasGet = true
						g_loadTextureByCode(self.Image_role_1,"res/icon/ActivityRelation/activityrelation_1_1.png",self)
					else
						self.nodes.Text_tips_2:hide()
						self.Image_role_2.hasGet = true
						g_loadTextureByCode(self.Image_role_2,"res/icon/ActivityRelation/activityrelation_1_3.png",self)
					end

				end
			end
		else
			
			if self.Image_role_1.hasGet and self.Image_role_2.hasGet and v.rewardstatus == 0 then
				g_disGray(self.Button_get)
				self.Button_get.data = v
				UIBase:addTouchEventListenerWithType(self.Button_get,handler(self,self.getSkin))
			else
				g_gray(self.Button_get)
				if v.rewardstatus ~= 0 then
					self.nodes.Text_get:setString(g_getStrById(846))
				else
					self.nodes.Text_get:setString(g_getStrById(126))
				end
			end
			g_centerDrawAward(v.award,self.nodes.ListView_item,self.nodes.Panel_item)
		end
	end
end

function UIActivityRelation:getAward(sender)
	if sender.notgetAward then
		g_openTips(string.format( g_getStrById(4138),g_tab("TAB_Item",sender.data.condition[2],"s_Name")))
		return
	end
	if sender.hasGet then
		return
	end
    local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
    reader.gmid = self.reader.gmid
    reader.index = sender.data.index
    reader.count = 1
    NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
end

function UIActivityRelation:getSkin(sender)
	-- g_closeActivityView()
	-- g_openDlgWithName("UIWelfareTitle",DlgManager._ui,{guide = true, activityid = 1055,picture = 2},9999)
    local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
    reader.gmid = self.reader.gmid
    reader.index = sender.data.index
    reader.count = 1
    NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ, reader)
end



function UIActivityRelation:update()
	local str,senconds = g_getTimeLoadString(self.data.endtime)
    self.nodes.Text_residuals:setString(string.format( g_getStrById(1405),str))
end

return UIActivityRelation
