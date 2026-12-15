local UITipsMagic = class("UITipsMagic",UIBase)

function UITipsMagic:onInit()
    self.csbPath = "res/ccs/UITipsMagic.csb"
    self:createNode()
    
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.magicType = self._args.magicType
    self.maxview = self._args.maxview
    self.magicData = g_tab("TAB_Artifact",self.magicType)
    for i,v in ipairs(ArtifactCache.artifact) do
        if v.configid == self.magicType then
            self.magicCacheData = v
        end
    end
    local data = {}
    for i,v in ipairs(g_tabSrc("TAB_ArtifactUpgrade")) do
        if v.Lv == #g_tabSrc("TAB_ArtifactUpgrade") then
            data = v
        end
    end
    
    self.Text_account = g_seekWidgetByName(self._root,"Text_account")
    self.Panel_basic_att = g_seekWidgetByName(self._root,"Panel_basic_att")
    self.Image_icon = g_seekWidgetByName(self._root,"Image_icon")
    self.ListView_1 = g_seekWidgetByName(self._root,"ListView_1")
    self.Text_equip_name = g_seekWidgetByName(self._root,"Text_equip_name")
    self.Text_type_show = g_seekWidgetByName(self._root,"Text_type_show")
    self.Panel_tips_show = g_seekWidgetByName(self._root,"Panel_tips_show")
    self.Image_Sure_Gg = g_seekWidgetByName(self._root,"Image_Sure_Gg")
    self.Text_seal = g_seekWidgetByName(self._root,"Text_seal")
    self.Text_wish = g_seekWidgetByName(self._root,"Text_wish")
    self.Text_unl = g_seekWidgetByName(self._root,"Text_unl")
    self.initHeight = self.Panel_tips_show:getContentSize().height
    self.initY = self.Panel_tips_show:getPositionY()
    local skill = ArtifactCache.reopen[#ArtifactCache.reopen].u_AttGetSkillGroup[self.magicType]
    skillData = LocalData.skillModel[skill][data.Lv]
    self.Text_seal:setString(string.format(g_getStrById(14440),math.floor(#ArtifactCache.reopen / 5)))
    self.Text_wish:setString('')
    self.Text_unl:setString('')
    local des = ""
    for i, v in ipairs(ArtifactCache.reopen) do
        if self.magicType == v.MagicId then
            des = v.s_Skill
        end
    end
    local item01 = self.Text_wish:clone()
    item01:setString(des)
    item01:getVirtualRenderer():setMaxLineWidth(self.ListView_1:getContentSize().width)
    item01:ignoreContentAdaptWithSize(true)
    self.ListView_1:pushBackCustomItem(item01)
    local item02 = self.Text_unl:clone()
    item02:setString(string.format(g_getStrById(14439),(ArtifactCache.blessing[#ArtifactCache.blessing].AttGet/100).."%"))
    item02:getVirtualRenderer():setMaxLineWidth(self.ListView_1:getContentSize().width)
    item02:ignoreContentAdaptWithSize(true)
    self.ListView_1:pushBackCustomItem(item02)

    local item1 = self.Text_account:clone()
    item1:setString(g_getStrById(583))
    self.ListView_1:pushBackCustomItem(item1)
    self.Panel_suits_0 = g_seekWidgetByName(self._root,"Panel_suits_0")
    local parent = ccui.Layout:create()
    self.nodes.ListView_short:removeAllChildren()
    self.nodes.ListView_short:stopAllActions()
    self.nodes.ListView_short:setContentSize(self.nodes.ListView_short:getContentSize().width,self.nodes.ListView_short:getContentSize().height * 2)
    local att = table.clone(data.u_Attribute)
    local item2 = self.nodes.ListView_short:clone()
    for i,v in ipairs(ArtifactCache.blessing[#ArtifactCache.blessing].u_Attribute) do
        table.insert(att,v)
    end
    g_createListViewItem(item2,item2,2,att,self.nodes.Panel_basic_att,handler(self,self.updateItem),#att)

    if self.magicCacheData and self.magicCacheData.skinid ~= 0 then    -- 幻化
        local skinData = g_tab("TAB_ArtifactTrans",self.magicCacheData.skinid)
        g_loadTextureByCode(self.Image_icon,"res/icon/Magic/magic_"..skinData.Icon..".png",self)
        self.Text_equip_name:setString(skinData.s_TransName)
    else
        g_loadTextureByCode(self.Image_icon,"res/icon/Magic/magic_"..self.magicData.Icon..".png",self)
        self.Text_equip_name:setString(self.magicData.s_Name)
    end
    if self.maxview then
        self.Text_equip_name:setString(self.Text_equip_name:getString()..g_getStrById(2173))
    end

    local skillData = LocalData.skillModel[self.magicData.Skill][data.MaxSkillLv]

    self.Text_type_show:setString(skillData.s_Describe)
    self.ListView_1:pushBackCustomItem(item2)

    local item3 = self.Text_account:clone()
    item3:setString(g_getStrById(584))
    self.ListView_1:pushBackCustomItem(item3)

    self.Panel_suits = g_seekWidgetByName(self._root,"Panel_suits")
    local item4 = self.nodes.ListView_long:clone()
    -- self.ListView_suits = g_seekWidgetByName(item4,"ListView_suits")
    local data2 = self:getSkillMagicAtt()
    self.Panel_skill = g_seekWidgetByName(self._root,"Panel_skill")
	for i,v in ipairs(data2) do
		local item = self.Panel_skill:clone()
		local str = g_tab("TAB_Attribute",v.u_Attribute[1][1])
        local Text_skill_bonus_att = g_seekWidgetByName(item,"Text_skill")
        local Text_skill_lv = g_seekWidgetByName(item,"Text_skill_lv")
        Text_skill_lv:setString(string.format( g_getStrById(582),v.Level))
		local att 
		if str.Percent == 2 then
			att = v.u_Attribute[1][2]/100 .."%"
		else
			att = v.u_Attribute[1][2]
		end
		Text_skill_bonus_att:setString(str.s_Describe..att)
		if v.Level <= data.MaxSkillLv then
            Text_skill_bonus_att:setColor(cc.c3b(94,67,36))
            Text_skill_lv:setColor(cc.c3b(94,67,36))
		else
            -- Text_skill_bonus_att:setColor(cc.c3b(0,0,0))	
            g_gray(Text_skill_bonus_att)
            g_gray(Text_skill_lv)
		end
		item4:pushBackCustomItem(item)
    end
    item4:setContentSize(item4:getContentSize().width,self.Panel_skill:getContentSize().height * #data2)

    self.ListView_1:pushBackCustomItem(item4)

    local item5 = self.Text_account:clone()
    item5:setString(g_getStrById(585))

    self.ListView_1:pushBackCustomItem(item5)

    local item6 = self.nodes.ListView_long:clone()
    -- local refineList = g_seekWidgetByName(item6,"ListView_suits")
    local Attdata = self:getRefineAtt()
    local refineAtt = g_seekWidgetByName(self._root,"Panel_basic_att")
    g_createListViewItem(self,item6, 2, Attdata,refineAtt, handler(self, self.drawRefineAtt))
    -- self.Panel_refine = g_seekWidgetByName(self._root,"Panel_refine")
    -- -- local att = self:getRefineMagicAtt()[data.MaxRefineLv]
    -- local item6 = self.Panel_refine:clone()
    -- local Text_refine = g_seekWidgetByName(item6,"Text_refine")
    -- local Text_refine_lv = g_seekWidgetByName(item6,"Text_refine_lv")
    -- -- Text_refine:setString(g_getStrById(1043)..att.Atk)
    -- Text_refine_lv:setString(string.format(g_getStrById(1044),data.MaxRefineLv))
    -- print("=================66666",item6:getContentSize().height)
    item6:setContentSize(item6:getContentSize().width,refineAtt:getContentSize().height * (#Attdata)/2)

    self.ListView_1:pushBackCustomItem(item6)


    self.listChild = self.ListView_1:getChildren()
    local height = 0
    local heitab = {}
    for i, v in ipairs(self.listChild) do
        table.insert(heitab, height)
        height = height + v:getContentSize().height + 15
        -- dump(v:getContentSize().height)
    end
    
    self.ListView_1:setContentSize(self.ListView_1:getContentSize().width,height)
    self.Panel_tips_show:setContentSize(self.Panel_tips_show:getContentSize().width,self.ListView_1:getContentSize().height)
    self.Image_Sure_Gg:setContentSize(self.Image_Sure_Gg:getContentSize().width,self.ListView_1:getContentSize().height +self.Image_Sure_Gg:getPositionY() - self.ListView_1:getPositionY())
    self.ListView_1:setEnabled(false)
    local tipsHeight = self.Panel_tips_show:getContentSize().height
    self.Panel_tips_show:setPositionY( self._root:getContentSize().height/2+self.Panel_tips_show:getContentSize().height/2   )
    local tipsY = self.Panel_tips_show:getPositionY()
    local moveY = 0
    if tipsHeight > self.initHeight then
        moveY = tipsHeight - self.initHeight
    else
        moveY = self.initHeight - tipsHeight 
    end
   
    print(moveY,tipsY,self.initY)
   
    self.allChild = self.Panel_tips_show:getChildren()
    self.Panel_tips_show:setPositionY( self.nodes.Panel_aciton:getContentSize().height/2 +self.Panel_tips_show:getContentSize().height/2 )
        print(self.nodes.Panel_aciton:getContentSize().height/2,self.Panel_tips_show:getContentSize().height/2,display.height/2)
        self.allChild = self.Panel_tips_show:getChildren()
        for i,v in ipairs(self.allChild) do
           
            v:setPositionY(v:getPositionY() +self.Panel_tips_show:getPositionY() - self.initY + self.Panel_tips_show:getContentSize().height/2 - 185 )
        end
end

function UITipsMagic:updateItem(item)
    local v = item.data
    local Image_magic_att_icon = g_seekWidgetByName(item,"Image_att_type")
    local Text_magic_att = g_seekWidgetByName(item,"Text_basic_name")
    local Text_basic_num = g_seekWidgetByName(item,"Text_basic_num"):hide()
    g_loadTextureByCode(Image_magic_att_icon,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",v[1],"Icon")..".png",self)
    local att  = g_tab("TAB_Attribute",v[1])
    local str = ""
    if att.Percent == 2 then
        str = v[2]/100 .."%"
    else
        str = v[2]
    end
    Text_magic_att:setString(att.s_Describe.."  "..str)
end

function UITipsMagic:drawRefineAtt( item )
    -- dump(item.data)
    local str = g_tab("TAB_Attribute",item.data[1])
    local Text_basic_name = g_seekWidgetByName(item,"Text_basic_name")
    local Text_basic_num = g_seekWidgetByName(item,"Text_basic_num"):hide()
    local Image_att_type = g_seekWidgetByName(item,"Image_att_type")
    local att 
    if str.Percent == 2 then
        att = item.data[2]/100 .."%"
    else
        att = item.data[2]
    end

    g_loadTextureByCode(Image_att_type,"res/icon/UIAttribute/attribute_"..str.Icon..".png",self)
    Text_basic_name:setString(str.s_Describe.."  "..att)
    -- Text_basic_num:setString(att)
end

function UITipsMagic:getRefineAtt( ... )
    local refineAtt = {}
    for i,v in ipairs(g_tabSrc("TAB_ArtifactRefine")) do
        if #v.u_Attribute > 0 then
            local add = true
            for a,b in ipairs(refineAtt) do
                if b[1] == v.u_Attribute[1] then
                    add = false
                    b[2] = b[2] + v.u_Attribute[2]
                end
            end
            if add then
                local att = {}
                att[1] = v.u_Attribute[1]
                att[2] = v.u_Attribute[2]
                table.insert(refineAtt,att)
            end
        end
    end
    return refineAtt
end

function UITipsMagic:getSkillMagicAtt()
    local skillAtt = {}
    for i,v in ipairs(g_tabSrc("TAB_ArtifactSkillUp")) do
        if v.GroupID == self.magicData.Skill then
            if #v.u_Attribute[1] ~= 0 then
                table.insert( skillAtt, v )
            end
        end
    end

    return skillAtt
end

function UITipsMagic:getRefineMagicAtt()
	local skillAtt = {}
	for i,v in ipairs(g_tabSrc("TAB_ArtifactRefine")) do
			table.insert( skillAtt, v )
	end

	return skillAtt
end
return UITipsMagic