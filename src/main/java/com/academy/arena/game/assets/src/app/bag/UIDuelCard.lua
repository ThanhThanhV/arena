local UIDuelCard = class("UIDuelCard",UIBase)

function UIDuelCard:onInit( ... )
    self.csbPath = "res/ccs/UIDuelCard.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.data = self._args.data
    -- self.data = {}
    -- self.data.configid = 3355
    self.cardData = g_tab("TAB_DuelCard",self.data.configid)
    self.itemData = g_tab("TAB_Item",self.cardData.Item)
    dump(self.cardData)
    self.Panel_card = g_seekWidgetByName(self._root,"Panel_card")
    self.Text_card_name = g_seekWidgetByName(self._root,"Text_card_name")
    self.ListView_45 = g_seekWidgetByName(self._root,"ListView_45")
    self.Panel_skill = g_seekWidgetByName(self._root,"Panel_skill")
    self.Panel_stars = g_seekWidgetByName(self._root,"Panel_stars")
    self.Text_type_name = g_seekWidgetByName(self._root,"Text_type_name")
    self.Image_type = g_seekWidgetByName(self._root,"Image_type")
    self.Text_tips = g_seekWidgetByName(self._root,"Text_tips")
    self.Panel_text = g_seekWidgetByName(self._root,"Panel_text")
    self.Panel_skill_0 = g_seekWidgetByName(self._root,"Panel_skill_0")
    self.Image_Sure_Gg = g_seekWidgetByName(self._root,"Image_Sure_Gg")
    self.initHeight = self.Image_Sure_Gg:getContentSize().height
    self.initY = self.Image_Sure_Gg:getPositionY()
    self.Image_1 = g_seekWidgetByName(self._root,"Image_1")
    self:drawUI()
    local effect  = GameEffect.createEffect(self,4,194,nil,nil,false,false)
    effect:addTo(self.nodes.Panel_role_effect)
    effect:setPosition(self.nodes.Panel_role_effect:getContentSize().width/2,self.nodes.Panel_role_effect:getContentSize().height/2 )
    effect:setAnimation(0,"animation",true)
end

function UIDuelCard:drawUI( ... )
    if self.cardData.s_Describe ~= 0 then
        self.Text_tips:setString(self.cardData.s_Describe)
    else
        self.Text_tips:setString('')
    end
    self.Text_card_name:setString(self.itemData.s_Name)
    g_loadTextureByCode(self.Image_type,"res/icon/UIDuelCard/duelcard_rank_"..self.itemData.Quality..".png",self)
    g_loadTextureByCode(self.nodes.Image_card,"res/icon/UIDuelCard/duelcard_whole_"..self.itemData.Icon..".png",self)
    self.Text_type_name:setString(self.cardData.s_Features)
    for i=1,5 do
        if i<= self.cardData.Star then
            g_seekWidgetByName(self._root,"Image_star_"..i):show()
        else
            g_seekWidgetByName(self._root,"Image_star_"..i):hide()
        end
    end
    local item1 = self.Panel_skill:clone()
    local Text_carry = g_seekWidgetByName(item1,"Text_carry")
    local Panel_skill = g_seekWidgetByName(item1,"Panel_skill_item")
    local Text_skill_name = g_seekWidgetByName(item1,"Text_skill_name")
    local Text_type = g_seekWidgetByName(item1,"Text_type")
    local Text_type_skill = g_seekWidgetByName(item1,"Text_type_name")
    local ListView_text = g_seekWidgetByName(item1,"ListView_text")
    local Text_account = g_seekWidgetByName(item1,"Text_des")
    local nowHeight = Text_account:getContentSize().height
    local Panel_text = self.Panel_text:clone()
    local skillData = g_tab("TAB_Skill",self.cardData.u_Skill[1][2])
    Text_skill_name:setString(skillData.s_Name..'Lv.'..skillData.Level)
    local Text_explain = g_seekWidgetByName(Panel_text,"Text_explain")
    local skill = Skill:create({skillId = self.cardData.u_Skill[1][2],isHide = true,isLock = 0})
    Panel_skill:addChild(skill)
    if self.cardData.u_Skill[1][1] == 1 then
        Text_type_skill:setString(g_getStrById(338))
    else
        Text_type_skill:setString(g_getStrById(339))    
    end
    if self.cardData.EvoLevel ~= 0 then
        Text_account:hide()
        Text_explain:setString(skillData.s_Describe)
        Text_explain:getVirtualRenderer():setMaxLineWidth(Text_explain:getContentSize().width)
        Text_explain:ignoreContentAdaptWithSize(true)
        Text_explain:setString(skillData.s_Describe)
        Panel_text:setContentSize(Panel_text:getContentSize().width,Text_explain:getContentSize().height+5   ) 
        local widthNum = math.ceil( g_getWigthForFont(skillData.s_Describe,18)/Text_explain:getContentSize().width )
        local hight = widthNum*20 - Text_explain:getContentSize().height
        if hight > 0 then
            print(hight)
        end
        ListView_text:pushBackCustomItem(Panel_text)
    else

        Text_explain:getVirtualRenderer():setMaxLineWidth(Text_account:getContentSize().width)
		Text_explain:ignoreContentAdaptWithSize(true)
        Text_explain:setString(skillData.s_Describe)

        Panel_text:setContentSize(Panel_text:getContentSize().width,Text_explain:getContentSize().height+5   ) 
        local widthNum = math.ceil( g_getWigthForFont(skillData.s_Describe,18)/Text_explain:getContentSize().width )
        local hight = widthNum*20 - Text_explain:getContentSize().height
        if hight > 0 then
            print(hight)
        end
        ListView_text:pushBackCustomItem(Panel_text)
        -- if Text_account:getContentSize().height - nowHeight > 0 then
        --     item1:setContentSize(item1:getContentSize().width,item1:getContentSize().height+Text_account:getContentSize().height - nowHeight + 5) 
        -- end

        -- Text_account:setPositionY(Text_account:getContentSize().height + (item1:getContentSize().height - Text_account:getContentSize().height)/2)
    end        
    

    self.ListView_45:addChild(item1)

    if self.cardData.EvoLevel ~= 0 then
        -- local item2 = self.Panel_skill_0:clone()
        -- local Text_carry = g_seekWidgetByName(item2,"Text_carry")
        -- local Panel_skill = g_seekWidgetByName(item2,"Panel_skill_item")
        -- local ListView_text = g_seekWidgetByName(item2,"ListView_text")
        -- local Panel_text = self.Panel_text:clone()
        -- local Text_explain = g_seekWidgetByName(Panel_text,"Text_explain")

        -- local skillData = g_tab("TAB_Skill",self.cardData.u_Skill[2][2])
        -- local skill = Skill:create({skillId = self.cardData.u_Skill[2][2],isHide = true,isLock = 0})
        -- Panel_skill:addChild(skill)

        -- Text_explain:setString(skillData.s_Describe)
        -- Text_explain:getVirtualRenderer():setMaxLineWidth(Text_explain:getContentSize().width)
        -- Text_explain:ignoreContentAdaptWithSize(true)
        -- Text_explain:setString(skillData.s_Describe)
        -- Panel_text:setContentSize(Panel_text:getContentSize().width,Text_explain:getContentSize().height+5   ) 
        
        -- ListView_text:pushBackCustomItem(Panel_text)
        -- self.ListView_45:addChild(item2)

    end 


    self.ListView_45:setTouchEnabled(false)
    self.listChild = self.ListView_45:getChildren()
    local height = 0
    local heitab = {}
    for i, v in ipairs(self.listChild) do
        table.insert(heitab, height)
        height = height + v:getContentSize().height
    end
    -- dump(height)
    self.ListView_45:setContentSize(self.ListView_45:getContentSize().width,height)
    self.Image_1:setContentSize(self.Image_1:getContentSize().width,height)
    -- -- if height>350 then
    -- --     self.Panel_tips_show:setContentSize(self.Panel_tips_show:getContentSize().width,150+height)  
    -- --     self.Image_Sure_Gg:setContentSize(self.Image_Sure_Gg:getContentSize().width,150+height)
    -- -- else
    -- --     self.Panel_tips_show:setContentSize(self.Panel_tips_show:getContentSize().width,200+height)  
    -- --     self.Image_Sure_Gg:setContentSize(self.Image_Sure_Gg:getContentSize().width,200+height)  
    -- -- end

    
    -- local tipsHeight = self.Image_Sure_Gg:getContentSize().height
   
    -- local tipsY = self.Image_Sure_Gg:getPositionY()
    -- local moveY = 0
    -- if tipsHeight > self.initHeight then
    --     moveY = tipsHeight - self.initHeight
    -- else
    --     moveY = self.initHeight - tipsHeight 
    -- end
    self.Image_Sure_Gg:setContentSize(self.Image_Sure_Gg:getContentSize().width,390 + height)
    
    -- self.Image_Sure_Gg:setPositionY( self.nodes.Panel_aciton:getContentSize().height/2 +self.Image_Sure_Gg:getContentSize().height/2 )
    -- print(self.nodes.Panel_aciton:getContentSize().height/2,self.Image_Sure_Gg:getContentSize().height/2,display.height/2)
    -- self.allChild = self.Image_Sure_Gg:getChildren()
    -- for i,v in ipairs(self.allChild) do
    --     v:setPositionY(v:getPositionY() +self.Image_Sure_Gg:getPositionY() - self.initY + self.Image_Sure_Gg:getContentSize().height/2 - 185 )
    -- end
        
end

return UIDuelCard