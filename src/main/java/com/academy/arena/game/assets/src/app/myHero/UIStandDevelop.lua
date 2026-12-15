local UIStandDevelop = class("UIStandDevelop",UIBase)

function UIStandDevelop:onInit()
	self.csbPath = "res/ccs/UIStandDevelop.csb"
	self:createNode()
	self.stand = self._args.stand
	self.newgrade = self._args.newgrade
	self.oldQuality = self._args.oldQuality
	self.newQuality = self._args.newQuality
	self.oldgrade = self._args.oldgrade
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	
	for i,v in ipairs(g_tabSrc("TAB_Stand")) do
		if v.Hero == self.stand.config then
			self.standData = v
		end
	end
	self:drawUI()
	local effect = GameEffect.createEffect(self,4,191,nil,nil,false)
    effect:setPosition(self.nodes.Panel_up_effect:getContentSize().width/2,self.nodes.Panel_up_effect:getContentSize().height/2)
    effect:setAnimation(0,"animation",false)
    effect:addTo(self.nodes.Panel_up_effect)
	self.nodes.Text_name:setString(self.standData.s_Name)
	self.nodes.Text_develop:setString(string.format(g_getStrById(4357),self.stand.grade))
	self.nodes.Text_skilldescribe:setString(self.newgrade.s_Desc)
end

function UIStandDevelop:drawUI()
	local skillInfo = g_tab("TAB_Skill",self.newgrade.u_Skill[1])
	g_loadTextureByCode(self.nodes.Image_skill_icon,"res/icon/Skill/skill_"..skillInfo.Icon..".png",self)
	UIBase:addTouchEventListenerWithType(self.nodes.Panel_skill_show,function ()
		g_openDlgWithName("UITipsSkill",DlgManager._border,{self.newgrade.u_Skill[1],skillInfo.Level,nil,nil,true,nil,self.newgrade.s_Desc})
	end)
	self.nodes.Panel_attnew:setAnchorPoint(0.5,0)
	self:centerDrawAtt(self.newgrade.u_Attr,self.nodes.ListView_attnew_up,self.nodes.Panel_attnew)
	self.nodes.Text_skilldescribe:setString(self.newgrade.s_Desc)
	local des = self.nodes.Text_skilldescribe:clone()
	des:getVirtualRenderer():setMaxLineWidth(360)
	des:setContentSize(360, 0)
	des:ignoreContentAdaptWithSize(true)
	self.nodes.ListView_describe:pushBackCustomItem(des)
	local args = {
	    parentUI = self, -- 父节点
	    listView = self.nodes.ListView_attup, -- 列表
	    num = 2, --每行多少列
	    datas = self.oldQuality, --所有数据
	    item = self.nodes.Panel_up, -- 需要多次创建的控件
	    updateFunc = handler(self,self.upDateList), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #self.oldQuality, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = #self.oldQuality -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
end

function UIStandDevelop:upDateList(item)
	local v = item.data
	local Text_old = g_seekWidgetByName(item,"Text_old")
	local Text_new = g_seekWidgetByName(item,"Text_new")
	local Text_att_1 = g_seekWidgetByName(item,"Text_att_1")
	local Image_change = g_seekWidgetByName(item,"Image_change")
	Text_old:setString(v.s_Desc)
	Text_new:setString(self.newQuality[item.index].s_Desc)
	Text_att_1:setString(v.s_Name)
	Text_new:setColor(g_convertColor(g_tab("TAB_Color",self.newQuality[item.index].Level,"s_Color")))
	Text_old:setColor(g_convertColor(g_tab("TAB_Color",v.Level,"s_Color")))
	if v.Level == self.newQuality[item.index].Level then
		Text_old:setPositionX(Image_change:getPositionX())
		Image_change:hide()
		Text_new:hide()
	end
end

function UIStandDevelop:centerDrawAtt(data, listView, panelitem)
    local rewardDataNum = #data
    local margin = listView:getItemsMargin()
    local allMargin = (rewardDataNum - 1)*margin
    local boder = (listView:getContentSize().width - allMargin - panelitem:getContentSize().width*rewardDataNum)/2
    local layout = nil
    listView:removeAllChildren()
    for i,v in ipairs(data) do
        local Panel_item = panelitem:clone()
        local Text_attnew = g_seekWidgetByName(Panel_item,"Text_attnew")
		local Text_numnew = g_seekWidgetByName(Panel_item,"Text_numnew")
		local attData = g_tab("TAB_Attribute",v[1])
		Text_attnew:setString(attData.s_Describe)
		if i <= 2 then
			Text_attnew:setString(g_getStrById(4487)..attData.s_Describe)
		else
			Text_attnew:setString(attData.s_Describe)
		end
		local oldatt = 0 
		if next(self.oldgrade.u_Attr) and self.oldgrade.u_Attr[i] and next(self.oldgrade.u_Attr[i]) then
			oldatt = self.oldgrade.u_Attr[i][2]
		end
		if attData.Percent == 1 then
			Text_numnew:setString("+"..(v[2] - oldatt))
		else
			Text_numnew:setString("+"..(v[2] - oldatt )/100 .."%")
		end
        -- Panel_item:addChild(nitem)
        if not layout then
            layout = ccui.Layout:create()
            layout:setContentSize(listView:getContentSize().width,panelitem:getContentSize().height)
            layout:setAnchorPoint(0.5,0.5)
            listView:addChild(layout)
        end
        local x = (i-1)*(panelitem:getContentSize().width + margin) + boder
        local centIndex = math.ceil(rewardDataNum / 2)
        local centPos = listView:getContentSize().width / 2
    	Panel_item:setPosition(cc.p(centPos + (i - centIndex) * Panel_item:getContentSize().width,0))
        layout:addChild(Panel_item)
    end
    listView.layout = layout
end


return UIStandDevelop