local UIMyHeroHelpUp  = class("UIMyHeroHelpUp",UIBase)

function UIMyHeroHelpUp:onInit( ... )
	self.csbPath = "res/ccs/UIMyHeroHelpUp.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	local data = supportVehicleCache.getSupportVehicleReformLv(supportVehicleCache.info.reform_level or 0)
	self.nodes.Text_title:setString(data.s_Name)
	self.nodes.Panel_help_effect:removeAllChildren()
	local lv = supportVehicleCache.info.streng_level or 0
	self.nodes.Text_title_level:setString("Lv."..lv)

	local effect  = GameEffect.createEffect(self,4,data.ModelID,nil,nil,false,false)
	effect:addTo(self.nodes.Panel_help_effect)
	effect:setPosition(self.nodes.Panel_help_effect:getContentSize().width/2,self.nodes.Panel_help_effect:getContentSize().height/2)
	effect:setAnimation(0,"holdon",true)

	self.Button_ques = g_seekWidgetByName(self._root,"Button_ques",handler(self,self.ques))


	local attAll = {}
	local lv = supportVehicleCache.info.streng_level or 0
	local attAll = {}
	for i,v in ipairs(g_tabSrc("TAB_SupportUpgrade")) do
		if lv >= v.Lv and #v.u_Attribute[1] ~= 0 then
			for i_,v_ in ipairs(v.u_Attribute) do
				table.insert(attAll,v_)
			end
		end	
	end
	local att = self:merge(attAll)
	local num = 2
	local layout = nil
	local boder = 0
	local itemWidth = self.nodes.Panel_att:getContentSize().width
	local itemHeight = self.nodes.Panel_att:getContentSize().height
	local listViewWidth = self.nodes.ListView_att:getContentSize().width
	for i,v in ipairs(att) do
		local item = self.nodes.Panel_att:clone()

        if boder == 0 then
            boder = (listViewWidth - num*itemWidth) / (num )
        end

        if i % num  == 1 then
            layout = ccui.Layout:create()
            layout:setContentSize(listViewWidth,itemHeight)
        end

        local index = i%num
        if i % num == 0 then
            index = num
        end

        local addX = (itemWidth - item:getContentSize().width)/2 - 1
        local addY = (itemHeight - item:getContentSize().height)/2 + 1
        item:setPosition((index-1)*(itemWidth+ boder )+ addX,addY)
        
        local Image_att = g_seekWidgetByName(item,"Image_att")
        g_loadTextureByCode(Image_att,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",v[1],"Icon")..".png",self)
		local  Text_att= g_seekWidgetByName(item,"Text_att")
		local Text_war_num = g_seekWidgetByName(item,"Text_att_num")
        if g_tab("TAB_Attribute",v[1],"Percent") == 2 then
        	Text_att:setString(g_tab("TAB_Attribute",v[1],"s_Describe"))
			Text_war_num:setString(v[2]/100 .."%")
        else
			Text_war_num:setString(v[2])  
			Text_att:setString(g_tab("TAB_Attribute",v[1],"s_Describe")) 
        end
        layout:addChild(item)
        if not layout:getParent() then
            self.nodes.ListView_att:pushBackCustomItem(layout)
        end
	end


	local skills = data.u_Skill1
	for i=1,2 do
		if skills[i] then
			local panel = self.nodes["Panel_help_skill_"..i]:show()
			dump(skills[i])
			local isHide = false
			if i == 1 then
				isHide = true
			end	
			local islock = nil 
				
			if not table.indexOf(data.u_Skill,skills[i]) and i >= 2 then
				islock = 1
			end	
			local skill = Skill:create({skillId = skills[i],isHide = isHide,isLock = islock,leftLv = true})
			panel:addChild(skill)
			-- local skill = self.nodes["Panel_help_skill_"..i]:show()
			-- local Image_skill = g_seekWidgetByName(skill,"Image_skill")
			-- local Text_skill_level_num = g_seekWidgetByName(skill,"Text_skill_level_num")
			-- local Image_locked = g_seekWidgetByName(skill,"Image_locked")
		    -- g_loadTextureByCode(Image_skill,"res/icon/Skill/skill_"..skillData.Icon ..".png",self)

		end	
	end
	g_seekWidgetByName(self._root,"Button_up",handler(self,self.goTo))
	if  g_tab("TAB_GlobleValue",10353,"Value") and g_player.lv < g_tab("TAB_GlobleValue",10353,"Value") then
		g_gray(g_seekWidgetByName(self._root,"Button_up"))
		
		self.nodes.Text_147:setString(string.format(g_getStrById(3927),g_tab("TAB_GlobleValue",10353,"Value")))
	end	

end

function UIMyHeroHelpUp:goTo( ... )
	-- body
	g_openUIBySouceType(288)
end

function UIMyHeroHelpUp:merge( data )
    local function generateIndex( ty )
        assert(type(ty) == "number")
        -- assert(type(id) == "number")
    	return ty * 1000000  
    end
    -- 合并
    local temp = {}
    local tempx = {}
    local pos = 0
    for i, v in ipairs(data) do
        local index = generateIndex( v[1] )
        local p = temp[index]
        if p then
            local re = tempx[p]
            re[2] = re[2] + v[2]
        else
            table.insert(tempx,{ v[1],v[2]})
            pos = pos + 1
            temp[index] = pos
        end
    end

    return tempx
end


function UIMyHeroHelpUp:ques( ... )
	-- g_openDlgWithName("UIMyHeroSubdue")
	g_openDlgWithName("UIRule",nil,{100})
end

return UIMyHeroHelpUp