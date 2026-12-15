local UIForce = class("UIForce",UIBase)

function UIForce:initUI()
    display.loadSpriteFrames('res/plist/UIForceMain.plist','res/plist/UIForceMain.png')
    self.csbPath = "res/ccs/UIForce.csb"
	self:createNode()
end

function UIForce:onInit()
    self:initUI()
    self.dresstype = true
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.data = self._args.data
    self.orbData = g_tabSrc("TAB_Orbment")
    for i, v in ipairs(self.orbData) do
        if v.id == self.data.id then
            self.index = i
            break
        end
    end
    self.needPlayUIAction = false
    self.nodes.Panel_Skillup:setTouchEnabled(false)
    self.Text_force_name = g_seekWidgetByName(self._root,"Text_name")
    self.Text_skill_name = g_seekWidgetByName(self._root,"Text_skill_name")
    self.Image_skill_icon = g_seekWidgetByName(self._root,"Image_skill_icon")
    self.Text_skill = g_seekWidgetByName(self._root,"Text_skill")
    self.Panel_attribute = g_seekWidgetByName(self._root,"Panel_attribute")
    self.ListView_force_att = g_seekWidgetByName(self._root,"ListView_force_att")
    self.ListView_crystal_att = g_seekWidgetByName(self._root,"ListView_crystal_att")
    self.Button_unlock = g_seekWidgetByName(self._root,"Button_unlock",handler(self,self.lock))
    self.Button_dress = g_seekWidgetByName(self._root,"Button_dress",handler(self,self.dress))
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
    self.Text_title_max_3 = g_seekWidgetByName(self._root,"Text_title_max_3")
    self.Panel_cost = g_seekWidgetByName(self._root,"Panel_cost")
    self.Text_max = g_seekWidgetByName(self._root,"Text_max"):hide()
    self:drawUI()
    self.gemstoneNum = 0
    for i, v in ipairs(orbmentCache.getOrbmentByConfigid(self.data.id).grid)do
           if v.value ~= 0 then 
              self.gemstoneNum = self.gemstoneNum + 1
           end
    end
    if self.gemstoneNum > 0 then 
       self.dresstype = false
       self.nodes.Text_dress:setString(g_getStrById(321))
    end 
end

function UIForce:lookGems()
    g_openDlgWithName("UIForceTips",nil,{data = self.data})
end

function UIForce:dress()
    if self.dresstype then 
        -- 装
        local orbData = {}
        local num = 0
        for i, v in ipairs(ItemCache.itemInfo) do
            local data = g_tab("TAB_Item",v.configid)
            if data.ButtonType == 7 then
                local orb = orbmentCache.getOrbData(v.configid)
                local v_ = table.clone(v)
                v_.orb = orb
                table.insert(orbData ,v_)
            end
        end
        table.sort(orbData,function(a,b)
           return a.orb.Level > b.orb.Level
        end)
        for i=1,#orbmentCache.getOrbmentByConfigid(self.data.id).grid do
            local starData = orbmentCache.getForceAtt(self.data.StarID)[self.orbmentData.star]
            local gmHole = g_tab("TAB_OrbmentHole",starData.u_Holes[i],"u_GemType") -- 可以上的类型table
            local ItemID = 0
            for i,v in ipairs(orbData) do 
                if #gmHole == 0 then 
                       v.count = v.count - 1
                       ItemID = v.orb.ItemID
                       if v.count == 0 then 
                             table.remove(orbData,i)
                       end 
                       break
                else
                   if table.indexof(gmHole,v.orb.Type) then
                           v.count = v.count - 1
                           ItemID = v.orb.ItemID
                           if v.count == 0 then 
                             table.remove(orbData,i)
                           end 
                        break
                   end
                end
            end 
            if ItemID == 0 then 
            else
                num = num + 1
                local reader = orbment_pb.MSG_ORBMENT_GEMUP_REQ()
                reader.configid = self.data.id
                reader.itemid = ItemID
                reader.index = i
                NetWorkManager.sendMsg(msg_pb.MSGID_ORBMENT_GEMUP_REQ,reader)
            end
        end
        local showType = false
        for i, v in ipairs(orbmentCache.getOrbmentByConfigid(self.data.id).grid)do
           if v.value ~= 0 then 
              showType = true
           end
        end
        if not showType and num == 0 then
            g_openTips(g_getStrById(4668))
        else
           if num == 0 then
              g_openTips(g_getStrById(14488))
           else
               g_openTips(string.format(g_getStrById(4809),num))
           end
            self.nodes.Text_dress:setString(g_getStrById(321))
            self.dresstype = false
        end 
    else
        for i=1,self.data.GemLimit do
            local reader = orbment_pb.MSG_ORBMENT_GEMDOWN_REQ()
            reader.configid = self.data.id
            reader.index = i
            NetWorkManager.sendMsg(msg_pb.MSGID_ORBMENT_GEMDOWN_REQ,reader)
        end 
       g_openTips(g_getStrById(4810))
       self.nodes.Text_dress:setString(g_getStrById(4788))
       self.dresstype = true
    end 
end

function UIForce:drawGrid()
    local att = {}
    for i, v in ipairs(self.orbmentData.grid) do
        if v.value ~= 0 then
            local gmData = orbmentCache.getOrbData(v.value)
            for i_, v_ in ipairs(gmData.u_Attributes) do
                table.insert(att,v_)
            end
        end    
    end
    att = self:merge(att)
    self.nodes.ListView_crystal:stopAllActions()
    self.nodes.ListView_crystal:removeAllChildren()
    if #att == 0 then
        self.nodes.Text_title_no:show()
        return
    else
        self.nodes.Text_title_no:hide()    
    end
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

function UIForce:updateItem(item)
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
    g_setLabelScale(Text_basic_name)
    self:loadIcon(Image_att_type,"UIAttribute","attribute_"..att.Icon)
end

function UIForce:merge(data)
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

function UIForce:drawUI()
    self.Text_max:hide()
    local orbmentData = orbmentCache.getOrbmentByConfigid(self.data.id)
    local data = orbmentCache.getForceAtt(self.data.StarID)
    local isLock = true
    self.orbmentData = orbmentData
    if not orbmentData then
        isLock = false
        self.ListView_crystal:hide()
        self.Button_look_3:hide()
        self.Text_title_max_3:show()
        self.nodes.Text_title_no:hide()   
        self.Text_title_max_3:setString(string.format(g_getStrById(4536),self.data.GemLimit))
    else
        self.ListView_crystal:show()
        -- self.Text_title_max_3:hide()
        self.Button_look_3:show()   
        self:drawGrid() 
    end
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
    Panel_force_effect:removeAllChildren()
    local gameEffect = GameEffect.createEffect(self,4,282,nil,nil,false,false)
    gameEffect:setPosition(Panel_force_effect:getContentSize().width/2, Panel_force_effect:getContentSize().height/2)
    gameEffect:addTo(Panel_force_effect)
    gameEffect:setAnimation(0,"animation_"..self.data.id,true)    
    Image_force:loadTexture('ui_forcemain_'..(self.data.Icon)..'.png',1)
    local allLevel = 0
    local hasGemNum = 0
    local gridNum = 0
    for i = 1, self.data.GemLimit do
        
        local panel_crystal = g_seekWidgetByName(panel_force,"panel_crystal_"..i)
        ExtendGameObject(panel_crystal)
        -- panel_crystal.index = index
        panel_crystal.pos = i
        local Image_crystal_item = g_seekWidgetByName(panel_crystal,"Image_crystal_item")
        ExtendGameObject(Image_crystal_item)
        -- Image_crystal_item.index = index
        Image_crystal_item.pos = i
        local Image_lv = g_seekWidgetByName(panel_crystal,"Image_lv")
        local Text_crystal_lv = g_seekWidgetByName(panel_crystal,"Text_crystal_lv")
        local Button_add = g_seekWidgetByName(panel_crystal,"Button_add",handler(self,self.addCrystal))
        ExtendGameObject(Button_add)
        -- Button_add.index = index
        Button_add.pos = i
        local Image_lock = g_seekWidgetByName(panel_crystal,"Image_lock",handler(self,self.showTips))
        local Image_lock_bg = g_seekWidgetByName(panel_crystal,"Image_lock_bg")
        ExtendGameObject(Image_lock)
        local Text_lock_star = g_seekWidgetByName(panel_crystal,"Text_lock_star")

        if not isLock then
            Image_lock:show()
            Image_lock_bg:show()
            Image_crystal_item:hide()
            -- Image_lv:hide()
            Button_add:hide()
            -- Text_lock_star:hide()
            for i_, v_ in ipairs(data) do
                if v_.u_Holes[i] then
                    Text_lock_star:setString(string.format(g_getStrById(23),v_.StarLevel))
                    Image_lock.str = string.format(g_getStrById(4729),v_.StarLevel)
                    break
                end
            end
        else
            
            Text_lock_star:show()
            for i_, v_ in ipairs(data) do
                if v_.u_Holes[i] then
                    Text_lock_star:setString(string.format(g_getStrById(23),v_.StarLevel))
                    Image_lock.str = string.format(g_getStrById(4729),v_.StarLevel)
                    break
                end
            end
            local holes = orbmentData.grid[i]
            if holes then
                Text_lock_star:hide()
                local grid = self:getHeroData(orbmentData.grid,i) 
                Image_lock:hide()
                Image_lock_bg:hide()
                gridNum = gridNum + 1
                if tonumber(grid.value) == 0 then
                    self:addReddot(self.__cname, Button_add, -20, -30, orbmentCache.reddotGmtIndex, 1,{grid = grid,starData = data[self.orbmentData.star],index = i})
                    Button_add:show()
                    Image_crystal_item:hide()
                    -- Image_lv:hide()
                else
                    hasGemNum = hasGemNum + 1

                    Button_add:hide()  
                    Image_crystal_item:show()
                    -- Image_lv:show()
                    local gridData = orbmentCache.getOrbData(grid.value)
                    self:loadIcon(Image_crystal_item,"Item","item_"..gridData.info.Icon)
                    -- Text_crystal_lv:setString(gridData.Level)
                    Image_crystal_item.data = {data = self.data,index = i,orb = orbmentData,grid = gridData}
                    self:addTouchEventListenerWithType(Image_crystal_item,handler(self,self.openCrystal))
                    allLevel = allLevel + gridData.Level
                end
            else
                Image_lock:show()
                Image_lock_bg:show()
                Image_crystal_item:hide()
                -- Image_lv:hide()
                Button_add:hide()    
            end   
        end
    end   
    -- data[self.orbmentData.star].u_Holes
    dump(self.data.GemLimit)
    self.nodes.Text_treasure_level:setString(string.format(g_getStrById(4736),allLevel,self.data.GemLimit * 10))
    self.nodes.Text_skill_rule:setString(string.format( g_getStrById(4730),hasGemNum,self.data.GemLimit))
    self.nodes.Text_holenum:setString(string.format(g_getStrById(14373),gridNum,self.data.GemLimit))
    for i = 1 ,7 do
        local star = g_seekWidgetByName(self._root,"Image_star_"..i):show()
        local star_light = g_seekWidgetByName(star,"Image_light"):show()
        if i > #orbmentCache.getForceAtt(self.data.StarID) then
            star:hide()
        end
        if not isLock then
            star_light:hide()
        else
            
            if i> orbmentData.star then
                star_light:hide()
            end    
        end
    end

    if not isLock then
        self.Text_force_name:setString(self.data.s_Name.."("..g_getStrById(169)..")")
        -- self.Button_unlock:show()
        -- self.Button_up:hide()
        self.Panel_cost:hide()
        --解锁
        -- self.nodes.Text_title_max_2:show()
        -- self.nodes.Text_title_max_1:show()
    else
        -- self.nodes.Text_title_max_2:hide()
        -- self.nodes.Text_title_max_1:hide()
        self.Text_force_name:setString(self.data.s_Name)
        -- self.Button_unlock:hide()
        -- self.Button_up:show()
        self.Panel_cost:show()
        self.ListView_cost:removeAllChildren()
        for i, v in ipairs(data[orbmentData.star].u_Cost) do
            local item = self.nodes.Panel_item:clone()
            local nItem = G_ItemAll:icon({configid = v[1],netData = {configid = v[1],count = v[2]}})
            local Text_num = nItem.Text_num
            item:addChild(nItem)
            g_showItemTips(item,{configid = v[1]})
            Text_num:setString(g_getBigNumString(ItemCache.getItemCount(v[1])).."/"..v[2])
            if v[2] > ItemCache.getItemCount(v[1]) then
                Text_num:setColor(cc.c3b(255,68,68))
            else
                Text_num:setColor(cc.c3b(255,255,255))    
            end
            self.ListView_cost:pushBackCustomItem(item)
        end
    end
    local skill = self:getSkill(self.data.Skill)
    local skillData = g_tab("TAB_Skill",skill)
    -- self.Text_skill:setString(skillData.s_Describe)
    self.nodes.ListView_1:removeAllChildren()
    self.nodes.ListView_1:stopAllActions()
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
    self.Text_skill_name:setString(skillData.s_Name.." Lv "..skillData.Level)
    self.nodes.Text_skill_max:setString(string.format(g_getStrById(3759), skillData.Level))
    self:loadIcon(self.Image_skill_icon,"Skill","skill_"..skillData.Icon)
    self:loadIcon(self.nodes.Image_skill_icon2,"Skill","skill_"..skillData.Icon)
    UIBase:addTouchEventListenerWithType(self.Image_skill_icon,function()
        g_openDlgWithName("UITipsSkill",nil,{self.data.Skill,skillData.Level})
    end)
    self.oldSkillLv  = skillData.Level
    -- if #orbmentCache.getOrbSkill(self.data.Skill) <= skillData.Level then
    --     self.nodes.Text_skill_rule:setString(string.format(g_getStrById(4726)))
    -- else
    --     self.nodes.Text_skill_rule:setString(string.format( g_getStrById(4727),self:getNextskillLv(allLevel)))
    -- end
    local att = self:getForceAtt(self.data.StarID)
    if isLock then
        local data = orbmentCache.getForceAtt(self.data.StarID)
        if self.orbmentData.star ~= 0 then
            att = data[self.orbmentData.star]
        else
            att = data[1]    
        end
    end    
    self.ListView_force_att:stopAllActions()
    self.ListView_force_att:removeAllChildren()
    g_createListViewItem(self.ListView_force_att,self.ListView_force_att,2,att.u_Attributes,self.Panel_attribute,handler(self,self.updateItem),#att.u_Attributes)

    if orbmentData and orbmentData.star ~= 0 and #data[orbmentData.star].u_Cost == 0 then
        -- self.Button_unlock:hide()
        self.Panel_cost:hide()
        self.Text_max:show()
    end

    if not isLock then
        -- self:addReddot(self.__cname, self.Button_unlock, -10, -15, orbmentCache.reddotLock, 1,self.data)
    else
        self:addReddot(self.__cname, self.Button_up, -10, -15, orbmentCache.reddotUp, 1,data[orbmentData.star])
    end
    self:showReddot()
end

function UIForce:updateItem(item)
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
    g_setLabelScale(Text_basic_name)
    self:loadIcon(Image_att_type,"UIAttribute","attribute_"..att.Icon)
end

function UIForce:showTips(sender)
    g_openTips(sender.str)
end

function UIForce:showActEffect()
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

function UIForce:getNextskillLv(level)
    local nextlevel = 0
    local data = orbmentCache.getOrbSkill(self.data.Skill)
    for i,v in ipairs(data) do
        local data = v
        if data.u_TotalLevel[1] > level then
            nextlevel = data.u_TotalLevel[1]
            break
        end
    end
    return nextlevel
end

function UIForce:openCrystal(sender,parm)
    self.selectPos  = sender.data.index
    -- g_openDlgWithName("UIForceMosaic",nil,{data = sender.data ,pos = sender.pos,orb = orbmentCache.info[sender.index]})
    g_openDlgWithName("UITipsGems",DlgManager._tips,sender.data)
end

function UIForce:getSkill(id)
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

function UIForce:getForceAtt(id)
    local data = orbmentCache.getForceAtt(id)
    return data[#data]
end

function UIForce:getCysAtt()
    
end

function UIForce:getHeroData(data,i)
    return data[i]
end

function UIForce:lock()
    g_openDlgWithName("UIForceUnlock",nil,{data = self.data})
end

function UIForce:up()
    for i, v in ipairs(self.data.u_Cost) do
        if v[2] > ItemCache.getItemCount(v[1]) then
            return g_showItemNotEnough(v[1])
        end
    end
    local reader = orbment_pb.MSG_ORBMENT_UPSTAR_REQ()
    reader.configid = self.data.id
    NetWorkManager.sendMsg(msg_pb.MSGID_ORBMENT_UPSTAR_REQ,reader)
end
function UIForce:openRule()
    g_openDlgWithName("UIRule",nil,{114}) 
end
function UIForce:change(sender)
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
function UIForce:lookSkill()
    g_openDlgWithName("UIForceTipsSkill",nil,{data = self.data,orb = self.orbmentData})
end
function UIForce:lookHurt()
    g_openDlgWithName("UIForceTipsCrystal",nil,{data = self.data,orb = self.orbmentData})
end
function UIForce:addCrystal(sender)
    self.selectPos  = sender.pos
    g_openDlgWithName("UIForceMosaic",nil,{data = self.data ,pos = sender.pos,orb = self.orbmentData})
end

function UIForce:onMessage(msgid,reader)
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
            self.orbmentData = orbmentCache.getOrbmentByConfigid(self.data.id)
            local panel_force = g_seekWidgetByName(self._root,"panel_force_"..(self.data.Group-1))
            local Panel_on_effect = g_seekWidgetByName(panel_force,"Panel_on_effect")
            Panel_on_effect:removeAllChildren()
            -- GameEffect.createEffect(self,247,function(obj)
            --     Panel_on_effect:addChild(obj)
            --     -- obj:setScale(1)
            --     -- obj:setPosition(0,0)
            --     GameEffect.setAnimation(obj,0,"animation_2",false,function ()
            local skill = self:getSkill(self.data.Skill)
            local skillData = g_tab("TAB_Skill",skill)
            if self.oldSkillLv ~= skillData.Level and skillData.Level > self.oldSkillLv then
                self._actions:play("windows_action",false)
            end
            self:drawUI()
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

function UIForce:onExit()
    if g_manager:find("UIMyHero") then
        g_manager:find("UIMyHero"):drawEquip()
    end
end

return UIForce

