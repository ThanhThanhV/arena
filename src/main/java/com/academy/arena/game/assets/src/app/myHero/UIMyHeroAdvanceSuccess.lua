local UIMyHeroAdvanceSuccess = class("UIMyHeroAdvanceSuccess",UIBase)

function UIMyHeroAdvanceSuccess:onInit()
	self.csbPath = "res/ccs/UIMyHeroAdvanceSuccess.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))
	self.heroData = self._args.lastHeroData
	self.newHeroData = self._args.newHeroData
	self.breakinfo = self._args.breakinfo
	self.skillInfo = self._args.skillInfo
	self.Panel_att = g_seekWidgetByName(self._root,"Panel_att")
	self.ListView_att = g_seekWidgetByName(self._root,"ListView_att")
	g_seekWidgetByName(self._root,"Text_fight_name")
	self.Text_fight_next = g_seekWidgetByName(self._root,"Text_fight_next")
	self.Text_fight_now = g_seekWidgetByName(self._root,"Text_fight_now")
	self.Panel_advup_effect = g_seekWidgetByName(self._root,"Panel_advup_effect")
	self.Panel_hero = g_seekWidgetByName(self._root,"Panel_hero")
	local item = G_ItemAll:icon({configid = self.heroData.configid,netData = self.heroData})
	self.Panel_hero:addChild(item)

	local StarID = g_tab("TAB_Hero",self.heroData.configid,"StarID")
	local data = LocalData.getElevateStarInfo(StarID,self.heroData.star)

	dump(data)
	dump(self.newHeroData.breaklv)
	for i=1,6 do
		local Image_advance_star_light = g_seekWidgetByName(self._root,"Image_advance_star_light_"..i)
		local Image_advance_star = g_seekWidgetByName(self._root,"Image_advance_star_"..i)
		if i<= data.MaxBreakLv then
			local heroLvUp  = GameEffect.createEffect(self,4,22)
			heroLvUp:addTo(Image_advance_star_light)
			heroLvUp:setPosition(Image_advance_star_light:getContentSize().width/2,Image_advance_star_light:getContentSize().height/2)
			heroLvUp:setAnimation(0,"animation",false)
		end
		if i > data.MaxBreakLv then
			Image_advance_star:hide()
			Image_advance_star_light:hide()
		end
		if i > self.newHeroData.breaklv then
			Image_advance_star_light:hide()
		end
	end
	local args = {
	    parentUI = self, -- 父节点
	    listView = self.ListView_att, -- 列表
	    num = 1, --每行多少列
	    datas = self.breakinfo, --所有数据
	    item = self.Panel_att, -- 需要多次创建的控件
	    updateFunc = handler(self,self.updateHero), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #self.breakinfo, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 40 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)

	self.Text_fight_next:setString(self.newHeroData.fight)
	self.Text_fight_now:setString(self.heroData.fight)

	self.effect = GameEffect.createEffect(self,4,11,nil,nil,false)
	self.effect:setPosition(self.Panel_advup_effect:getContentSize().width/2,self.Panel_advup_effect:getContentSize().height/2)
	self.effect:setAnimation(0,"animation",false)
	self.effect:addTo(self.Panel_advup_effect)
	AudioUtils.playEffect('ui_getgoodsmall')

end

function UIMyHeroAdvanceSuccess:updateHero(Panel_attr)
	local v = Panel_attr.data
	local Text_att = g_seekWidgetByName(Panel_attr,"Text_att")
	local Text_att_now = g_seekWidgetByName(Panel_attr,"Text_att_now")
	local Text_att_next = g_seekWidgetByName(Panel_attr,"Text_att_next")
	local Image_arrow_4 = g_seekWidgetByName(Panel_attr,"Image_arrow_4")
	local Image_attribute_icon = g_seekWidgetByName(Panel_attr,"Image_icon")
	local attData = g_tab("TAB_Attribute",v.id)
    g_loadTextureByCode(Image_attribute_icon,"res/icon/UIAttribute/attribute_" .. attData.Icon ..".png",self)
	Text_att:setString(attData.s_Describe)
	if v.id == 999 then
		Text_att_now:setString(v._now)
		Text_att_next:setString(v._next)
	else
		Text_att_now:setString(HeroCache.getHeroAttValue(self.heroData,v.id))
		Text_att_next:setString(v.value)
	end
end

function UIMyHeroAdvanceSuccess:closeUI( ... )
	if self.skillInfo then
		g_openDlgWithName("UISkillActivate",nil,{skillInfo = self.skillInfo})
	end
	if self.close then
		self:releaseChildren()
		self:close()
	end	
end

function UIMyHeroAdvanceSuccess:releaseChildren()
	self.ListView_att:removeAllItems()
	if self.effect then
		self.effect:destroy()
		self.effect = nil
	end
	g_realease_heroup_uieffect()
end

return UIMyHeroAdvanceSuccess