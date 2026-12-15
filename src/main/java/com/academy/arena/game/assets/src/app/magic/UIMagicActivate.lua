local UIMagicActivate = class("UIMagicActivate",UIBase)

function UIMagicActivate:onInit()
    self.csbPath = "res/ccs/UIMagicActivate.csb"
    self:createNode()

    self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.closeUI))
    g_seekWidgetByName(self._root,"Button_close",handler(self, self.closeUI))

    self.magicId = self._args.magicId
    self.skinId  = self._args.skinId

	local effectId = 0
	if self.magicId == 0 then
		effectId = 112
	else
		effectId = 99
	end

    local effect = GameEffect.createEffect(self,4,effectId,nil,nil,false)
    effect:setPosition(self.nodes.Panel_win_effect:getContentSize().width/2,self.nodes.Panel_win_effect:getContentSize().height/2)
    effect:setAnimation(0,"animation_1",false)
    effect:addTo(self.nodes.Panel_win_effect)

	if self.magicId ~= 0 then
		for i,v in ipairs(g_tabSrc("TAB_Artifact")) do
			if i == self.magicId then
		    	self.Panel_model_effect = GameEffect.createEffect(self,3,v.RoleShapesID,nil,nil,false,false)
			    self.Panel_model_effect:addTo(self.nodes.Panel_magic_effect)
				self.Panel_model_effect:setAnimation(0, 'holdon', true)
			    self.Panel_model_effect:setPosition(self.nodes.Panel_magic_effect:getContentSize().width/2,20)

			    self.nodes.Text_name:setString(v.s_Name)


			    if GAME_NAME == "xiyou" then
			    	g_loadTextureByCode(self.nodes.Image_skill_name,"res/icon/UIMagic/magic_skill_"..v.Icon ..".png",self)
			    end

			    local attData = {}
			    for i,v in ipairs(g_tabSrc("TAB_ArtifactUpgrade")) do
					if v.Lv == 1 then
						attData = v.u_Attribute
					end
				end
			    g_createListViewItem(self,self.nodes.ListView_att,2,attData,self.nodes.Panel_property, handler(self,self.drawAtt))
			end
		end
	else
		for i,v in ipairs(g_tabSrc("TAB_ArtifactTrans")) do
			if v.id == self.skinId then
				print("=================v.id",v.id)
		    	self.Panel_model_effect = GameEffect.createEffect(self,3,v.RoleShapesID,nil,nil,false,false)
			    self.Panel_model_effect:addTo(self.nodes.Panel_magic_effect)
				self.Panel_model_effect:setAnimation(0, 'holdon', true)
			    self.Panel_model_effect:setPosition(self.nodes.Panel_magic_effect:getContentSize().width/2,20)

			    self.nodes.Text_name:setString(v.s_TransName)

			    if GAME_NAME == "xiyou" then
			    	g_loadTextureByCode(self.nodes.Image_skill_name,"res/icon/UIMagic/magic_skill_"..v.Icon ..".png",self)
			    end

			 --    local attData = {}
			 --    for i,v in ipairs(g_tabSrc("TAB_ArtifactUpgrade")) do
				-- 	if v.Lv == 1 then
				-- 		attData = v.u_Attribute
				-- 	end
				-- end
			    g_createListViewItem(self,self.nodes.ListView_att,2,v.u_Attribute,self.nodes.Panel_property, handler(self,self.drawAtt))
			end
		end
	end
end


function UIMagicActivate:drawAtt( item )
	-- dump(item.data)
	local Image_attribute = g_seekWidgetByName(item,"Image_attribute")
	local Text_valu = g_seekWidgetByName(item,"Text_valu")
	g_loadTextureByCode(Image_attribute,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",item.data[1],"Icon")..".png",self)
	if g_tab("TAB_Attribute",item.data[1],"Percent") == 2 then
		Text_valu:setString(string.format("%s:%s",g_tab("TAB_Attribute",item.data[1],"s_Describe"),(item.data[2]/100).."%"))
	else
		Text_valu:setString(string.format("%s:%s",g_tab("TAB_Attribute",item.data[1],"s_Describe"),item.data[2]))
	end
end

function UIMagicActivate:closeUI( ... )
	print("===============================magic",self.magicId)
	if self.magicId == 5 then
		if g_manager:find("UIReward") then
			g_closeDlgWithName("UIReward")
		end
		if GAME_NAME == "xiyou" then
		else
			g_openDlgWithName("UIMagicShow",DlgManager._ui,{showguide = true})
		end
	end
	self:close()
end

return UIMagicActivate
