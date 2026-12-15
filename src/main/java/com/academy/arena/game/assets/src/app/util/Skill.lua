local Skill = class("Skill",UIBase)

function Skill:onInit()
    -- self.csbPath = "res/ccs/Skill.csb"
    -- self:createNode(nil,false)
    self._root = g_itemnodes_cp[self.__cname]:clone()
    self._root:setPosition(cc.p(0, 0))
    self:addChild(self._root)
    
    self.skillId = self._args.skillId
    -- dump(self.skillId)
    self.quality =  self._args.quality
    self.isLock = self._args.isLock
    self.lv = self._args.lv
    self.isShowlv = self._args.isShowlv
    local skillData = {}
    local skill = {}
    for i,v in ipairs(g_tabSrc("TAB_Skill")) do
        if v.GroupID == self.skillId  then
            table.insert( skill,v )
        end
    end

    if #skill == 0 and self.lv then
        print("no skill "..self.skillId)
        return 
    end
    if self.lv and  self.lv > #skill then
        self.lv = #skill
    end
    dump(self.lv)
    if not self.lv then
        skillData =g_tab("TAB_Skill",self.skillId )
        self.lv = skillData.Level
    else
        skillData = skill[self.lv]
    end
    dump(skillData)
    -- dump(skillData)

    self.skillData = skillData

    -- g_seekWidgetByName(self._root,"Panel_root",handler(self,self.openTips))
        UIBase:addTouchEventListenerWithType(self._root,handler(self,self.openTips))
    self.Image_bg = g_seekWidgetByName(self._root,"Image_bg")
    self.Image_skill_icon = g_seekWidgetByName(self._root,"Image_skill_icon")
    self.Text_lv = g_seekWidgetByName(self._root,"Text_lv")
    self.Text_lv_0 = g_seekWidgetByName(self._root,"Text_lv_0")
    if self.quality then
        self.Image_bg:loadTexture("quality_bg_" .. self.quality .. ".png",1)
    else
        self.Image_bg:loadTexture("quality_bg_" .. skillData.Quality .. ".png",1)
    end
    g_loadTextureByCode(self.Image_skill_icon,"res/icon/Skill/skill_"..skillData.Icon ..".png",self)
    if self.lv then
        self.Text_lv:setString(self.lv)
    end
    if self._args.isHide then
        self.Text_lv:hide()
        self.Text_lv_0:hide()
    end
    if self._args.leftLv then
        self.Text_lv_0:setString(self.lv)
        self.Text_lv:hide()
    end

    self.Image_selected = g_seekWidgetByName(self._root,"Image_selected"):hide()
    if self._args.isLock == 1 then
        g_seekWidgetByName(self._root,"Image_selected"):show()
    end     
end

function Skill:settouchenabled(bool)
    self._root:setTouchEnabled(bool)
end

function Skill:skillName()
    -- body
    return self.skillData.s_Name
end

function Skill:skillData( ... )
    return self.skillData
end

function Skill:openTips(  )
    dump("openTips")
    dump(self.isLock)
    dump(self.lv)
    if not self.isLock and not self.lv then
        g_openDlgWithName("UITipsSkill",DlgManager._tips,{self.skillId,self.lv or 1})
    else
        if  not self.isLock then
            g_openDlgWithName("UITipsSkill",DlgManager._tips,{self.skillId,self.lv or 1, 1})
        else
            if self.isLock == 0 then -- self.isLock = 0 不显示已满级
                
                 g_openDlgWithName("UITipsSkill",DlgManager._tips,{self.skillId,self.lv or 1,nil,self.isShowlv})   
            else
                g_openDlgWithName("UITipsSkill",DlgManager._tips,{self.skillId,self.lv or 1, self.isLock})
            end    
        end        
    end
    
end

return Skill