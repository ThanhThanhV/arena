local UIMagicWishMax = class("UIMagicWishMax",UIBase)

function UIMagicWishMax:initUI()
    self.csbPath = "res/ccs/UIMagicWishMax.csb"
    self:createNode()
end

function UIMagicWishMax:onInit()
    self:initUI()
    g_seekWidgetByName(self._root, "Panel_touch", handler(self, self.close))
    self.configid = self._args.configid
    self.nodes.ListView_att_max:removeAllChildren()
    local data = ArtifactCache.blessing[#ArtifactCache.blessing]
    self.nodes.Text_wish:setString(string.format( g_getStrById(14530),data.Lv))
    self.nodes.Text_un:setString(string.format(g_getStrById(14531),math.floor( #ArtifactCache.reopen / 5)))
    local isShowAtt = false
    for i, v in ipairs(data.u_Attribute) do
            isShowAtt = true
            local item = self.nodes.Panel_attr_bg:clone()
            local Image_magic_att_icon = g_seekWidgetByName(item,"Image_attr_1")
            local Text_magic_att = g_seekWidgetByName(item,"Text_attr_num_1")
            local Text_attr_num_1 = g_seekWidgetByName(item,"Text_attr_1")
            local att = g_tab("TAB_Attribute",v[1])
            local str = ""
            Text_attr_num_1:setString(att.s_Describe)
            if att.Percent == 1 then
                Text_magic_att:setString("+"..str..v[2])
            else
                Text_magic_att:setString("+"..str..v[2]/100 .."%")    
            end
            self:loadIcon(Image_magic_att_icon,"UIAttribute","attribute_"..att.Icon)
            self.nodes.ListView_att_max:addChild(item)
    end
   
    self.nodes.Text_skill_des_now_max:setString(data.AttGet/100 .."%")
    
    g_seekWidgetByName(self._root,"Button_left",handler(self,self.change))
    g_seekWidgetByName(self._root,"Button_right",handler(self,self.change))
    self:drawSkill()
    self:drawMagic()
end    

function UIMagicWishMax:change(sender)
    if sender == self.nodes.Button_left then
        self.configid = self.configid - 1
        if self.configid == 0 then
            self.configid = 5
        end
    else
        self.configid = self.configid + 1
        if self.configid >5 then
            self.configid = 1
        end    
    end

    self:drawMagic()
    self:drawSkill()

end

function UIMagicWishMax:drawMagic()
    local data = g_tab("TAB_Artifact",self.configid)
    local RoleShapesID = data.OpenEffect
    -- for art,artifact in ipairs(ArtifactCache.artifact) do
    --     if artifact.configid == data.id then
    --         if artifact.skinid > 0 then
    --             RoleShapesID = g_tab('TAB_ArtifactTrans',artifact.skinid,'OpenEffect')
    --         end
    --     end
    -- end
        self.nodes.Panel_magic:removeAllChildren()
        -- GameEffect.createEffect(self,RoleShapesID,function(obj)
        --     self.nodes.Panel_magic:addChild(obj)
        --     GameEffect.setAnimation(obj,0,"animation",true)
        -- end,true)
        local skinId = g_tab('TAB_Artifact', data.id, 'RoleShapesID')
        local effect = GameEffect:create(self,3,skinId,nil,nil,false,false)
        effect:setAnimation(0, 'holdon', true)
        effect:setPosition(self.nodes.Panel_magic:getContentSize().width/2,self.nodes.Panel_magic:getContentSize().height/2)
        self.nodes.Panel_magic:addChild(effect)

        self.nodes.Text_magic_name:setString(data.s_Name)
end

function UIMagicWishMax:drawSkill()
    local data = ArtifactCache.reopen[#ArtifactCache.reopen - 5 + self.configid]
    local Text_skill_des_max_1 = g_seekWidgetByName(self.nodes.Panel_skill_att_max,"Text_skill_des_max")
    Text_skill_des_max_1:setString(string.format(g_getStrById(14439),(ArtifactCache.blessing[#ArtifactCache.blessing].AttGet/100).."%"))
    self.nodes.Text_skill_des_max:setString(data.s_Skill)
end

return UIMagicWishMax