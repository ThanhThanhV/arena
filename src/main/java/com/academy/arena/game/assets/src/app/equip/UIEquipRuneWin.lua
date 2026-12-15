local UIEquipRuneWin = class("UIEquipRuneWin",UIBase)


function UIEquipRuneWin:onInit()
	self.csbPath = "res/ccs/UIEquipRuneWin.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.oldData = ItemCache.newReaderData(self._args.old_data)
	self.currData = ItemCache.newReaderData(self._args.curr_data)
	dump(self.oldData)
	dump(self.currData)
	self.itemData = g_tab("TAB_Item",self.currData.configid)
	self.Panel_att = g_seekWidgetByName(self._root,"Panel_att")
	self.Panel_skill = g_seekWidgetByName(self._root,"Panel_skill")

	if self.currData.refinelv == 0 then
		self.Panel_att:hide()
		self:drawSkillUI()
	else
		self.Panel_skill:hide()	
		self:drawAttUI()
	end

	local effect = GameEffect.createEffect(self,4,173,nil,nil,false)
    effect:setPosition(self.nodes.Panel_win_effect:getContentSize().width/2,self.nodes.Panel_win_effect:getContentSize().height/2)
    effect:setAnimation(0,"animation",false)
    effect:addTo(self.nodes.Panel_win_effect)
end
function UIEquipRuneWin:showTips( ... )
	dump(self.currData)
	local data  = { score = self.currData.score, configid = self.currData.configid,Quality = self.itemData.Quality,ItemType = self.itemData.ItemType, star = self.itemData.Star,type = self.itemData.ButtonType,count = self.currData.count,data = self.currData}
	g_openDlgWithName("UITipsRunes",nil,data)
end
function UIEquipRuneWin:drawAttUI( ... )
	local Panel_item = g_seekWidgetByName(self.Panel_att,"Panel_item",handler(self,self.showTips))
	local nitem = G_ItemAll:icon({configid = self.currData.configid,netData = self.currData})
	Panel_item:addChild(nitem)
	g_seekWidgetByName(nitem,"Text_num"):hide()

	local Text_name = g_seekWidgetByName(self.Panel_att,"Text_name")
	Text_name:setString(self.itemData.s_Name.."+"..self.currData.refinelv)
	local Text_tips = g_seekWidgetByName(self.Panel_att,"Text_tips")
	local Image_att_bg = g_seekWidgetByName(self.Panel_att,"Image_att_bg")
	local Image_num_bg = g_seekWidgetByName(self.Panel_att,"Image_num_bg")
	if self.currData.refinelv == 1 then
		
		Image_num_bg:show()
		Image_att_bg:hide()
		local Text_now = g_seekWidgetByName(self.Panel_att,"Text_now")
		local Text_after = g_seekWidgetByName(self.Panel_att,"Text_after")

		for i,v in ipairs(self.oldData.prop) do
            if g_tab("TAB_Attribute",v.id,"Percent") == 1 then
                for k,p in ipairs(g_tab("TAB_RuneRefine",1,"u_Attribute")) do
                    if v.id == p[1] then
                        local attData = g_tab("TAB_Attribute",v.id)
						Text_now:setString(attData.s_Describe .." "..v.value )
						break
                    end
                end
            end
        end
		for i,v in ipairs(self.currData.prop) do
            if g_tab("TAB_Attribute",v.id,"Percent") == 1 then
                for k,p in ipairs(g_tab("TAB_RuneRefine",1,"u_Attribute")) do
                    if v.id == p[1] then
                        local attData = g_tab("TAB_Attribute",v.id)
						Text_after:setString(attData.s_Describe .." "..v.value )
						break
                    end
                end
            end
        end
	elseif self.currData.refinelv == 2 then
		Image_att_bg:show()
		Image_num_bg:hide()
		Text_tips:setString(g_getStrById(2920))
		local Text_new = g_seekWidgetByName(self.Panel_att,"Text_new")
		local attId = {}
		for i,v in ipairs(self.oldData.prop) do
            table.insert( attId, v.id )
        end
		for i,v in ipairs(self.currData.prop) do
			if not table.indexOf(attId,v.id) then
				local attData = g_tab("TAB_Attribute",v.id)
				Text_new:setString(attData.s_Describe .." "..v.value/100 .."%" )
			end
		end
		
	end


end

function UIEquipRuneWin:drawSkillUI( ... )
	local Panel_item = g_seekWidgetByName(self.Panel_skill,"Panel_item",handler(self,self.showTips))
	local nitem = G_ItemAll:icon({configid = self.currData.configid,netData = self.currData})
	Panel_item:addChild(nitem)
	g_seekWidgetByName(nitem,"Text_num"):hide()
	local data  = { score = self.currData.score, configid = self.currData.configid,Quality = self.itemData.Quality,ItemType = self.itemData.ItemType, star = self.itemData.Star,type = self.itemData.ButtonType,count = self.currData.count,data = self.currData}

	local Text_name = g_seekWidgetByName(self.Panel_skill,"Text_name")
	Text_name:setString(self.itemData.s_Name)

	for i,v in ipairs(self.oldData.skill) do
		local Panel_runes_skill = g_seekWidgetByName(self.Panel_skill,"Panel_now_"..i)
        
        
        local Text_runeskill_name = g_seekWidgetByName(Panel_runes_skill,"Text_name")
        local data = g_tab("TAB_Skill",v)
       
        -- g_loadTextureByCode(Panel_runes_skill,"res/icon/Skill/skill_"..data.Icon..".png",self)
		local skill = Skill:create({skillId = v,isHide = true })
		Panel_runes_skill:addChild(skill)
        Text_runeskill_name:setString(data.s_Name)
        UIBase:addTouchEventListenerWithType(Panel_runes_skill,function()
            g_openDlgWithName("UITipsSkill",DlgManager._tips,{data.GroupID,data.Level})
        end)
	end
	for i,v in ipairs(self.currData.skill) do
		local Panel_runes_skill = g_seekWidgetByName(self.Panel_skill,"Panel_after_"..i)
        
        
        local Text_runeskill_name = g_seekWidgetByName(Panel_runes_skill,"Text_name")
        local data = g_tab("TAB_Skill",v)
        -- g_loadTextureByCode(Panel_runes_skill,"res/icon/Skill/skill_"..data.Icon..".png",self)
		local skill = Skill:create({skillId = v,isHide = true })
		Panel_runes_skill:addChild(skill)
        Text_runeskill_name:setString(data.s_Name)
        UIBase:addTouchEventListenerWithType(Panel_runes_skill,function()
            g_openDlgWithName("UITipsSkill",DlgManager._tips,{data.GroupID,data.Level})
        end)
	end
end

return UIEquipRuneWin