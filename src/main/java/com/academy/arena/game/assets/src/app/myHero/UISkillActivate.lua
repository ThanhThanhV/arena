local UISkillActivate = class("UISkillActivate",UIBase)

function UISkillActivate:onInit()
	self.csbPath = "res/ccs/UISkillActivate.csb"
	self:createNode()
	self.skillInfo = self._args.skillInfo
	dump(self.skillInfo)
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))
	self.Panel_skill_effect = g_seekWidgetByName(self._root,"Panel_skill_effect")
	if self._args._type then
		self.effect = GameEffect.createEffect(self,4,84,nil,nil,false)
	else
		self.effect = GameEffect.createEffect(self,4,12,nil,nil,false)	
	end
	self.effect:setPosition(self.Panel_skill_effect:getContentSize().width/2,self.Panel_skill_effect:getContentSize().height/2)
	self.effect:setAnimation(0,"animation_1",false)
	self.effect:addTo(self.Panel_skill_effect)

	local Image_bg = g_seekWidgetByName(self._root,"Image_bg")
	local Image_icon = g_seekWidgetByName(self._root,"Image_icon")
	local Text_skill_name = g_seekWidgetByName(self._root,"Text_skill_name")

	local icon = self.skillInfo.Icon
	local Quality = self.skillInfo.Quality
	g_loadTextureByCode(Image_icon,"res/icon/Skill/skill_"..icon ..".png",self)
	Image_bg:loadTexture("quality_bg_" .. Quality .. ".png",1)
			-- Text_lv:setString(self.heroData.fixed_skill[breakinfo.Unlock].lv)
	Text_skill_name:setString(self.skillInfo.s_Name)
	-- g_createRichLabelByCopy(Text_skill_name,string.format(g_getStrById(1559),self.skillInfo.s_Name,self.skillInfo.Level))
	local Text_att = g_seekWidgetByName(self._root,"Text_att")
	local ListView_att = g_seekWidgetByName(self._root,"ListView_att")
	local Panel_att_1 = g_seekWidgetByName(self._root,"Panel_att_1")
	local Image_black_0 = g_seekWidgetByName(self._root,"Image_black_0")
	local Image_black = g_seekWidgetByName(self._root,"Image_black")
	local Text_76 = g_seekWidgetByName(self._root,"Text_76")
	if self._args._type then
		local data = self._args.data
		ListView_att:show()
		Text_att:hide()
		Image_black:hide()
		Text_76:setString(g_getStrById(1897))

		local layout = nil
		local num = 3
		local boder = 0 
		local margin = ListView_att:getItemsMargin()
		local allMargin = (#data.u_ClearAttr - 1)*margin
		boder = (ListView_att:getContentSize().width - allMargin - Panel_att_1:getContentSize().width*#data.u_ClearAttr)/2

		for i,v in ipairs(data.u_ClearAttr) do
			local item = Panel_att_1:clone()
			local Text_att_name = g_seekWidgetByName(item,"Text_att_name")
			local Text_att_num = g_seekWidgetByName(item,"Text_att_num")
			-- local Image_att_bg = g_seekWidgetByName(item,"Image_att_bg"):hide()
			local att = g_tab("TAB_Attribute",v[1])
			Text_att_name:setString(att.s_Describe)
			if att.Percent == 2 then
				Text_att_num:setString("+"..v[2]/100 .."%")
			else
				Text_att_num:setString("+"..v[2])    
			end
			if not layout then
				layout = ccui.Layout:create()
				layout:setContentSize(ListView_att:getContentSize().width,Panel_att_1:getContentSize().height)
				ListView_att:addChild(layout)
			end
			local x = (i-1)*(item:getContentSize().width  ) + boder -item:getContentSize().width/4
			item:setPosition(cc.p(x,0))
			layout:addChild(item)
			-- ListView_att:pushBackCustomItem(layout)
		end
	else
		Image_black_0:hide()
		Text_76:hide()
	-- Text_att:setString(self.skillInfo.s_Describe)
		local Text_chat_info_content , calWidth = g_createRichLabelByCopy(Text_att,self.skillInfo.s_Describe)
		Text_chat_info_content:setHorizontalAlignment(cc.TEXT_ALIGNMENT_CENTER)
		local width = math.min(Text_att:getContentSize().width,calWidth + 20)
		Text_chat_info_content:setContentSize(width,0)
		-- Text_chat_info_content:setPositionX(Text_att:getContentSize().width/2)
		Text_chat_info_content:ignoreContentAdaptWithSize(false)
		Text_chat_info_content:formatText()
		Text_chat_info_content:setPositionX(self.nodes.Image_skill_gg:getPositionX() - width / 2)
	end
	



	self.Panel_light_effect = g_seekWidgetByName(self._root,"Panel_light_effect")
	self.effectSh = GameEffect.createEffect(self,4,13,nil,nil,false)
	self.effectSh:setPosition(self.Panel_light_effect:getContentSize().width/2,self.Panel_light_effect:getContentSize().height/2)
	self.effectSh:setAnimation(0,"animation",true)
	self.effectSh:addTo(self.Panel_light_effect)

end

function UISkillActivate:closeUI()
	self:releaseChildren()
	self:close()
	if g_manager:find("UIWeakGuide") then
		g_checkWeakGuideOver(true)
	end
end

function UISkillActivate:releaseChildren()
	local ListView_att = g_seekWidgetByName(self._root,"ListView_att")
	ListView_att:removeAllItems()
    if self.effectSh then
        self.effectSh:destroy()
        self.effectSh = nil
    end
    if self.effect then
        self.effect:destroy()
        self.effect = nil
    end
    g_realease_heroup_uieffect()
end

return UISkillActivate