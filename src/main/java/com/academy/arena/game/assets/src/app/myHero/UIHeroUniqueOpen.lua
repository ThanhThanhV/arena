local UIHeroUniqueOpen = class("UIHeroUniqueOpen",UIBase)

function UIHeroUniqueOpen:onInit()
	self.csbPath = "res/ccs/UIHeroUniqueOpen.csb"
	self:createNode()
	

	local gitem = g_itemnodes_cp['ItemShow']:clone()
	gitem:setPosition(cc.p(0,0))
	for i,v in ipairs(g_seekWidgetByName(gitem, 'Panel_root'):getChildren()) do
		if v:getName() == 'Image_icon' then
		else
			v:hide()
		end
	end
	for i,v in ipairs(g_tabSrc('TAB_ExclusiveGrade')) do
		if v.Type == self._args.item.configid then
			self.nodes.Text_get_skill:setString(v.s_AttDes)
			g_seekWidgetByName(gitem, 'Image_bg'):loadTexture("quality_bg_" .. v.Quality .. ".png",1)
			break
		end
	end
	
	g_loadTextureByCode(g_seekWidgetByName(gitem, 'Image_icon'),"res/icon/UIHeroUnique/herounique_"..g_tab('TAB_Exclusive', self._args.item.configid, 'Icon')..".png",self)
	self.nodes.Panel_item:removeAllChildren()
	self.nodes.Panel_item:addChild(gitem)

	dump(self._args)

	for i,v in ipairs(g_tabSrc('TAB_Exclusive')) do
		if v.id == self._args.item.configid then
			local modelid = LocalData.getHeroBaseInfo(v.Hero, g_tab('TAB_Hero', v.Hero, 'InitialStar')).RoleShapesID
			dump(modelid)
			local skinid = HeroCache.getHeroInfo(self._args.heroid).skinid
			dump(skinid)
			if skinid > 0 then
				for m,n in pairs(SkinCache.skinList) do
			        if g_tab("TAB_Skin",n.configid,"HeroId") == v.Hero and skinid == n.configid then
			            modelid = modelid..g_tab("TAB_Skin",n.configid,"s_ModelId")
			        end
			    end
			end
			local effect = GameEffect:create(self,0, modelid, nil, nil, false, true)
			effect:setScale(0.8)
			effect:setPosition(self.nodes.Panel_hero_effect:getContentSize().width / 2, 0)
			effect:addTo(self.nodes.Panel_hero_effect)
			effect:setAnimation(1, 'holdon', true)
			self.nodes.Text_unique_name:setString(v.s_Name)
			break
		end
	end

	local len
	for i,v in ipairs(g_tabSrc('TAB_ExclusiveLevel')) do
		if v.LvType == g_tab('TAB_Exclusive', self._args.item.configid, 'LvType') and v.Level == 1 then
			len = #v.u_Attitude
			for m,n in ipairs(v.u_Attitude) do
				local Panel_att = g_seekWidgetByName(self._root, 'Panel_att_'..m)
				local Image_att_type = g_seekWidgetByName(Panel_att, 'Image_att_type')
				g_loadTextureByCode(Image_att_type,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",n[1],"Icon")..".png",self)
				local Text_basic_name = g_seekWidgetByName(Panel_att, 'Text_basic_name')
				Text_basic_name:setString(g_tab("TAB_Attribute",n[1],"s_Describe"))
				local Text_basic_num = g_seekWidgetByName(Panel_att, 'Text_basic_num')
				if g_tab("TAB_Attribute",n[1],"Percent") == 2 then
					Text_basic_num:setString("+"..n[2]/100 .."%")
				else
					Text_basic_num:setString("+"..n[2])   
				end
			end
		end
	end
	for i=1,4 do
		if i <= len then
		else
			g_seekWidgetByName(self._root, 'Panel_att_'..i):hide()
		end
	end

	self.needPlayUIAction = nil
	self._actions:play("item_dowm_action",false)
end
function UIHeroUniqueOpen:actionsCallBackEventBase(frame)
	local eventName = frame:getEvent()  
    if eventName == "end" then
    	local efect = GameEffect.createEffect(self,4,208,nil, function()
    		self._actions:play("open_action",false)
    		self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.closeUI))
    	end)
		efect:addTo(self.nodes.Panel_effect)
		efect:setPosition(self.nodes.Panel_effect:getContentSize().width/2, self.nodes.Panel_effect:getContentSize().height/2)
		efect:setAnimation(0,"animation",true)
	elseif eventName == 'end_1' then
		self.open = true
		g_openDlgWithName('UIHeroUniqueBili')
	end
end

function UIHeroUniqueOpen:closeUI()
	if self.open then
	else
		if g_manager:find('UIMyHero') then
			g_manager:find('UIMyHero'):activeEeleExclusive()
		end
	end
	self:close()
end

return UIHeroUniqueOpen