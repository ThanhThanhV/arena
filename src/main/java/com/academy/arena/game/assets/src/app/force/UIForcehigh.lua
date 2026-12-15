local UIForcehigh = class("UIForcehigh",UIBase)

function UIForcehigh:onInit()
    display.loadSpriteFrames('res/plist/UIForce.plist','res/plist/UIForce.png')
	self.csbPath = 'res/ccs/UIForcehigh.csb'
	self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.data = self._args.data
    self.orbData = g_tabSrc("TAB_Orbment")
    for i, v in ipairs(self.orbData) do
        if v.id == self.data.id then
            self.index = i
            break
        end
    end
    self.Text_force_name = g_seekWidgetByName(self._root,"Text_name")
    self.Text_skill_name = g_seekWidgetByName(self._root,"Text_skill_name")
    self.Image_skill_icon = g_seekWidgetByName(self._root,"Image_skill_icon")
    self.Text_skill = g_seekWidgetByName(self._root,"Text_skill")
    self.Panel_attribute = g_seekWidgetByName(self._root,"Panel_attribute")
    self.ListView_force_att = g_seekWidgetByName(self._root,"ListView_force_att")
    self.ListView_crystal_att = g_seekWidgetByName(self._root,"ListView_crystal_att")
    self.Button_unlock = g_seekWidgetByName(self._root,"Button_unlock",handler(self,self.lock))
    self.Button_up = g_seekWidgetByName(self._root,"Button_up",handler(self,self.up))
    self.ListView_cost = g_seekWidgetByName(self._root,"ListView_cost")
    self.Button_back = g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
    self.Button_left = g_seekWidgetByName(self._root,"Button_left",handler(self,self.change))
    self.Button_right = g_seekWidgetByName(self._root,"Button_right",handler(self,self.change))
    self.Button_ques = g_seekWidgetByName(self._root,"Button_ques",handler(self,self.openRule))
    self.Button_look_1 = g_seekWidgetByName(self._root,"Button_look_1",handler(self,self.lookSkill))
    self.Button_look_2 = g_seekWidgetByName(self._root,"Button_look_2",handler(self,self.lookHurt))
    self.Button_look_3 = g_seekWidgetByName(self._root,"Button_look_3",handler(self,self.lookGems))
    self.ListView_crystal = g_seekWidgetByName(self._root,"ListView_crystal")
    self.Content = g_seekWidgetByName(self.nodes.ListView_crystal,"Content")
    -- self.Text_title_max_3 = g_seekWidgetByName(self._root,"Text_title_max_3")
    self:drawUI()
end

function UIForcehigh:lookGems()
    g_openDlgWithName("UIForceTips",nil,{data = self.data})
end

function UIForcehigh:drawGrid()
    local att = {}
    dump(self.orbmentData.grid)
    -- for i, v in ipairs(self.orbmentData.grid) do
    --     if v.value ~= 0 then
    --         local gmData = orbmentCache.getOrbData(v.value)
    --         for i_, v_ in ipairs(gmData.u_Attributes) do
    --             table.insert(att,v_)
    --         end
    --     end    
    -- end
    att = self:merge(att)
    self.nodes.ListView_crystal:stopAllActions()
    self.nodes.ListView_crystal:removeAllChildren()
    local args = {
        parentUI = self, -- 父节点
        listView = self.nodes.ListView_crystal, -- 列表
        num = 2, --每行多少列
        datas = att, --所有数据
        item = self.nodes.Panel_attribute, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #att, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 16 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    g_createListViewItemNew(args)
end

function UIForcehigh:updateItem(item)
    local v = item.data
    local Image_att_type = g_seekWidgetByName(item,"Image_attribute")
    local Text_basic_name = g_seekWidgetByName(item,"Text_attribute")
    local Text_basic_num = g_seekWidgetByName(item,"Text_attribute_num")
    local att = g_tab("TAB_Attribute",v[1])
    if att.Percent == 1 then
        Text_basic_num:setString(v[2])
    else
        Text_basic_num:setString(v[2]/100 .."%")    
    end
    Text_basic_name:setString(att.s_Describe)
    self:loadIcon(Image_att_type,"UIAttribute","attribute_"..att.Icon)
end

function UIForcehigh:merge(data)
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

function UIForcehigh:drawUI()
    local orbmentData = orbmentCache.getOrbmentByConfigid(self.data.id,self.data.StarID)
    local data = orbmentCache.getForceAtt(self.data.StarID)
    local isLock = true
    self.orbmentData = orbmentData
    self.isLock = isLock
    local panel_force
    local Image_force
    for i = 1, 3 do
        if i+1 == self.data.Group then
            panel_force = self.nodes["panel_force_"..i]:show()
            Image_force = self.nodes["Image_force_"..i]
        else
            self.nodes["panel_force_"..i]:hide()    
        end
    end
    self.panel_force = panel_force
    local Panel_force_effect = g_seekWidgetByName(panel_force,"Panel_force_effect")
    -- if not pcall(function() local isExist = Panel_force_effect.effect end) then
        -- ExtendGameObject(Panel_force_effect)
        -- GameEffect.createEffect(self,248,function(obj)
        --     Panel_force_effect:addChild(obj)
        --     Panel_force_effect.effect = obj

        --     GameEffect.setAnimation(obj,0,"animation_"..self.data.Icon,true)
        -- end)
    -- else
    --     GameEffect.setAnimation(Panel_force_effect.effect,0,"animation_"..self.data.Icon,true)
     
        Panel_force_effect:removeAllChildren()
        local gameEffect = GameEffect.createEffect(self,4,282,nil,nil,false,false)
        gameEffect:setPosition(Panel_force_effect:getContentSize().width/2, Panel_force_effect:getContentSize().height/2)
        gameEffect:addTo(Panel_force_effect)
        gameEffect:setAnimation(0,"animation_"..self.data.id,true)   
    -- end       
    Image_force:loadTexture('ui_forcemain_'..(self.data.Icon)..'.png',1)
    for i = 1, self.data.GemLimit do
        
        -- local panel_crystal = g_seekWidgetByName(panel_force,"panel_crystal_"..i)
        -- ExtendGameObject(panel_crystal)
        -- -- panel_crystal.index = index
        -- panel_crystal.pos = i
        -- local Image_crystal_item = g_seekWidgetByName(panel_crystal,"Image_crystal_item")
        -- ExtendGameObject(Image_crystal_item)
        -- -- Image_crystal_item.index = index
        -- Image_crystal_item.pos = i
        -- local Image_lv = g_seekWidgetByName(panel_crystal,"Image_lv")
        -- local Text_crystal_lv = g_seekWidgetByName(panel_crystal,"Text_crystal_lv")
        -- local Button_add = g_seekWidgetByName(panel_crystal,"Button_add",handler(self,self.addCrystal))
        -- ExtendGameObject(Button_add)
        -- -- Button_add.index = index
        -- Button_add.pos = i
        local Image_lock = g_seekWidgetByName(self.panel_force,"Image_lock_"..i,handler(self,self.showTips))
        dump(Image_lock)
        dump(i)
        local Image_lock_bg = g_seekWidgetByName(Image_lock,"Image_lock_bg"):hide()
        -- ExtendGameObject(Image_lock)
        local Text_lock_star = g_seekWidgetByName(Image_lock,"Text_lock_star")
        if not isLock then
            Image_lock:show()
        --     Image_crystal_item:hide()
        --     -- Image_lv:hide()
        --     Button_add:hide()
            Text_lock_star:show()
            for i_, v_ in ipairs(data) do
                if v_.u_Holes[i] then
                    Text_lock_star:setString(string.format(g_getStrById(23),v_.StarLevel))
                    Image_lock.str = string.format(g_getStrById(23),v_.StarLevel)
                    break
                end
            end
        else
            Text_lock_star:show()
            for i_, v_ in ipairs(data) do
                if v_.u_Holes[i] then
                    Text_lock_star:setString(string.format(g_getStrById(23),v_.StarLevel))
                    Image_lock.str = string.format(g_getStrById(23),v_.StarLevel)
                    break
                end
            end
            local holes = data[self.orbmentData.star].u_Holes
            if holes[i]  then
                Text_lock_star:hide()
        --         -- local grid = self:getHeroData(orbmentData.grid,i) 
                Image_lock:hide()
        --         -- if tonumber(grid.value) == 0 then
        --         --     Button_add:show()
        --             Image_crystal_item:hide()
        --         --     -- Image_lv:hide()
        --         -- else

        --             Button_add:hide()  
        --         --     Image_crystal_item:show()
        --         --     -- Image_lv:show()
        --         --     -- local gridData = orbmentCache.getOrbData(grid.value)
        --         --     -- self:loadIcon(Image_crystal_item,"Item","item_"..gridData.info.Icon)
        --         --     -- -- Text_crystal_lv:setString(gridData.Level)
        --         --     -- Image_crystal_item.data = {data = self.data,index = i,orb = orbmentData,grid = gridData}
        --         --     -- self:addTouchEventListenerWithType(Image_crystal_item,handler(self,self.openCrystal))


        --         -- end
            else
                Image_lock:show()
        --         Image_crystal_item:hide()
        --         -- Image_lv:hide()
        --         Button_add:hide()    
            end   
        end
    end   
   
    
    for i = 1 ,7 do
        local star = g_seekWidgetByName(self._root,"Image_star_"..i):show()
        local star_light = g_seekWidgetByName(star,"Image_light"):show()
        if i > #orbmentCache.getForceAtt(self.data.StarID) then
            star:hide()
        end
        if not isLock then
            star_light:show()
        else
            
            if i> orbmentData.star then
                star_light:hide()
            end    
        end
    end

    if not isLock then
        self.Text_force_name:setString(self.data.s_Name.."("..g_getStrById(169)..")")
    else
        self.Text_force_name:setString(self.data.s_Name)
    end
    self.nodes.Text_title_no_3:setString(string.format(g_getStrById(4689),self.data.GemLimit))
    local skill = self:getSkill(self.data.Skill)
    local skillData = g_tab("TAB_Skill",skill)
    local Panel_skill_cut = self.nodes.Panel_skill_cut:clone()
    local Text_skill = g_seekWidgetByName(Panel_skill_cut,"Text_skill")
    local parent = ccui.Layout:create()
    local parent1 = ccui.Layout:create()
    Text_skill:getVirtualRenderer():setMaxLineWidth(Panel_skill_cut:getContentSize().width)
    Text_skill:ignoreContentAdaptWithSize(true)
    Text_skill:setString(skillData.s_Describe)
    parent:addChild(Panel_skill_cut)
    Panel_skill_cut:setPosition(0,0)
    self.nodes.ListView_1:pushBackCustomItem(parent)
    parent1:setContentSize(Panel_skill_cut:getContentSize().width,Text_skill:getContentSize().height)
    self.nodes.ListView_1:pushBackCustomItem(parent1)
    -- self.Text_skill:setString(skillData.s_Describe)
    self.Text_skill_name:setString(skillData.s_Name.." Lv "..skillData.Level)
    self.nodes.Text_treasure_level:setString(string.format(g_getStrById(4736),self.data.GemLimit * 10,self.data.GemLimit * 10))
    self.nodes.Text_skill_max:setString(string.format(g_getStrById(3759),skillData.Level))
    self:loadIcon(self.Image_skill_icon,"Skill","skill_"..skillData.Icon)
    UIBase:addTouchEventListenerWithType(self.Image_skill_icon,function()
        g_openDlgWithName("UITipsSkill",nil,{self.data.Skill,skillData.Level})
    end)
    local att = self:getForceAtt(self.data.StarID)
    if isLock then
        local data = orbmentCache.getForceAtt(self.data.StarID)
        if self.orbmentData.star ~= 0 then
            att = data[self.orbmentData.star]
        else
            att = data[1]    
        end
    end    
    self.ListView_force_att:removeAllChildren()
    for i, v in ipairs(att.u_Attributes) do
        local item = self.Panel_attribute:clone()
        local Image_att_type = g_seekWidgetByName(item,"Image_attribute")
        local Text_basic_name = g_seekWidgetByName(item,"Text_attribute")
        local Text_basic_num = g_seekWidgetByName(item,"Text_attribute_num")
        local att = g_tab("TAB_Attribute",v[1])
        if att.Percent == 1 then
            Text_basic_num:setString(v[2])
        else
            Text_basic_num:setString(v[2]/100 .."%")    
        end
        Text_basic_name:setString(att.s_Describe)
        self:loadIcon(Image_att_type,"UIAttribute","attribute_"..att.Icon)
        self.ListView_force_att:addChild(item)
    end

    if orbmentData and orbmentData.star ~= 0 and #data[orbmentData.star].u_Cost == 0 then
        -- self.Button_unlock:hide()
        -- self.Panel_cost:hide()
        -- self.Text_max:show()
    end

    if not isLock then
        -- self:addReddot(self.__cname, self.Button_unlock, -10, -15, orbmentCache.reddotLock, 1,self.data)
    else
        -- self:addReddot(self.__cname, self.Button_up, -10, -15, orbmentCache.reddotUp, 1,data[orbmentData.star])
    end
    -- self:showReddot()
end

function UIForcehigh:showTips(sender)
    g_openTips(sender.str)
end

function UIForcehigh:showActEffect()
    local holes = orbmentCache.getForceAtt(self.data.StarID)[1].u_Holes
    local poss = {}
    for i, v in ipairs(holes) do
        local pos = g_tab("TAB_OrbmentHole",v,"Position")
        table.insert(poss,pos)
    end
    for i, v in ipairs(poss) do
        local panel_crystal = g_seekWidgetByName(self.panel_force,"panel_crystal_"..v)
        local Panel_crystal_effect = g_seekWidgetByName(panel_crystal,"Panel_crystal_effect"):hide()
        Panel_crystal_effect:removeAllChildren()
        GameEffect.createEffect(self,247,function(obj)
            Panel_crystal_effect:addChild(obj)
            
            GameEffect.setAnimation(obj,0,"animation_2",false,function ()
            end)
        end)
    end 
end

function UIForcehigh:openCrystal(sender,parm)
    self.selectPos  = sender.data.index
    -- g_openDlgWithName("UIForceMosaic",nil,{data = sender.data ,pos = sender.pos,orb = orbmentCache.info[sender.index]})
    g_openDlgWithName("UITipsGems",DlgManager._tips,sender.data)
end

function UIForcehigh:getSkill(id)
    local lv = 1
    if  self.isLock then
        lv = self.orbmentData.skill_lv
        if lv == 0 then
            lv = 1
        end
    end
    local data = g_tabSrc("TAB_OrbmentSkill")
    for i, v in ipairs(data) do
        if tonumber(v.SkillGroup) == tonumber(id) and tonumber(v.Level) == lv then
            return v.SkillGroup*10 + lv
        end
    end
end

function UIForcehigh:getForceAtt(id)
    local data = orbmentCache.getForceAtt(id)
    return data[#data]
end

function UIForcehigh:getCysAtt()
    
end

function UIForcehigh:getHeroData(data,i)
    return data[i]
end

function UIForcehigh:lock()
    g_openDlgWithName("UIForceUnlock",nil,{data = self.data})
end

function UIForcehigh:up()
    for i, v in ipairs(self.data.u_Cost) do
        if v[2] > ItemCache.getItemCount(v[1]) then
            return g_showItemNotEnough(v[1])
        end
    end
    local reader = orbment_pb.MSG_ORBMENT_UPSTAR_REQ()
    reader.configid = self.data.id
    NetWorkManager.sendMsg(msg_pb.MSGID_ORBMENT_UPSTAR_REQ,reader)
end
function UIForcehigh:openRule()
    g_openDlgWithName("UIRule",nil,{114}) 
end
function UIForcehigh:change(sender)
    if sender:getName() == self.Button_left:getName() then
        self.index = self.index - 1
        if self.index == 0 then
            self.index = #self.orbData
        end
    else
        self.index = self.index + 1
        if self.index > #self.orbData then
            self.index = 1
        end    
    end
    self.data = self.orbData[self.index]
    self:drawUI()
end
function UIForcehigh:lookSkill()
    g_openDlgWithName("UIForceTipsSkill",nil,{data = self.data,orb = self.orbmentData,islook = true})
end
function UIForcehigh:lookHurt()
    g_openDlgWithName("UIForceTipsCrystal",nil,{data = self.data,orb = self.orbmentData,islook = true})
end
function UIForcehigh:addCrystal(sender)
    self.selectPos  = sender.pos
    g_openDlgWithName("UIForceMosaic",nil,{data = self.data ,pos = sender.pos,orb = self.orbmentData})
end
function UIForcehigh:onMessage(msgid,reader)
    if msgid == msg_pb.MSGID_ORBMENT_ACTIVATE_RESP then
        g_openDlgWithName("UIForceActivate",nil,{data = self.data})
        self:drawUI()
    elseif  msgid == msg_pb.MSGID_ORBMENT_UPSTAR_RESP  then
        if reader.returncode == 0 then
            g_openDlgWithName("UIForceUp",nil,{data = self.data})
            self:drawUI()
        end
    elseif msgid == msg_pb.MSGID_ORBMENT_GEMUP_RESP then   
        if reader.returncode == 0 then
            local panel_force = g_seekWidgetByName(self._root,"panel_force_"..(self.data.Group-1))
            local Panel_on_effect = g_seekWidgetByName(panel_force,"Panel_on_effect")
            Panel_on_effect:removeAllChildren()
            -- GameEffect.createEffect(self,247,function(obj)
            --     Panel_on_effect:addChild(obj)
            --     -- obj:setScale(1)
            --     -- obj:setPosition(0,0)
            --     GameEffect.setAnimation(obj,0,"animation_2",false,function ()
            --         self:drawUI()
            --     end)
            -- end)
            for i_ = 1, self.data.GemLimit do
                if i_ == self.selectPos then
                    local force = g_seekWidgetByName(panel_force,"panel_crystal_"..i_)
                    local effect = g_seekWidgetByName(force,"Panel_crystal_effect")
                    -- GameEffect.createEffect(self,247,function(obj)
                    --     effect:addChild(obj)
                    --     -- obj:setScale(1)
                    --     -- obj:setPosition(0,0)
                    --     GameEffect.setAnimation(obj,0,"animation_1",false)
                    -- end)
                end
            end
        end    
    elseif msgid == msg_pb.MSGID_ORBMENT_GEMDOWN_RESP then   
        if reader.returncode == 0 then
            self:drawUI()
        end  
    end
end        

return UIForcehigh