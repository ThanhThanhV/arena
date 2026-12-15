local UITipsMagicWish = class("UITipsMagicWish",UIBase)

function UITipsMagicWish:initUI()
	self.csbPath = "res/ccs/UITipsMagicWish.csb"
	self:createNode()
end
function UITipsMagicWish:onInit()
    self:initUI()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.data = self._args.data
    self.reopen = self._args.reopen
    self.Text_equip_name = g_seekWidgetByName(self._root,"Text_equip_name")
    self.Text_type_show = g_seekWidgetByName(self._root,"Text_type_show")
    self.Text_wish = g_seekWidgetByName(self._root,"Text_wish")
    self.Text_unl = g_seekWidgetByName(self._root,"Text_unl")
    
    local RoleShapesID = self.data.RoleShapesID
    local open = false
    for art,artifact in ipairs(ArtifactCache.artifact) do
        if artifact.configid == self.data.id then
            if artifact.skinid > 0 then
                RoleShapesID = g_tab('TAB_ArtifactTrans',artifact.skinid,'RoleShapesID')
            end
        end
    end
    -- self.Text_type_show:setString(string.format(g_getStrById(4440),ArtifactCache.artReponLv(self.data.id)))
    self:loadIcon(self.nodes.Image_icon,"Magic","magic_"..self.data.Icon..".png")
    self.nodes.Image_2:loadTexture('quality_bg_4.png',1)
    self.Text_equip_name:setString(self.data.s_Name)
    local skill = ArtifactCache.reopen[ArtifactCache.reopen_lv].u_AttGetSkillGroup[self.data.id]
    local lv = 1
    for i,v in ipairs(ArtifactCache.artifact) do
        if v.configid == self.data.id then
            lv = v.skilllv
        end
    end
    local skillData = LocalData.skillModel[skill][lv]
    self.Text_wish:setString(ArtifactCache.getSkillDes(self.data.id))
    self.nodes.Text_unseal:setString(string.format(g_getStrById(14440),ArtifactCache.artReponLv(self.data.id)))
    if ArtifactCache.reopen_lv == 1 then
        self.Text_unl:setString(string.format(g_getStrById(14439),(0).."%"))
    else
        self.Text_unl:setString(string.format(g_getStrById(14439),(self._args.bless.AttGet/100).."%"))    
    end
    local isShowAtt = false
    if self._args.bless.u_Attribute[1][1] then
        self.nodes.Panel_basic:show()
        for i, v in ipairs(self._args.bless.u_Attribute) do
            if  next(v) then
                isShowAtt = true
                local item = self.nodes.Panel_basic_att:clone()
                local Image_magic_att_icon = g_seekWidgetByName(item,"Image_att_type")
                local Text_basic_num = g_seekWidgetByName(item,"Text_basic_num")
                local Text_basic_name = g_seekWidgetByName(item,"Text_basic_name")

                local att = g_tab("TAB_Attribute",v[1])
                local str = att.s_Describe.." "
                Text_basic_name:setString(str)
                if att.Percent == 1 then
                    Text_basic_num:setString(v[2])
                else
                    Text_basic_num:setString(v[2]/100 .."%")    
                end
                self:loadIcon(Image_magic_att_icon,"UIAttribute","attribute_"..att.Icon)
                self.nodes.ListView_basic:addChild(item)
            end    
        end
    end    
    
end

return UITipsMagicWish