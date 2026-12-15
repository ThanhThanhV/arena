local UIHeroUniqueRaiseSuc = class("UIHeroUniqueRaiseSuc",UIBase)

function UIHeroUniqueRaiseSuc:onInit()
	self.csbPath = "res/ccs/UIHeroUniqueRaiseSuc.csb"
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))

	local efect = GameEffect.createEffect(self,4,11,nil,nil,false,false)
	efect:addTo(self.nodes.Panel_advup_effect)
	efect:setPosition(self.nodes.Panel_advup_effect:getContentSize().width/2, self.nodes.Panel_advup_effect:getContentSize().height/2)
	efect:setAnimation(0,"animation",false)
	dump(self._args)

	local u_att = {}
	local grade
	for i,v in ipairs(g_tabSrc('TAB_ExclusiveGrade')) do
		if v.Type == self._args.configid and v.Grade <= self._args.grade then
			for m,n in ipairs(v.u_Attitude) do
				if not u_att[n[1]] then
					u_att[n[1]] = 0
				end
				u_att[n[1]] = u_att[n[1]] + n[2]
			end
			grade = v
		elseif grade then
			break
		end
	end
	local maxlevel
	local lvtyppe = g_tab('TAB_Exclusive', self._args.configid, 'LvType')
	for i,v in ipairs(g_tabSrc('TAB_ExclusiveLevel')) do
		if v.LvType == lvtyppe and v.Level <= self._args.level then
			maxlevel = v
		end
	end
	for i,n in ipairs(maxlevel.u_Attitude) do
		if not u_att[n[1]] then
			u_att[n[1]] = 0
		end
		u_att[n[1]] = u_att[n[1]] + n[2]
	end
	local argsdata = {}
	for k,v in pairs(u_att) do
		table.insert(argsdata, {tonumber(k), tonumber(v)})
	end

	local curattr = nil
	local nxtattr = nil
	for i,v in ipairs(g_tabSrc('TAB_ExclusiveGrade')) do
		if v.Type == self._args.configid and v.Grade == self._args.grade - 1 then
			curattr = v.u_Attitude
		end
		if v.Type == self._args.configid and v.Grade == self._args.grade then
			nxtattr = v.u_Attitude
			self.nodes.Text_special:setString(v.s_AttDes)
		end
		if nxtattr and v.Type ~= self._args.configid then
			break
		end
	end
	self.nodes.Text_unique_name:setString(g_tab('TAB_Exclusive', self._args.configid, 's_Name'))
	self.nodes.Text_data_plus:setString(string.format(g_getStrById(2059), g_tab('TAB_Hero', g_tab('TAB_Exclusive', self._args.configid, 'Hero'), 's_Name')))

	for i,v in ipairs(argsdata) do
		local Panel_att = g_seekWidgetByName(self._root, 'Panel_att_'..i):show()
		local Image_att_type = g_seekWidgetByName(Panel_att, 'Image_att_type')
		g_loadTextureByCode(Image_att_type,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",v[1],"Icon")..".png",self)
		local Text_basic_name = g_seekWidgetByName(Panel_att, 'Text_basic_name')
		Text_basic_name:setString(g_tab("TAB_Attribute",v[1],"s_Describe"))
		local Image_skill_later = g_seekWidgetByName(self._root, 'Image_skill_later_'..i):show()
		local Text_before = g_seekWidgetByName(Image_skill_later, 'Text_before')
		if g_tab("TAB_Attribute",v[1],"Percent") == 2 then
			Text_before:setString("+"..(v[2] - nxtattr[i][2])/100 .."%")
		else
			Text_before:setString("+"..(v[2] - nxtattr[i][2]))   
		end
		local Text_after = g_seekWidgetByName(Image_skill_later, 'Text_after')
		if g_tab("TAB_Attribute",nxtattr[i][1],"Percent") == 2 then
			Text_after:setString("+"..v[2]/100 .."%")
		else
			Text_after:setString("+"..v[2])   
		end
	end
	for i=1,4 do
		if i <= #argsdata then
		else
			g_seekWidgetByName(self._root, 'Panel_att_'..i):hide()
			g_seekWidgetByName(self._root, 'Image_skill_later_'..i):hide()
		end
	end
end

return UIHeroUniqueRaiseSuc