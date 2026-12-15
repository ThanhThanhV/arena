local UISupoortOpenSure = class("UISupoortOpenSure",UIBase)

function UISupoortOpenSure:onInit()
	self.csbPath = "res/ccs/UISupoortOpenSure.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_seekWidgetByName(self._root,"Button_get",handler(self,self.sureOk))
	self.data = self._args
	self.itemData = g_tab("TAB_Item",self.data.configid)
	self.Panel_beauty_effect = g_seekWidgetByName(self._root,"Panel_beauty_effect")
	self.Text_skill_describe = g_seekWidgetByName(self._root,"Text_skill_describe")
	self.Text_story_describe = g_seekWidgetByName(self._root,"Text_story_describe")
	self:drawUI()
end

function UISupoortOpenSure:drawUI()
	local heroid = g_tab("TAB_Item",self.data.configid,"HeroID")
	local Hearten = g_tab('TAB_Hearten', heroid)
	local effect = GameEffect.createEffect(self,4, Hearten.EffcetId, nil, nil, false, true)
	-- effect:setScale(0.25)
	-- effect:setPosition(cc.p(self.nodes.Panel_beauty_effect:getContentSize().width / 2, -self.nodes.Panel_beauty_effect:getContentSize().height))
	effect:setAnimation(0,"animation",true)
	effect:addTo(self.nodes.Panel_beauty_effect)
	local Skilldes = g_tab("TAB_Skill",Hearten.Skill,"s_Describe")
	local MaxLevel = 0
	for i,v in ipairs(g_tabSrc('TAB_HeartenSkill')) do
		if v.GroupID == Hearten.Skill and v.Level >= MaxLevel then
			self.heartSkill = v
			MaxLevel = v.Level
		end
	end
	self.skillCfg = LocalData.skillModel[self.heartSkill.GroupID][self.heartSkill.Level]
	self.Text_skill_describe:setString(self.skillCfg.s_Describe)
	self.Text_story_describe:setString(Hearten.s_Des)
	g_loadTextureByCode(self.nodes.Image_name, 'res/icon/Support/support_name_'..Hearten.Icon..'.png',self)
	g_loadTextureByCode(self.nodes.Image_skill, 'res/icon/Support/support_type_'..Hearten.Icon..'.png',self)
	g_seekWidgetByName(self._root, 'Text_skill_name'):setString(self.skillCfg.s_Name)
	
end

function UISupoortOpenSure:sureOk()
	if self.itemData.UseID ~= 0 then
		g_openUIBySouceType(self.itemData.UseID)
	else
		self.isThisUI = true
		local reader = item_pb.MSG_ITEM_USE_REQ()
	    reader.item_id = self.data.data.id
	    reader.num = 1
	    NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_USE_REQ,reader)
	end
end

function UISupoortOpenSure:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_ITEM_USE_RESP then
		if reader.returncode == 0 then
			local inHearten = HeartenCache.crtInitHearten()
	        inHearten.configid = self.itemData.HeroID
	        g_openDlgWithName('UISupportLvUp', nil, {hearten = inHearten, activate = true})
			g_closeDlgWithName('UISupoortOpenSure')
		elseif reader.returncode == 1248 and self.isThisUI then
			self.isThisUI = nil
			local str = string.format(g_getStrById(4625),self.itemData.u_Decompose[1][1],self.itemData.u_Decompose[1][2])
			g_openDlgWithName("UISureAgain"):setData(str,function( ... )
				local reader = item_pb.MSG_ITEM_RESOLVE_REQ()
		        reader.itemid = self.data.data.id
		        reader.count = 1
		        NetWorkManager.sendMsg(msg_pb.MSGID_ITEM_RESOLVE_REQ,reader)
			end,nil,1)
		end
	elseif msgId == msg_pb.MSGID_ITEM_RESOLVE_RESP then
        if reader.returncode == 0 then
            g_award(reader)
            self:close()
        end
	end
end

return UISupoortOpenSure