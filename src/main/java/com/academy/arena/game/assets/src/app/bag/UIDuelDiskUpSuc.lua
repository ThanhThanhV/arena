local UIDuelDiskUpSuc = class('UIDuelDiskUpSuc', UIBase)

function UIDuelDiskUpSuc:onInit()
	self.csbPath = "res/ccs/UIDuelDiskUpSuc.csb"
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	
	local effect = GameEffect.createEffect(self,4,190,nil,nil,false)
    effect:setPosition(self.nodes.Panel_advup_effect:getContentSize().width/2,self.nodes.Panel_advup_effect:getContentSize().height/2)
    effect:setAnimation(0,"animation",false)
    effect:addTo(self.nodes.Panel_advup_effect)

    local opengird
    for i,v in ipairs(g_tabSrc('TAB_DueldiskHole')) do
    	if v.ClearGrade == g_tab('TAB_DueldiskGrade', DueldiskCache.dueldisk.breaklv, 'Grade') then
    		opengird = i
    	end
    end
    if opengird then
    	self.nodes.Image_later:hide()
    	self.nodes.Image_new:show()
    	self.nodes.Text_ge:setString(string.format(g_getStrById(3400), opengird))
   	else
   		self.nodes.Image_later:show()
   		self.nodes.Image_new:hide()
   		self.nodes.Text_ge:setString(g_getStrById(3415))
   		g_seekWidgetByName(self.nodes.Image_later, 'Text_before'):setString((g_tab('TAB_DueldiskGrade', DueldiskCache.dueldisk.breaklv - 1, 'AttRatio')/100)..'%')
   		g_seekWidgetByName(self.nodes.Image_later, 'Text_after'):setString((g_tab('TAB_DueldiskGrade', DueldiskCache.dueldisk.breaklv, 'AttRatio')/100)..'%')
   	end
    g_seekWidgetByName(self.nodes.Image_black_bg, 'Text_before'):setString(DueldiskCache.dueldisk.breaklv - 1)
    g_seekWidgetByName(self.nodes.Image_black_bg, 'Text_after'):setString(DueldiskCache.dueldisk.breaklv)
    local u_Attitude = g_tab('TAB_DueldiskGrade', DueldiskCache.dueldisk.breaklv, 'u_Attitude')
    local getbasicnum = function(atty, attribute, addattribute)
        local num = 0
        for i,v in ipairs(attribute) do
            if v.id == atty then
                num = num + v.value
            end
        end
        for i,v in ipairs(addattribute) do
            if v.id == atty then
                num = num + v.value
            end
        end
        return num
    end
    for i=1,4 do
        local Panel_att = g_seekWidgetByName(self.nodes.Panel_action1, 'Panel_att_'..i)
        local Image_skill_later = g_seekWidgetByName(self.nodes.Panel_action1, 'Image_skill_later_'..i)
        if i <= #u_Attitude then
            local Image_att_type = g_seekWidgetByName(Panel_att, 'Image_att_type')
            g_loadTextureByCode(Image_att_type, "res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute", u_Attitude[i][1],"Icon")..".png",self)
            local Text_basic_name = g_seekWidgetByName(Panel_att, 'Text_basic_name')
            Text_basic_name:setString(g_getStrById(3337)..g_tab("TAB_Attribute", u_Attitude[i][1], 's_Describe'))
            local Text_basic_num = g_seekWidgetByName(Panel_att, 'Text_basic_num')
            Text_basic_num:setString('')
            local Text_before = g_seekWidgetByName(Image_skill_later, 'Text_before')
            Text_before:setString(getbasicnum(u_Attitude[i][1], DueldiskCache._attribute, DueldiskCache._addattribute))
            local Text_after = g_seekWidgetByName(Image_skill_later, 'Text_after')
            Text_after:setString(getbasicnum(u_Attitude[i][1], DueldiskCache.dueldisk.attribute, DueldiskCache.dueldisk.addattribute))
        else
            Panel_att:hide()
            Image_skill_later:hide()
        end
    end
    DueldiskCache._attribute = table.clone(DueldiskCache.dueldisk.attribute)
    DueldiskCache._addattribute = table.clone(DueldiskCache.dueldisk.addattribute)
end

return UIDuelDiskUpSuc