local UIAllHeroMessage = class("UIAllHeroMessage",UIBase)

function UIAllHeroMessage:onInit()
    self.csbPath = "res/ccs/UIAllHeroMessage.csb"
    self:createNode()
    self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

    self.data = CompetitionCache.lookHeroData
    self.hero = g_tab("TAB_Hero",self.data.configid)
    self.Panel_102 = g_seekWidgetByName(self._root,"Panel_102")
    local nitem = G_ItemAll:icon({configid = self.data.configid,netData = self.data})
    self.Panel_102:addChild(nitem)
    self.Text_hero_name = g_seekWidgetByName(self._root,"Text_hero_name")
    self.Text_hero_name:setString(self.hero.s_Name)
    self.Text_advanced_des = g_seekWidgetByName(self._root,"Text_advanced_des")
    self.HeroTypes = {
		"common_28.png",
		"common_29.png",
		"common_30.png",
		"common_31.png",
	}
    self.Image_culture_attribute = g_seekWidgetByName(self._root,"Image_culture_attribute")
    self.Image_culture_attribute:loadTexture(self.HeroTypes[self.hero.HeroType],1)

    self.step = {}
	self.step_bg = {}
	-- dump(self.data.breaklv)
	local elevateStarInfo = LocalData.getElevateStarInfo(self.data.configid,self.data.star)
	local maxBreakLv = elevateStarInfo.MaxBreakLv
    for i=1,6 do
        local step = g_seekWidgetByName(self._root,"Image_step_"..i)
        local step_bg = g_seekWidgetByName(self._root,"Image_step_bg_"..i)
        if self.data.breaklv <i then
            step:hide()
        else
            step_bg:show()    
		end
		if i >maxBreakLv then
			step:hide()
			step_bg:hide()
		end
        table.insert( self.step,step )
        table.insert( self.step_bg,step_bg )
    end

    self.Text_culture_power = g_seekWidgetByName(self._root,"Text_culture_power")
    self.Text_culture_power:setString(self.data.fight)
    self.att = {}

    for i=2,5 do
        local att = g_seekWidgetByName(self._root,"Panel_att_"..i)
        local Image_att_icon = g_seekWidgetByName(att,"Image_att_icon")
        local Text_att_name = g_seekWidgetByName(att,"Text_att_name")
        local Text_att_num = g_seekWidgetByName(att,"Text_att_num")

		local attNum = g_tab("TAB_Attribute",i)
		-- dump(attNum)
        local match = false
		for k,p in ipairs(self.data.attribute) do
            if p.id == i+16 then
                Text_att_num:setString(p.value)
                Text_att_name:setString(attNum.s_Describe)
                g_loadTextureByCode(Image_att_icon,"res/icon/UIAttribute/attribute_"..attNum.Icon..".png",self)
            end    
        end    
        table.insert( self.att,att )
    end

    self.Button_culture_mark = g_seekWidgetByName(self._root,"Button_culture_mark",handler(self,self.mark)):hide()
    self.Button_comment = g_seekWidgetByName(self._root,"Button_comment",handler(self,self.comment)):hide()


    self.ListView_1 = g_seekWidgetByName(self._root,"ListView_1")
    self.Panel_skill = g_seekWidgetByName(self._root,"Panel_skill")
    self.Panel_line = g_seekWidgetByName(self._root,"Panel_line")
    local skillItem = self.Panel_skill
    local line = self.Panel_line





    self.skill = {}
    if #self.data.fixed_skill ~= 0 then
        for i=1,#self.data.fixed_skill do
            local skill = self.nodes.Panel_skills:clone()
            table.insert( self.skill,skill )
    
            local skillNetInfo = self.data.fixed_skill[i]
            local Image_skill_icon = g_seekWidgetByName(skill,"Image_skill_icon")
            local Image_skill_bg = g_seekWidgetByName(skill,"Image_skill_bg")
            g_disGray(skill)
            g_disGray(Image_skill_icon)
            if self.hero.u_SkillID[i] and self.hero.u_SkillID[i] ~= 0 and skillNetInfo then
                local nowLv = skillNetInfo.lv
                if nowLv == 0 then
                    nowLv = 1
                end
                local skillGroupId = self.hero.u_SkillID[i]
                local skillInfo = LocalData.skillModel[skillGroupId][nowLv]
                local icon = skillInfo.Icon
                local Quality = skillInfo.Quality
                skill:show()
                local Text_skill_lv = g_seekWidgetByName(skill,"Text_skill_lv")
                g_loadTextureByCode(Image_skill_icon,"res/icon/Skill/skill_"..icon ..".png",self)
                UIBase:addTouchEventListenerWithType(Image_skill_icon,function()
                    g_openDlgWithName("UITipsSkill",DlgManager._border,{skillGroupId,nowLv,skillNetInfo.unlock})
                end)
                Image_skill_bg:loadTexture("quality_bg_" .. Quality .. ".png",1)
                Text_skill_lv:setString(nowLv)
                if skillNetInfo.unlock == 0 then
                    g_gray(skill)
                    g_gray(Image_skill_icon)
                end
            else
                skill:hide()
            end
            self.nodes.ListView_skill:pushBackCustomItem(skill)

        end
    end
    


    -- self.gifskill = {}
    -- for i=1,3 do
    --     local gifskill = g_seekWidgetByName(self._root,"Image_gifskill_bg_"..i):hide()
    --     table.insert(self.gifskill,gifskill )
    -- end
	dump(self.data.learn_skill)
	self.Text_296 = g_seekWidgetByName(skillItem,"Text_296")

	if #self.data.learn_skill ~= 0 then
		self.nodes.Text_296:hide()
		for i,v in ipairs(self.data.learn_skill) do
			-- v:show()
            local skill = self.nodes.Panel_skills:clone()
			local Image_gifskill_icon = g_seekWidgetByName(skill,"Image_skill_icon")
			local Text_gifskill_lv = g_seekWidgetByName(skill,"Text_skill_lv")
            local Image_skill_bg = g_seekWidgetByName(skill,"Image_skill_bg")

			if self.data.learn_skill[i] and self.data.learn_skill[i] ~= 0 and self.data.learn_skill[i] > 0 then
				local skillData = g_tab("TAB_Skill",self.data.learn_skill[i])
				Image_skill_bg:loadTexture("quality_bg_" .. skillData.Quality .. ".png",1)
				g_loadTextureByCode(Image_gifskill_icon,"res/icon/Skill/skill_"..skillData.Icon..".png",self)
				Image_gifskill_icon:show()
				Text_gifskill_lv:setString(skillData.Level)
				UIBase:addTouchEventListenerWithType(skill,function()
					g_openDlgWithName("UITipsSkill",DlgManager._border,{self.data.learn_skill[i],skillData.Level})
				end)
			else
				Image_gifskill_icon:hide()
				Text_gifskill_lv:setString("")
				Image_skill_bg:loadTexture("quality_bg_0.png",1)
			end

            self.nodes.ListView_gifskill:pushBackCustomItem(skill)
		end
	end
    local att1 = {18,19,20,21}
    local att2 = {}
    for i,v in ipairs(self.data.attribute) do
        if not table.indexOf(att1,v.id)  then
            table.insert( att2, v )
        end
    end
    local args = {
        parentUI = self, -- 父节点
        listView = self.nodes.ListView_special, -- 列表
        num = 2, --每行多少列
        datas = att2, --所有数据
        item = self.nodes.Panel_special, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #att2, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = #att2 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    g_createListViewItemNew(args)
   
   
end

function UIAllHeroMessage:updateItem( item )
    local data = item.data
    local Image_sp_icon = g_seekWidgetByName(item,"Image_sp_icon")
    local Text_sp_name = g_seekWidgetByName(item,"Text_sp_name")
    local Text_sp_num = g_seekWidgetByName(item,"Text_sp_num")

    local attNum = g_tab("TAB_Attribute",data.id)
    dump(data.id)
    print(attNum.Percent)
    if attNum.Percent == 1 then
        Text_sp_num:setString(data.value)
    else
        Text_sp_num:setString(data.value/100 .."%")    
    end
    Text_sp_name:setString(attNum.s_Describe)
    g_loadTextureByCode(Image_sp_icon,"res/icon/UIAttribute/attribute_"..attNum.Icon..".png",self)
end

return UIAllHeroMessage