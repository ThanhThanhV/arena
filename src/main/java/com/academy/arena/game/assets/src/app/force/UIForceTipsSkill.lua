local UIForceTipsSkill = class("UIForceTipsSkill",UIBase)

function UIForceTipsSkill:initUI()
    self.csbPath = "UI/Prefabs/UIForceTipsSkill.prefab"
	self:createNode()
end

function UIForceTipsSkill:onInit()
    self:initUI()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.data = self._args.data
    self.skills = orbmentCache.getOrbSkill(self.data.Skill)
    local skillid = self.skills[1].SkillGroup*10 + 1
    local skillData = g_tab("TAB_Skill",skillid)
    local parent = ccui.Layout:create()
    self.Text_skill_des = self.nodes.Text_skill_des:clone()
    self.Text_skill_des:setString(skillData.s_Describe)
    self.Text_skill_des:getVirtualRenderer():setMaxLineWidth(self.nodes.ListView_skill_des:getContentSize().width - 10)
    self.Text_skill_des:ignoreContentAdaptWithSize(true)
    self.nodes.Text_skill_name:setString(skillData.s_Name)
    self.nodes.ListView_skill_des:pushBackCustomItem(self.Text_skill_des)
    self:loadIcon(self.nodes.Image_skill,"Skill","skill_"..skillData.Icon)
    self:initListView_skill()
end

function UIForceTipsSkill:initListView_skill()
    self.ListView_skill = self.nodes.ListView_skill
    self.nodes.ListView_skill:stopAllActions()
    self.nodes.ListView_skill:removeAllChildren()
    local index = 1
    local level = 0
    if not self._args.orb then
        level = 0
    else
        level = self._args.orb.level  
    end
    dump(index)
    for i,v in ipairs(self.skills) do
        if self._args.orb and v.u_TotalLevel[2] >= level and v.u_TotalLevel[1] <= level then
            index = i
        end
    end
    local args = {
        parentUI = self, -- 父节点
        listView = self.nodes.ListView_skill, -- 列表
        num = 1, --每行多少列
        datas = self.skills, --所有数据
        item = self.nodes.Panel_skill_att, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #self.skills, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 16 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    g_createListViewItemNew(args)
    
    if index > 4 then
        self.nodes.ListView_skill.jumpToIndexFunc(index)
    end
end

function UIForceTipsSkill:updateItem(item)
    local data = item.data
    local Image_select = g_seekWidgetByName(item,"Image_select"):hide()
    local Text_skill_lv = g_seekWidgetByName(item,"Text_skill_lv")
    local Text_skill_des = g_seekWidgetByName(item,"Text_skill_des")
    local Text_lock = g_seekWidgetByName(item,"Text_lock")
    local skillid = data.SkillGroup*10 + data.Level
    local skillData = g_tab("TAB_Skill",skillid)
    Text_skill_lv:setString(skillData.s_Name.." Lv "..data.Level)
    Text_skill_des:setString(skillData.s_Describe)
    Text_lock:setString(string.format(g_getStrById(14161),data.u_TotalLevel[1]))
    local level = 0
    if not self._args.orb then
        level = 0
    else
        level = self._args.orb.level  
    end
    if data.u_TotalLevel[1] > level or (not self._args.orb and item.index == 1) then
        Text_lock:setColor(cc.c3b(255,68,68))
    else
        if self._args.orb and data.u_TotalLevel[2] >= level and data.u_TotalLevel[1] <= level then
            Image_select:show()
            if not self._args.islook then
                self.nodes.Text_skill_name:setString(skillData.s_Name.." "..string.format(g_getStrById(3759),skillData.Level))
                self.Text_skill_des:setString(skillData.s_Describe)
                self.Text_skill_des:getVirtualRenderer():setMaxLineWidth(self.nodes.ListView_skill_des:getContentSize().width- 10)
                self.Text_skill_des:ignoreContentAdaptWithSize(true)
            end
            Text_lock:setColor(cc.c3b(20,150,32))
        elseif data.u_TotalLevel[1] < level then
            Text_lock:setColor(cc.c3b(37,37,37))    
        end    
    end
    if item.index == 1 then
        Text_lock:setString(g_getStrById(4688))
    end
    if self._args.islook then
        if #self.skills == item.index then
            self.nodes.Text_skill_name:setString(skillData.s_Name.." "..string.format(g_getStrById(3759),#self.skills))
            self.Text_skill_des:setString(skillData.s_Describe)
            self.Text_skill_des:getVirtualRenderer():setMaxLineWidth(self.nodes.ListView_skill_des:getContentSize().width- 10)
            self.Text_skill_des:ignoreContentAdaptWithSize(true)
        end
        Image_select:hide()
        Text_lock:setColor(cc.c3b(37,37,37))
    end

end

return UIForceTipsSkill