
local UITipsForce = class("UITipsForce",UIBase)

function UITipsForce:initUI()
    display.loadSpriteFrames('res/plist/UIForce.plist','res/plist/UIForce.png')
    self.csbPath = "UI/Prefabs/UITipsForce.prefab"
	self:createNode()
    
end
function UITipsForce:onInit()
    self:initUI()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.data = self._args.data
    dump(self.data)
    local orbmentData = orbmentCache.getOrbmentByConfigid(self._args.id)
    local star = 1
    if  orbmentData then
        star = orbmentData.star
    end
    self.stardata = orbmentCache.getForceAtt(self.data.StarID)
    self.orbmentData = orbmentData
    if self._args.orbmentData then
        self.orbmentData = self._args.orbmentData
        star = self.orbmentData.star
    end
    self.Panel_force_star = g_seekWidgetByName(self._root,"Panel_force_star")
    self.Panel_force_star.initx = self.Panel_force_star:getPositionX()
    local Quality = g_tab("TAB_Item",self.data.Icon,"Quality") + 1
    self:loadIcon(self.nodes.Image_show_pes,"TipsQuality","tipsquality_"..Quality)
    local nitem = G_ItemAll:icon({configid = self.data.Icon,netData = {configid = self.data.Icon,count = 0, star = star}})
    self.nodes.Panel_item:addChild(nitem)
    self.nodes.Text_runes_name:setString(self.data.s_Name)
    self.nodes.Text_type_show:setString(self.data.s_GroupName)   
    local starData = orbmentCache.getForceAtt(self.data.StarID)
    local skill = self:getSkill(self.data.Skill)
    local skillData = g_tab("TAB_Skill",skill)
    self.nodes.Text_force_level:setString(string.format(g_getStrById(3759), skillData.Level))
    self.nodes.Text_runes_name:setColor(g_getColorOfRGB(g_tab("TAB_Color",Quality,"s_Color")))
    local star_1 = g_seekWidgetByName(self.Panel_force_star,"Image_star_1")
    local starData = orbmentCache.getForceAtt(self.data.StarID)
    dump(orbmentCache.getOrbmentByConfigid(tonumber(self._args.id)))
    for i=1,7 do
        local Image_star = g_seekWidgetByName(self.Panel_force_star,"Image_star_"..i):hide()
        if i <= #starData then
            Image_star:show()
            if i <= star then
                Image_star:loadTexture("star_1.png",1)
            else
                Image_star:loadTexture("star_0.png",1)
            end
        end
    end
    self.Panel_force_star:setPositionX(self.Panel_force_star.initx - (#starData - 1)* 0.9 * (star_1:getContentSize().width - 15) / 2 + ((self.Panel_force_star:getContentSize().width - 25) / 2))
    self:drawUI()
end

function UIMyHero:getSkill(id)
    local lv = 1
    local orbmentData = orbmentCache.getOrbmentByConfigid(tonumber(self._args.id))
    if orbmentData then
        lv = orbmentData.skill_lv
    end
    local data = g_tabSrc("TAB_OrbmentSkill")
    local skillLevel = 1
    for i, v in ipairs(data) do
        if tonumber(v.SkillGroup) == tonumber(id) and tonumber(v.Level) == lv then
            skillLevel = v.SkillGroup*10 + v.Level
        end
    end
    return skillLevel
end

function UITipsForce:drawUI()
    self.height = 0
    local parent = ccui.Layout:create()
    local item1 = self.nodes.Panel_basic:clone()
    item1:setPosition(0,0)
    self:drawItem1(item1)
    self.height = self.height + item1:getContentSize().height
    parent:addChild(item1)
    local item2 = self.nodes.Panel_crystal:clone()
    item2:setPosition(0,-self.height)
    self:drawItem2(item2)
    if item2:isVisible() then
        parent:addChild(item2)
    end
    local item3 = self.nodes.Panel_crystal_skill:clone()
    item3:setPosition(0,-self.height)
    self:drawItem3(item3)
    self.height = self.height + item3:getContentSize().height
    parent:addChild(item3)
    local item4 = nil
    if self._args.heroData then
        self.nodes.Panel_puton_btn:hide()  
        self.nodes.Panel_unloads_btn_1:show()  
        item4 = self.nodes.Panel_unloads_btn_1:clone()
        self.Button_unloads = g_seekWidgetByName(item4,"Button_unloads",handler(self,self.unloads))
        self.Button_change = g_seekWidgetByName(item4,"Button_change",handler(self,self.change))
        self.Button_hardening = g_seekWidgetByName(item4,"Button_recast",handler(self,self.hardening))
    else
        self.nodes.Panel_puton_btn:show()  
        self.nodes.Panel_unloads_btn_1:hide()  
        item4 = self.nodes.Panel_puton_btn:clone()
        self.Button_resolve = g_seekWidgetByName(item4,"Button_resolve",handler(self,self.resolve))
        self.Button_puton = g_seekWidgetByName(item4,"Button_puton",handler(self,self.hardening))
        if self.orbmentData and #self.stardata <= self.orbmentData.star then
            
        else
            self.Button_resolve:hide()
            self.Button_puton:setPositionX(self.nodes.Panel_puton_btn:getContentSize().width / 2)   
        end
    end
    self.height = self.height + item4:getContentSize().height
    item4:setPosition(0,-self.height)
    if g_manager:find("UISpaceHeroMessage") then
        self.height = self.height - item4:getContentSize().height
        self.nodes.Panel_puton_btn:hide()  
        self.nodes.Panel_unloads_btn_1:hide()  
    else
        parent:addChild(item4)
    end
    self.nodes.Image_Sure_Gg:setContentSize(self.nodes.Image_Sure_Gg:getContentSize().width,self.height + self.nodes.Image_show_pes:getContentSize().height)
    self.nodes.ListView_show:pushBackCustomItem(parent)
end

function UITipsForce:drawItem1(item1)
    local ListView_att_cys = g_seekWidgetByName(item1,"ListView_basic")
    local Text_treasure_level = g_seekWidgetByName(item1,"Text_treasure_level")
    Text_treasure_level:setString(string.format(g_getStrById(14373),#orbmentCache.getOrbmentByConfigid(tonumber(self._args.id),self.data.StarID).grid,self.data.GemLimit))
    local star = 1
    if self.orbmentData then
        star = self.orbmentData.star
    end
    self:drawAtt(ListView_att_cys,self.nodes.Panel_basic_att,self.stardata[star].u_Attributes)
end

function UITipsForce:drawItem2(item2) 
    local allAtt = {}
    local lv = 0
    local num = 0
    if self.orbmentData then
        for i, v in ipairs(self.orbmentData.grid) do
            if tonumber(v.value) ~= 0 then
                num = num + 1
                local data = orbmentCache.getOrbData(tonumber(v.value))
                local att = data.u_Attributes
                for i_, v_ in ipairs(att) do
                    table.insert(allAtt,v_)
                end
                lv = lv + data.Level
            end
        end
    end    
    local Text_crystal_level = g_seekWidgetByName(item2,"Text_crystal_level")
    Text_crystal_level:setString(string.format(g_getStrById(14162),lv))
    if #allAtt == 0 then
        item2:hide()
    else
        local att =  self:merge(allAtt)
        local Text_crystal_des = g_seekWidgetByName(item2,"Text_crystal_des")
        local Text_skill_rule = g_seekWidgetByName(item2,"Text_skill_rule")
        Text_skill_rule:setString(string.format(g_getStrById(4730),num,self.data.GemLimit))
        -- Text_crystal_des:setString(string.format(g_getStrById(4732),num,self.data.GemLimit))
        local ListView_att = g_seekWidgetByName(item2,"ListView_crystal")
        local count = math.ceil((#att / 2))
        g_createListViewItem(ListView_att,ListView_att,2,att,self.nodes.Panel_basic_att,handler(self,self.updateItem),#att)
        ListView_att:setContentSize(ListView_att:getContentSize().width,count * self.nodes.Panel_basic_att:getContentSize().height)
        ListView_att:setPositionY(Text_crystal_des:getContentSize().height + 20 - (count * self.nodes.Panel_basic_att:getContentSize().height / 2)-(count/2)*10)
        self.height = self.height + Text_crystal_des:getContentSize().height + 20 + (count * self.nodes.Panel_basic_att:getContentSize().height)
    end
end

function UITipsForce:drawItem3(item3)
    local Panel_skill = self.nodes.Panel_skill:clone()
    local ListView_crystal_skill = g_seekWidgetByName(item3,"ListView_crystal_skill")
    local ListView_skill_des = g_seekWidgetByName(Panel_skill,"ListView_skill_des")
    local Text_skill_name = g_seekWidgetByName(Panel_skill,"Text_skill_name")
    local Panel_skill_cut = g_seekWidgetByName(Panel_skill,"Panel_skill_cut"):clone()
    local Text_skill = g_seekWidgetByName(Panel_skill_cut,"Text_skill")
    local Image_skill_icon = g_seekWidgetByName(Panel_skill,"Image_skill_icon")
    local Text_holenum = g_seekWidgetByName(item3,"Text_holenum")
    local skill = self:getSkill(self.data.Skill)
    local skillData = g_tab("TAB_Skill",skill)
    local parent = ccui.Layout:create()
    local parent1 = ccui.Layout:create()
    Text_holenum:setString(string.format(g_getStrById(4736),orbmentCache.getOrbmentByConfigid(tonumber(self._args.id),self.data.StarID).level,self.data.GemLimit * 10))
    Text_skill_name:setString(skillData.s_Name.." Lv "..skillData.Level)
    Text_skill:getVirtualRenderer():setMaxLineWidth(Panel_skill_cut:getContentSize().width)
    Text_skill:ignoreContentAdaptWithSize(true)
    Text_skill:setString(skillData.s_Describe)
    parent:addChild(Panel_skill_cut)
    Panel_skill_cut:setPosition(0,0)
    ListView_skill_des:pushBackCustomItem(parent)
    parent1:setContentSize(Panel_skill_cut:getContentSize().width,Text_skill:getContentSize().height)
    ListView_skill_des:pushBackCustomItem(parent1)
    self:loadIcon(Image_skill_icon,"Skill","skill_"..skillData.Icon)
    UIBase:addTouchEventListenerWithType(self.nodes.Image_skill_icon,function()
        g_openDlgWithName("UITipsSkill",nil,{self.data.Skill,skillData.Level})
    end)
    ListView_crystal_skill:pushBackCustomItem(Panel_skill)
end

function UITipsForce:drawAtt(listView,item,datas)
    listView:stopAllActions()
    listView:removeAllChildren()
    local args = {
        parentUI = self, -- 父节点
        listView = listView, -- 列表
        num = 2, --每行多少列
        datas = datas, --所有数据
        item = item, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #datas, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 16 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    g_createListViewItemNew(args)
end

function UITipsForce:updateItem(item)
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
    g_setLabelScale(Text_basic_name)
    self:loadIcon(Image_att_type,"UIAttribute","attribute_"..att.Icon)
end

function UITipsForce:unloads()
    local reader = orbment_pb.MSG_ORBMENT_MOUNTDOWM_REQ()
    reader.heroid = self._args.heroData.id
    NetWorkManager.sendMsg(msg_pb.MSGID_ORBMENT_MOUNTDOWM_REQ,reader)
end

function UITipsForce:resolve()
    g_openDlgWithName("UITipsSell",DlgManager._border,{self.data.Icon,self._args.itemData,2})
    self:close()
end

function UITipsForce:puton()
    
end

function UITipsForce:change()
    g_openDlgWithName("UIForceEquip",DlgManager._tips,{data = self.data,heroData = self._args.heroData})
    self:close()
end
function UITipsForce:hardening()
     local openLv = g_tab("TAB_OpenShow",30,"u_OpenParms")[1]
    if openLv > g_player.lv then
        g_openTips(string.format(g_getStrById(3614), openLv))
        return
    end
    g_openDlgWithName("UIForce",nil,{data = self.data})
    self:close()
end

function UITipsForce:getSkill(id)
    local lv = 1
    if self.orbmentData then
        lv = self.orbmentData.skill_lv
    end
    local data = g_tabSrc("TAB_OrbmentSkill")
    local skillLevel = 1
    for i, v in ipairs(data) do
        if tonumber(v.SkillGroup) == tonumber(id) and tonumber(v.Level) == lv then
            skillLevel = v.SkillGroup*10 + v.Level
        end
    end
    return skillLevel
end

function UITipsForce:merge(data)
    local function generateIndex(ty)
        assert(type(ty) == "number")
        return ty * 1000000
    end
    -- 合并
    local temp = {}
    local tempx = {}
    local pos = 0
    for i, v in ipairs(data) do
        local index = v[1]
        local p = temp[index]
        if p then
            local re = tempx[p]
            re[2] = re[2] + v[2]
        else
            table.insert(tempx, {v[1], v[2]})
            pos = pos + 1
            temp[index] = pos
        end
    end

    return tempx
end
function UITipsForce:onMessage(msgid,reader)
    if msgid == msg_pb.MSGID_ORBMENT_MOUNTDOWM_RESP then
        self:close()
    end
end

return UITipsForce