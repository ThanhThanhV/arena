local UIMagicShow = class("UIMagicShow", UIBase)

function UIMagicShow:onInit()
	self.csbPath = "res/ccs/UIMagicShow.csb"
	self:createNode()

	g_seekWidgetByName(self._root,"Button_back",handler(self,self.closeUI))
	self.Panel_magic_effect = {}
	self.Text_magic_name = {}
	for i=1,5 do
		table.insert( self.Panel_magic_effect, g_seekWidgetByName(self._root,"Panel_magic_effect_"..i) )
		table.insert( self.Text_magic_name, g_seekWidgetByName(self._root,"Text_magic_name_"..i) )
	end

	for i,v in ipairs(g_tabSrc("TAB_Artifact")) do
		local RoleShapesID = v.RoleShapesID
		self.Text_magic_name[i]:setString(v.s_Name)
		for art,artifact in ipairs(ArtifactCache.artifact) do
			if artifact.configid == i then
				if artifact.skinid > 0 then
					RoleShapesID = g_tab('TAB_ArtifactTrans',artifact.skinid,'RoleShapesID')
					self.Text_magic_name[i]:setString(g_tab('TAB_ArtifactTrans',artifact.skinid,"s_TransName"))
				end
			end
		end
		local Panel_model_effect = GameEffect.createEffect(self,3,RoleShapesID,nil,nil,false,false)
		-- self.Panel_model_effect = GameEffect.createEffect(self,4,v.RoleShapesID,nil,nil,false,false)

		Panel_model_effect:addTo(self.Panel_magic_effect[i])
		Panel_model_effect:setPosition(self.Panel_magic_effect[i]:getContentSize().width/2,self.Panel_magic_effect[i]:getContentSize().height/2)

		local open = false
		for k,m in ipairs(ArtifactCache.artifact) do
			if m.configid == i then
				open = true
			end
		end
		if open then
			Panel_model_effect:setAnimation(0,"holdon",true)
		else
			Panel_model_effect:setAnimation(0,"black",true)
		end
		Panel_model_effect:setScale(0.8)
		
		-- if i >3 then
		-- 	g_gray(Panel_model_effect.effect)
		-- end
		UIBase:addTouchEventListenerWithType(self.Panel_magic_effect[i],function()
			local jump = i
			if #ArtifactCache.artifact > 0 then
	        	if jump > ArtifactCache.artifact[1].configid + 1 then
	            	g_showTipsById(1525)
	            	return
	            end
	        else
            	g_showTipsById(1525)
            	return
            end
			g_manager:find("UIMagic")._type = jump
			g_manager:find("UIMagic"):drawUI(jump)
			if g_manager:find("UIGuildTask") then
				g_closeDlgWithName("UIGuildTask")
			end
			self:closeUI()
		end)

	end

	-- 限购礼包
	g_closeDlgWithName('UISureAgain')

	if self._args.showguide then
		g_openDlgWithName("UIGuide",DlgManager._study,{magicGuide = true})
	end
end

function UIMagicShow:closeUI()
	self:close()
	RechargeCache.pushGift()
end

return UIMagicShow