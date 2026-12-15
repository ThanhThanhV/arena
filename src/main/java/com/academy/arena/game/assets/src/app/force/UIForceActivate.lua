local UIForceActivate = class("UIForceActivate",UIBase)

function UIForceActivate:initUI()
    self.csbPath = "UI/Prefabs/UIForceActivate.prefab"
	self:createNode()
end

function UIForceActivate:onInit()
    self:initUI()
    self._actions:play("Force_action",false)
    self.data = self._args.data
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.Image_force = g_seekWidgetByName(self._root,"Image_force")
    self.Panel_effect = g_seekWidgetByName(self._root,"Panel_effect")
    self.Text_force_name = g_seekWidgetByName(self._root,"Text_force_name")
    self.Panel_att = g_seekWidgetByName(self._root,"Panel_att")
    self.attlistview = g_seekWidgetByName(self._root,"attlistview")
    self.Text_skill_name = g_seekWidgetByName(self._root,"Text_skill_name")
    self.Text_skill = g_seekWidgetByName(self._root,"Text_skill")
    self.Image_skill_icon = g_seekWidgetByName(self._root,"Image_skill_icon")
    self.Image_back = g_seekWidgetByName(self._root,"Image_back")
    self.nameColor = {
        "9DD7FF",
        "FECBFE",
        "FFD900",
    }
    local data = orbmentCache.getForceAtt(self.data.StarID)[1]
    self.Image_force:loadTexture('ui_forceactivate_'..(self.data.Icon)..'.png',1)
    -- self.nodes.Image_bg:loadTexture('ui_forceactivate_0'..(self.data.Group + 5)..'.png',1)
    self.nodes.Image_23:loadTexture('ui_forceactivate_0'..(self.data.Group - 1)..'.png',1)
    self.nodes.Image_21:loadTexture('ui_forceactivate_0'..(self.data.Group + 2)..'.png',1)
    self.nodes.Image_22:loadTexture('ui_forceactivate_0'..(self.data.Group + 2)..'.png',1)
    g_loadTextureByCode(self.Image_back,'res/images/UIForce/ui_deflector_bg_0'..self.data.Group..'.png',self)
    -- self:loadIcon(self.nodes.Image_title,"UITitle",'title_'..(233 + self.data.Group)..'.png')
    local skill = self:getSkill(self.data.Skill)
    local skillData = g_tab("TAB_Skill",skill)
    self.nodes.Text_skill:setString(skillData.s_Describe)
    self.nodes.Text_skill_name:setString(skillData.s_Name.." Lv "..skillData.Level)
    self:loadIcon(self.nodes.Image_skill_icon,"Skill","skill_"..skillData.Icon)
    UIBase:addTouchEventListenerWithType(self.Image_skill_icon,function()
        g_openDlgWithName("UITipsSkill",nil,{self.data.Skill,skillData.Level})
    end)
    self.Text_force_name:setString(self.data.s_Name)
    self.Text_force_name:setColor(g_getColorOfRGB(self.nameColor[(self.data.Group - 1)]))
    -- GameEffect.createEffect(self,245,function(obj)
    --     self.nodes.Panel_effect:addChild(obj)
    --     GameEffect.setAnimation(obj,0,"animation",true)
    -- end)
    self.nodes.Panel_effect:removeAllChildren()
    local gameEffect = GameEffect.createEffect(self,4,280,nil,function()
        
    end,false,false)
    gameEffect:setPosition(self.nodes.Panel_effect:getContentSize().width/2, self.nodes.Panel_effect:getContentSize().height/2)
    gameEffect:addTo(self.nodes.Panel_effect)
    gameEffect:setAnimation(0,"animation_"..(self.data.Group - 1),false)   
    self.nodes.Panel_effect.effect = gameEffect

    self.nodes.Panel_effect_1:removeAllChildren()
    self.nodes.Panel_effect_1:setZOrder(10)
    local gameEffect = GameEffect.createEffect(self,4,282,nil,nil,false,false)
    gameEffect:setPosition(self.nodes.Panel_effect_1:getContentSize().width/2, self.nodes.Panel_effect_1:getContentSize().height/2)
    gameEffect:addTo(self.nodes.Panel_effect_1)
    gameEffect:setAnimation(0,"animation_"..(self.data.id),true)   
    -- Image_force:loadTexture('ui_forcemain_'..(self.data.Icon)..'.png',1)
    self.nodes.attlistview:stopAllActions()
    self.nodes.attlistview:removeAllChildren()
    self.nodes.attlistview:hide()
    self.nodes.Panel_effect_1:hide()
    local endFunc = function()
        
    end
    local args = {
        parentUI = self, -- 父节点
        listView = self.nodes.attlistview, -- 列表
        num = 2, --每行多少列
        datas = data.u_Attributes, --所有数据
        item = self.nodes.Panel_att, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #data.u_Attributes, --最大数据  应该跟datas 长度 一样
        endFunc = handler(self,endFunc),
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 16 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    g_createListViewItemNew(args)
end

function UIForceActivate:actionsCallBackEventBase(frame)
    local eventName = frame:getEvent()  
    if eventName == "open" then
        self.nodes.Panel_effect_1:show()
        self.nodes.attlistview:show()
        self.nodes.Panel_effect_on:removeAllChildren()
        local gameEffect1 = GameEffect.createEffect(self,4,280,nil,nil,false,false)
        gameEffect1:setPosition(self.nodes.Panel_effect_on:getContentSize().width/2, self.nodes.Panel_effect_on:getContentSize().height/2)
        gameEffect1:addTo(self.nodes.Panel_effect_on)
        gameEffect1:setAnimation(0,"animation_"..(self.data.Group + 2),true) 
    end  
end

function UIForceActivate:updateItem(item)
    local v = item.data
    local Image_att_type = g_seekWidgetByName(item,"Image_att_type")
    local Text_basic_name = g_seekWidgetByName(item,"Text_basic_name")
    local Text_basic_num = g_seekWidgetByName(item,"Text_basic_num")
    local att = g_tab("TAB_Attribute",v[1])
    if att.Percent == 1 then
        Text_basic_num:setString(v[2])
    else
        Text_basic_num:setString(v[2]/100 .."%")    
    end
    Text_basic_name:setString(att.s_Describe)
    self:loadIcon(Image_att_type,"UIAttribute","attribute_"..att.Icon)
end

function UIForceActivate:getSkill(id)
    local lv = 1
    local data = g_tabSrc("TAB_OrbmentSkill")
    for i, v in ipairs(data) do
        if tonumber(v.SkillGroup) == tonumber(id) and tonumber(v.Level) == lv then
            return v.SkillGroup*10 + lv
        end
    end
end

function UIForceActivate:onExit()
    if g_manager:find("UIForce") then
        g_manager:find("UIForce"):showActEffect()
    end
end

return UIForceActivate