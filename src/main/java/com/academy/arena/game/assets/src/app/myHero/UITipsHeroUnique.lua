local UITipsHeroUnique = class("UITipsHeroUnique",UIBase)

function UITipsHeroUnique:onInit()
	self.csbPath = "res/ccs/UITipsHeroUnique.csb"
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_27, function()
		g_openDlgWithName("UIRule",DlgManager._tips,{92})
	end)
	self:drawUI()
end

function UITipsHeroUnique:drawUI()
	dump(self._args.item)
	local levelcfg = self:getExclsLevel(self._args.item.configid, self._args.item.level)
	dump(levelcfg)
	local gradecfg = self:getExclsGrade(self._args.item.configid, self._args.item.grade)
	self.nodes.Text_score:setString(levelcfg.LevelScore + gradecfg.GradeScore)
	self.nodes.Text_65:setString(string.format(g_getStrById(361), self._args.item.level))
	local gitem = g_itemnodes_cp['ItemShow']:clone()
	gitem:setPosition(cc.p(0,0))
	for i,v in ipairs(g_seekWidgetByName(gitem, 'Panel_root'):getChildren()) do
		if v:getName() == 'Image_bg' or v:getName() == 'Image_icon' or v:getName() == 'eff_panel' then
		else
			v:hide()
		end
	end
	local eff_panel = g_seekWidgetByName(gitem,"eff_panel")
    eff_panel:removeAllChildren()
    local effect  = GameEffect.createEffect(self,4,18,nil,nil,false,false)
    effect:addTo(eff_panel)
    effect:setPosition(eff_panel:getContentSize().width/2,eff_panel:getContentSize().height/2 )
    if gradecfg.Quality == 4 then
        effect:setAnimation(0,"animation_2",true)
    elseif  gradecfg.Quality >= 5 then  
        effect:setAnimation(0,"animation_1",true) 
    elseif  gradecfg.Quality == 3 then  
        effect:setAnimation(0,"animation_3",true) 
    end
	g_seekWidgetByName(gitem, 'Image_bg'):loadTexture("quality_bg_" .. gradecfg.Quality .. ".png",1)
	g_loadTextureByCode(g_seekWidgetByName(gitem, 'Image_icon'),"res/icon/UIHeroUnique/herounique_"..g_tab('TAB_Exclusive', self._args.item.configid, 'Icon')..".png",self)
	self.nodes.Panel_item:addChild(gitem)
	self.nodes.Text_unique_name:setString(g_tab('TAB_Exclusive', self._args.item.configid, 's_Name'))
	g_setLabelScale(self.nodes.Text_unique_name)
	self.nodes.Text_unique_name:setColor(g_getColor(gradecfg.Quality + 1))
	self.nodes.Text_hero_name:setString(string.format(g_getStrById(3554), g_tab('TAB_Hero', g_tab('TAB_Exclusive', self._args.item.configid, 'Hero'), 's_Name')))

	local Panel_basic = self.nodes.Panel_basic:clone()
	local Text_jihuo = g_seekWidgetByName(Panel_basic, 'Text_jihuo')
	local ListView_basic = g_seekWidgetByName(Panel_basic, 'ListView_basic')
	local u_Attitude = {}
	for i,v in ipairs(levelcfg.u_Attitude) do
		local insert
		for m,n in ipairs(gradecfg.u_Attitude) do
			if n[1] == v[1] then
				table.insert(u_Attitude, {v[1], v[2] + n[2]})
				insert = true
				break
			end
		end
		if not insert then
			table.insert(u_Attitude, v)
		end
	end
	dump(u_Attitude)

	local u_att = {}
	local grade
	for i,v in ipairs(g_tabSrc('TAB_ExclusiveGrade')) do
		if v.Type == self._args.item.configid and v.Grade == self._args.item.grade then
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
	local lvtyppe = g_tab('TAB_Exclusive', self._args.item.configid, 'LvType')
	for i,v in ipairs(g_tabSrc('TAB_ExclusiveLevel')) do
		if v.LvType == lvtyppe and v.Level <= self._args.item.level then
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

	local args = {
	    parentUI = self, -- 父节点
	    listView = ListView_basic, -- 列表
	    num = 1, --每行多少列
	    datas = argsdata, --所有数据
	    item = self.nodes.Panel_basic_att, -- 需要多次创建的控件
	    updateFunc = handler(self,self.updateAttrItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #argsdata, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = #argsdata -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
	ListView_basic:setContentSize(ListView_basic:getContentSize().width, self.nodes.Panel_basic_att:getContentSize().height * math.ceil(#argsdata))
	local Text_basic_des = g_seekWidgetByName(Panel_basic, 'Text_basic_des')
	Text_basic_des:setPosition(cc.p(Text_basic_des:getPositionX(), ListView_basic:getContentSize().height + 15))
	local Text_jihuo = g_seekWidgetByName(Panel_basic, 'Text_jihuo')
	Text_jihuo:setPosition(cc.p(Text_jihuo:getPositionX(), ListView_basic:getContentSize().height + 15))
	local ListView_basic = g_seekWidgetByName(Panel_basic, 'ListView_basic')
	ListView_basic:setPosition(cc.p(0, 0))
	Panel_basic:setContentSize(Panel_basic:getContentSize().width, Text_basic_des:getContentSize().height + ListView_basic:getContentSize().height + 15)
	self.nodes.Panel_view_2:addChild(Panel_basic)

	local Panel_suits = self.nodes.Panel_suits:clone()
	local ListView_suits = g_seekWidgetByName(Panel_suits, 'ListView_suits')
	local suitsdata = {}
	for i,v in ipairs(g_tabSrc('TAB_ExclusiveGrade')) do
		if v.Type == self._args.item.configid then
			table.insert(suitsdata, v)
		end
	end
	local suithei = 0
	self.listHeight = 0
	for i,v in ipairs(suitsdata) do
		local Panel_single_att = self.nodes.Panel_single_att:clone()
		Panel_single_att.data = v
		self:updateSuitItem(Panel_single_att)
		suithei = suithei + Panel_single_att:getContentSize().height + 8
		ListView_suits:pushBackCustomItem(Panel_single_att)
	end
	ListView_suits:setContentSize(ListView_suits:getContentSize().width, suithei)
	local Text_suits_des = g_seekWidgetByName(Panel_suits, 'Text_suits_des')
	Text_suits_des:setPosition(cc.p(Text_suits_des:getPositionX(), ListView_suits:getContentSize().height + 15))
	Panel_suits:setContentSize(Panel_suits:getContentSize().width, Text_suits_des:getContentSize().height + ListView_suits:getContentSize().height + 15)
	self.nodes.Panel_view_2:addChild(Panel_suits)

	local Text_account = self.nodes.Text_account:clone()
	Text_account:setString(g_tab('TAB_Exclusive', self._args.item.configid, 's_Describe'))
    Text_account:getVirtualRenderer():setMaxLineWidth(Text_account:getContentSize().width)
    Text_account:ignoreContentAdaptWithSize(true)
	self.nodes.Panel_view_2:addChild(Text_account)

	local panel_put
	self.nodes.Image_black:hide()
	Text_jihuo:hide()
	if self._args.unactive then
		Text_jihuo:show()
		panel_put = self.nodes.Panel_put_btn:clone()
		g_seekWidgetByName(panel_put, 'Text_put'):setString(g_getStrById(231))
		g_seekWidgetByName(panel_put, 'Button_put', handler(self, self.btnActiveHandler))
		self.nodes.Image_black:show()
	elseif self._args.inpak then
		panel_put = self.nodes.Panel_put_btn_0:clone()
		g_seekWidgetByName(panel_put, 'Button_put', handler(self, self.btnResolveHandler))
		g_seekWidgetByName(panel_put, 'Button_put_0', handler(self, self.btnUseitemHandler))
	elseif self._args.look then
 	else
		panel_put = self.nodes.Panel_put_btn:clone()
		g_seekWidgetByName(panel_put, 'Text_put'):setString(g_getStrById(3555))
		g_seekWidgetByName(panel_put, 'Button_put', handler(self, self.btnActiveHandler))
	end
	local totaly = 0
	if panel_put then
		self.nodes.Panel_view_2:addChild(panel_put)
	else
		totaly = 20
	end
	
	for i,v in ipairs(self.nodes.Panel_view_2:getChildren()) do
		totaly = totaly + v:getContentSize().height
	end
	self.nodes.Panel_view_2:setContentSize(self.nodes.Panel_view_2:getContentSize().width, totaly)
	self.nodes.Image_Sure_Gg:setContentSize(self.nodes.Image_Sure_Gg:getContentSize().width, self.nodes.Image_show_pes:getContentSize().height + totaly + 20)

	local addy = 0
	local childrens = self.nodes.Panel_view_2:getChildren()
	for i,v in ipairs(childrens) do
		addy = addy + v:getContentSize().height
		if i > #childrens - 1 then
			v:setPosition(cc.p(0, totaly - addy - 15))
		else
			v:setPosition(cc.p(0, totaly - addy))
		end
	end
end

function UITipsHeroUnique:btnActiveHandler()
	g_openDlgWithName('UIHeroUniqueRaise', nil, self._args)
	self:close()
end

function UITipsHeroUnique:btnResolveHandler()
	g_openDlgWithName('UIHeroUniqueResolve', nil, self._args)
	self:close()
end

function UITipsHeroUnique:btnUseitemHandler()
	local configid = g_tab('TAB_Exclusive', self._args.item.configid, 'Hero')
	for i,v in ipairs(HeroCache.heroInfo) do
		if v.configid == configid then
			g_openDlgWithName('UIMyHero',DlgManager._ui,{SourceWay = true,EquipWay = true,heroid = v.id})
			break
		end
	end
end

function UITipsHeroUnique:updateAttrItem(item)
	local Image_att_type = g_seekWidgetByName(item, 'Image_att_type')
	g_loadTextureByCode(Image_att_type,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",item.data[1],"Icon")..".png",self)
	local Text_basic_name = g_seekWidgetByName(item, 'Text_basic_name')
	Text_basic_name:setString(g_tab("TAB_Attribute",item.data[1],"s_Describe"))
	local Text_basic_num = g_seekWidgetByName(item, 'Text_basic_num')
	if g_tab("TAB_Attribute",item.data[1],"Percent") == 2 then
		Text_basic_num:setString("+"..item.data[2]/100 .."%")
	else
		Text_basic_num:setString("+"..item.data[2])   
	end
end

function UITipsHeroUnique:updateSuitItem(item)
	local Image_light = g_seekWidgetByName(item, 'Image_light')
	local Text_suits_name = g_seekWidgetByName(item, 'Text_suits_name')
	local Image_no_light = g_seekWidgetByName(item,"Image_no_light")
	if item.data.Grade <= self._args.item.grade and self._args.item.heroid > 0 then
		Image_light:show()
		Text_suits_name:setColor(g_convertColor('822F19'))
	else
		Image_light:hide()
		Text_suits_name:setColor(g_convertColor('796F5A'))
	end
	Text_suits_name:setString(item.data.s_AttDes)
    Text_suits_name:getVirtualRenderer():setMaxLineWidth(Text_suits_name:getContentSize().width)
    Text_suits_name:ignoreContentAdaptWithSize(true)
    self.listHeight = self.listHeight + Text_suits_name:getContentSize().height
    item:setPositionY(self.listHeight)
    item:setContentSize(item:getContentSize().width,Text_suits_name:getContentSize().height + 15)
    -- Text_suits_name:setPositionY(Text_suits_name:getPositionY() - )
    Image_light:setPositionY((Image_light:getContentSize().height / 2 + Text_suits_name:getContentSize().height + 10) / 2)
    Image_no_light:setPositionY((Image_light:getContentSize().height / 2 + Text_suits_name:getContentSize().height + 10) / 2)

    -- Text_suits_name:setPositionY(Text_suits_name:getContentSize().height / 2  - Text_suits_name:getContentSize().height  / 2)
    
    -- Text_suits_name:setPositionY(Image_light:getPositionY())
    -- Image_light:setPositionY(Text_suits_name:getPositionY())
    -- item:setContentSize(item:getContentSize().width, self.listHeight / 6 + 30)

end

function UITipsHeroUnique:getExclsGrade(config, grade)
	for i,v in ipairs(g_tabSrc('TAB_ExclusiveGrade')) do
		if v.Type == config and v.Grade == grade then
			return v
		end
	end
end

function UITipsHeroUnique:getExclsLevel(config, level)
	for i,v in ipairs(g_tabSrc('TAB_ExclusiveLevel')) do
		if v.LvType == g_tab('TAB_Exclusive', config, 'LvType') and v.Level == level then
			return v
		end
	end
end

return UITipsHeroUnique