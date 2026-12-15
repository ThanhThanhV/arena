local UIForceUnlock = class("UIForceUnlock",UIBase)

function UIForceUnlock:initUI()
    self.csbPath = "res/ccs/UIForceUnlock.csb"
	self:createNode()
end

function UIForceUnlock:onInit()
    display.loadSpriteFrames('res/plist/UIForce.plist','res/plist/UIForce.png')
    self:initUI()
    self.data = self._args.data
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.Image_force = g_seekWidgetByName(self._root,"Image_force")
    self.Text_name = g_seekWidgetByName(self._root,"Text_name")
    self.Panel_effect = g_seekWidgetByName(self._root,"Panel_effect")
    self.Button_unlock = g_seekWidgetByName(self._root,"Button_unlock",handler(self,self.unlock))
    self.Text_skill_name = g_seekWidgetByName(self._root,"Text_skill_name")
    self.Text_skill = g_seekWidgetByName(self._root,"Text_skill")
    self.Button_look_1 = g_seekWidgetByName(self._root,"Button_look_1",handler(self,self.openSkill))
    self.Button_look_2 = g_seekWidgetByName(self._root,"Button_look_2",handler(self,self.openCys))
    self.ListView_force_att = g_seekWidgetByName(self._root,"ListView_force_att")
    self.Panel_attribute = g_seekWidgetByName(self._root,"Panel_attribute")
    self.ListView_cost = g_seekWidgetByName(self._root,"ListView_cost")
    self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
    self.Image_name = g_seekWidgetByName(self._root,"Image_name")
    self.nameImage = {
        "ui_forcemain_17.png",
        "ui_forcemain_18.png",
        "ui_forcemain_19.png",
        "ui_forcemain_20.png",
        "ui_forcemain_21.png",
        "ui_forcemain_22.png",
        "ui_forcemain_23.png",
        "ui_forcemain_24.png",
        "ui_forcemain_25.png",
        "ui_forcemain_26.png",
        "ui_forcemain_27.png",
    }
    self:drawUI()
end

function UIForceUnlock:drawUI()
    self:drawSlotposition()
    self.Text_name:setString(self.data.s_Name)
    for i, v in ipairs(self.data.u_Cost) do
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
    self.Text_skill_name:setString(skillData.s_Name.." Lv "..skillData.Level)
    self.Text_skill_name:setString(skillData.s_Name.." Lv "..skillData.Level)
    self:loadIcon(self.nodes.Image_skill_icon,"Skill","skill_"..skillData.Icon)
    UIBase:addTouchEventListenerWithType(self.nodes.Image_skill_icon,function()
        g_openDlgWithName("UITipsSkill",nil,{self.data.Skill,skillData.Level})
    end)

    local att = orbmentCache.getForceAtt(self.data.StarID)[1]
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
end

function UIForceUnlock:drawSlotposition()
    local orbmentData = orbmentCache.getOrbmentByConfigid(self.data.id)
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
    Image_force:loadTexture('ui_forcemain_'..(self.data.Icon)..'.png',1)
    local Panel_force_effect = g_seekWidgetByName(panel_force,"Panel_force_effect")
    -- ExtendGameObject(Panel_force_effect)
    Panel_force_effect:removeAllChildren()
    local gameEffect = GameEffect.createEffect(self,4,282,nil,nil,false,false)
    gameEffect:setPosition(Panel_force_effect:getContentSize().width/2, Panel_force_effect:getContentSize().height/2)
    gameEffect:addTo(Panel_force_effect)
    gameEffect:setScale(0.5)
    gameEffect:setAnimation(0,"animation_"..self.data.id,true)
    self.panel_force = panel_force
    for i = 1, self.data.GemLimit do
        local panel_crystal = g_seekWidgetByName(panel_force,"panel_crystal_"..i)
        ExtendGameObject(panel_crystal)
        panel_crystal.pos = i
        local Image_crystal_item = g_seekWidgetByName(panel_crystal,"Image_crystal_item")
        local Image_lv = g_seekWidgetByName(panel_crystal,"Image_lv")
        local Text_crystal_lv = g_seekWidgetByName(panel_crystal,"Text_crystal_lv")
        local Button_add = g_seekWidgetByName(panel_crystal,"Button_add",handler(self,self.addCrystal))
        local Image_lock = g_seekWidgetByName(panel_crystal,"Image_lock",handler(self,self.showTips))
        local Image_lock_bg = g_seekWidgetByName(panel_crystal,"Image_lock_bg")
        ExtendGameObject(Image_lock)
        local Text_lock_star = g_seekWidgetByName(panel_crystal,"Text_lock_star")
        Text_lock_star:show()
        for i_, v_ in ipairs(data) do
            if v_.u_Holes[i] then
                Text_lock_star:setString(string.format(g_getStrById(23),v_.StarLevel))
                Image_lock.str = string.format(g_getStrById(23),v_.StarLevel)
                break
            end
        end
        Image_lock:show()
        Image_lock_bg:show()
    end   
end


function UIForceUnlock:getSkill(id)
    local lv = 1
    local data = g_tabSrc("TAB_OrbmentSkill")
    for i, v in ipairs(data) do
        if tonumber(v.SkillGroup) == tonumber(id) and tonumber(v.Level) == lv then
            return v.SkillGroup*10 + lv
        end
    end
end
function UIForceUnlock:unlock()
    for i, v in ipairs(self.data.u_Cost) do
        if v[2] > ItemCache.getItemCount(v[1]) then
            return g_showItemNotEnough(v[1])
        end
    end
    local reader = orbment_pb.MSG_ORBMENT_ACTIVATE_REQ()
    reader.configid = self.data.id
    NetWorkManager.sendMsg(msg_pb.MSGID_ORBMENT_ACTIVATE_REQ,reader)
end

function UIForceUnlock:openSkill()
    g_openDlgWithName("UIForceTipsSkill",nil,{data = self.data,orb = orbmentCache.getOrbmentByConfigid(self.data.id)})
end

function UIForceUnlock:openCys()
    g_openDlgWithName("UIForceTipsCrystal",nil,{data = self.data,orb = orbmentCache.getOrbmentByConfigid(self.data.id)})
end

function UIForceUnlock:onMessage(msgid,reader)
    if msgid == msg_pb.MSGID_ORBMENT_ACTIVATE_RESP  then
        if reader.returncode == 0 then
            g_openDlgWithName("UIForceActivate",nil,{data = self.data})
            self:close()
        end
    end    
end

return UIForceUnlock