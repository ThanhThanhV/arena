local UITipsSkill = class("UITipsSkill",UIBase)

function UITipsSkill:onInit()
    display.loadSpriteFrames('res/plist/UIMagic.plist','res/plist/UIMagic.png')
    self.csbPath = "res/ccs/UITipsSkill.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.skillId = self._args[1]
    print(self.skillId)
    self.skillLv = self._args[2]
    self.isLock = self._args[3]
    self.isshowlv = self._args[4]
    self.isNottype = self._args[5]
    self.isOpenLock = self._args[6]
    self.skillDes   = self._args[7]
    self.param = self._args[8]
    dump(self._args)
    self.skillData = g_tab('TAB_Skill', self.skillId)

    if not self.skillData then
        self.skillData = LocalData.skillModel[self.skillId][self.skillLv]
    end
    dump(self.skillData)
    if self.nodes.Image_seal then
        self.nodes.Image_seal:hide()
    end
    self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
    self.Image_icon = g_seekWidgetByName(self._root,"Image_icon")
    self.Text_equip_name = g_seekWidgetByName(self._root,"Text_equip_name")
    self.Text_equip_type = g_seekWidgetByName(self._root,"Text_equip_type")
    self.Text_type_show = g_seekWidgetByName(self._root,"Text_type_show")
    self.ListView_1 = g_seekWidgetByName(self._root,"ListView_1")
    self.Panel_account_0_0 = g_seekWidgetByName(self._root,"Panel_account_0_0")
    self.Text_account_0 = g_seekWidgetByName(self._root,"Text_account_0")
    self.Panel_account = g_seekWidgetByName(self._root,"Text_account")
    self.Panel_suits_att = g_seekWidgetByName(self._root,"Panel_suits_att")
    self.Panel_suits = g_seekWidgetByName(self._root,"Panel_suits_1")
    self.Image_Sure_Gg = g_seekWidgetByName(self._root,"Image_Sure_Gg")
    self.Panel_tips_show = g_seekWidgetByName(self._root,"Panel_tips_show")
    self.Image_2 = g_seekWidgetByName(self._root,"Image_2")
    self.initHeight = self.Panel_tips_show:getContentSize().height
    self.initY = self.Panel_tips_show:getPositionY()
    if self.nodes.Text_reson then
        self.nodes.Text_reson:hide()
    end    
    self:DrawUI()
    self:DrawList()
    -- self:getWigthForFont()
end

function UITipsSkill:DrawUI()
    g_loadTextureByCode(self.Image_icon,"res/icon/Skill/skill_"..self.skillData.Icon ..".png",self)
    -- g_loadTextureByCode(self.Image_icon,"res/icon/Skill/skill_".. 10001 ..".png")
    self.Image_2:loadTexture("quality_bg_" .. self.skillData.Quality .. ".png",1)

    if not self.isshowlv then
        if self.skillLv == 0 then
            self.Text_equip_name:setString(self.skillData.s_Name)
        else
            self.Text_equip_name:setString(self.skillData.s_Name.." Lv ".. self.skillLv )
        end
    else
        self.Text_equip_name:setString(self.skillData.s_Name)
    end
    self.Text_type_show:setString(g_getStrById(self.skillData.SkillType + 336))
    if self.isNottype then
        self.Text_type_show:hide()
        self.Text_equip_type:hide()
    end
    -- dump(self.Text_equip_name:getAutoRenderSize().height)
end

function UITipsSkill:DrawList()
    local item1 = self.Panel_account:clone()
    local str =  self.skillDes or self.skillData.s_Describe
    dump(str)
    item1:setString(str)
    local width = self:getWigthForFont(str,item1:getFontSize())
    local widthNum = math.ceil( width/(item1:getContentSize().width) )
    dump(width,"width")
    dump(item1:getContentSize())
    print(widthNum)
    item1:getVirtualRenderer():setMaxLineWidth(item1:getContentSize().width)
    item1:ignoreContentAdaptWithSize(true)
    item1:setString(str)
    item1:setContentSize(item1:getContentSize().width,item1:getContentSize().height+5   ) 
    item1:setPositionY(item1:getContentSize().height + (item1:getContentSize().height - item1:getContentSize().height)/2)

    self.ListView_1:addChild(item1)
    if self.param and self.param.artifactblessreopen and self.param.artifactblessreopen.create_time ~= 0 then
        local Panel_wish_des = self.nodes.Panel_wish_des:clone()
        local Text_wish_des = g_seekWidgetByName(Panel_wish_des,"Text_wish_des")
        Text_wish_des:setString( ArtifactCache.getSkillDes(self.param.artifactblessreopen.configid))
        local reLv = self:artReponLv(self.param.artifactblessreopen.configid)
        if reLv > 0 then
            self.nodes.Image_seal:show()
            local skill = ArtifactCache.reopen[self.param.artifactblessreopen.reopen_lv].u_AttGetSkillGroup[self.param.artifactblessreopen.configid]
            skillData = LocalData.skillModel[skill][self.skilllv]
            self.nodes.Text_seal:setString(string.format(g_getStrById(14440),reLv))
            Text_wish_des:setString(ArtifactCache.getSkillDes(self.param.artifactblessreopen.configid))
        else
            Text_wish_des:setString(g_getStrById(4723))
        end
        self.ListView_1:addChild(Panel_wish_des)
        local Panel_seal_des = self.nodes.Panel_seal_des:clone()
        local Text_seal_des = g_seekWidgetByName(Panel_seal_des,"Text_seal_des")
        local Panel_basic_att = g_seekWidgetByName(Panel_seal_des,"Panel_basic_att"):hide()
        local Image_1 = g_seekWidgetByName(Panel_seal_des,"Image_1")
        local Panel_basic = g_seekWidgetByName(Panel_seal_des,"Panel_basic"):hide()
        local bless = ArtifactCache.blessing[self.param.artifactblessreopen.bless_lv]
        if self.param.artifactblessreopen.bless_lv > 0 then
            Text_seal_des:setString(string.format(g_getStrById(14439),(bless.AttGet/100).."%"))
        end
        if self.param.artifactblessreopen.bless_lv == 1 then
            Text_seal_des:setString(g_getStrById(4724))
        end
        self.ListView_1:addChild(Panel_seal_des)
        if bless.u_Attribute[1][1] then
            local Panel_basic = self.nodes.Panel_basic:clone()
            Panel_basic:show()
            local Image_3 = g_seekWidgetByName(Panel_basic,"Image_3")
            local ListView_basic = g_seekWidgetByName(Panel_basic,"ListView_basic")
            ListView_basic:setZOrder(2)
            g_createListViewItem(ListView_basic,ListView_basic,2,bless.u_Attribute,self.nodes.Panel_basic_att,handler(self,self.updateItem),#bless.u_Attribute)
            self.ListView_1:addChild(Panel_basic)
        end
        
    end

    -- if self.isLock then
        local item2 = self.Panel_account_0_0:clone()
        if self.skillData.CoolDown == 0 then
            -- item2:setString(g_getStrById(209))
            if self.isshowlv then
                -- g_seekWidgetByName(item2,"Text_account_0_0"):setString(g_getStrById(209))
                item2:hide()
            else
                g_seekWidgetByName(item2,"Text_account_0_0"):setString(g_getStrById(209))
            end
        else
            -- g_seekWidgetByName(item2,"Text_account_0_0"):setString(g_getStrById(209))
            local text = g_seekWidgetByName(item2,"Text_account_0_0")
            local Text_chat_info_content , calWidth = g_createRichLabelByCopy(text,string.format(g_getStrById(240),self.skillData.CoolDown,self.skillData.StartRound))
            local width2 = self:getWigthForFont(Text_chat_info_content:getString(),Text_chat_info_content:getFontSize())
            local width 
            print( width2,text:getContentSize().width )
            if math.ceil( width2/text:getContentSize().width ) >1 then
                width = math.min(text:getContentSize().width,width2)
            else
                width = text:getContentSize().width  
            end
            Text_chat_info_content:setContentSize(width,0)
            Text_chat_info_content:ignoreContentAdaptWithSize(false)
            Text_chat_info_content:formatText()
        end
        self.ListView_1:addChild(item2)
    -- end
    

    
    -- self.skillData.u_EffectShow[1] = 1
    if self.skillData.u_EffectShow[1] == 0 or not self.skillData.u_EffectShow[1] then
    else
        local layout = ccui.Layout:create()
        local layout2 = ccui.Layout:create()
        local height = 0
        for i,v in ipairs(self.skillData.u_EffectShow) do
            local item3 = self.Panel_suits:clone()
            local Text_suits_name = g_seekWidgetByName(item3,"Text_suits_name")
            local skillEffect = g_tab("TAB_EffectShow",v)
            if g_language == "kr" then
                Text_suits_name:setString("["..skillEffect.s_EffectName.."]") --王思聪提的需求
            else    
                Text_suits_name:setString("【"..skillEffect.s_EffectName.."】")       
            end    
            layout:addChild(item3)  
            item3:setPosition(0,-height)
            height = height + Text_suits_name:getContentSize().height + 2
            local item4 = self.Panel_suits_att:clone()
            local Text_suits_num = g_seekWidgetByName(item4,"Text_suits_num")
            Text_suits_num:setAnchorPoint(0,1)
            Text_suits_num:setPositionY(Text_suits_num:getPositionY() + (Text_suits_num:getContentSize().height / 2))
            Text_suits_num:getVirtualRenderer():setMaxLineWidth(item4:getContentSize().width - 5)
            Text_suits_num:ignoreContentAdaptWithSize(true)
            Text_suits_num:setString(skillEffect.s_Describe)
            item4:setContentSize(item4:getContentSize().width,Text_suits_num:getContentSize().height) 
            Text_suits_num:setPositionY(Text_suits_num:getContentSize().height)
            item4:setPosition(0,-height)
            height = height + Text_suits_num:getContentSize().height
            layout:addChild(item4)   
        end
        self.ListView_1:addChild(layout)
        layout2:setContentSize(self.ListView_1:getContentSize().width,height)
        self.ListView_1:addChild(layout2)
        
    end

    
   
    if self.isLock and #self.skillData.u_NeedHero ~= 0 then
        local item5 = self.Panel_account_0_0:clone()
        local text = g_seekWidgetByName(item5,"Text_account_0_0")
        local Text_chat_info_content , calWidth 
        -- dump(self.skillData.u_NeedHero)
        if self.isLock == 0 then
            if self.skillData.u_NeedHero[1] ~= 0 then
                -- Text_chat_info_content , calWidth = g_createRichLabelByCopy(text,'')
                Text_chat_info_content , calWidth = g_createRichLabelByCopy(text,string.format(g_getStrById(208),self.skillData.u_NeedHero[1]))
                -- Text_chat_info_content , calWidth = g_createRichLabelByCopy(text,g_getStrById(206))
            else
                if self.skillLv >3 then
                    if self.skillData.u_NeedHero[2] ~= 0 then
                        Text_chat_info_content , calWidth = g_createRichLabelByCopy(text,string.format(g_getStrById(1596),self.skillData.u_NeedHero[2]-100))
                    else
                        Text_chat_info_content , calWidth = g_createRichLabelByCopy(text,g_getStrById(206))
                    end
                else
                    Text_chat_info_content , calWidth = g_createRichLabelByCopy(text,string.format(g_getStrById(208),self.skillData.u_NeedHero[1]))
                end
            end
        elseif self.isLock == 999 then --图鉴查看技能
            Text_chat_info_content , calWidth = g_createRichLabelByCopy(text,g_getStrById(206))
        else
            -- Text_chat_info_content , calWidth = g_createRichLabelByCopy(text,string.format(g_getStrById(207),self.skillData.u_NeedHero[2]))
            -- if self.skillLv >3 then
            --     local skillData = LocalData.skillModel[self.skillId][self.skillLv+1]
            --     if skillData then
            --         Text_chat_info_content , calWidth = g_createRichLabelByCopy(text,string.format(g_getStrById(1596),self.skillLv+1-3))
            --     else
            --         Text_chat_info_content , calWidth = g_createRichLabelByCopy(text,g_getStrById(206))    
            --     end
            -- else
            --     if self.skillData.u_NeedHero[2] == 0 then
            --         Text_chat_info_content , calWidth = g_createRichLabelByCopy(text,g_getStrById(206))
            --     else
            --         Text_chat_info_content , calWidth = g_createRichLabelByCopy(text,string.format(g_getStrById(207),self.skillData.u_NeedHero[2]))
            --     end
            -- end
            if self.skillLv >=3 then
                if self.skillData.u_NeedHero[2] and self.skillData.u_NeedHero[2] ~= 0 then
                    Text_chat_info_content , calWidth = g_createRichLabelByCopy(text,string.format(g_getStrById(1596),self.skillData.u_NeedHero[2]-100))
                else
                    Text_chat_info_content , calWidth = g_createRichLabelByCopy(text,g_getStrById(206))
                end
            else
                if  self.skillData.u_NeedHero[2] == 0 then
                    Text_chat_info_content , calWidth = g_createRichLabelByCopy(text,g_getStrById(206))
                else
                    Text_chat_info_content , calWidth = g_createRichLabelByCopy(text,string.format(g_getStrById(207),self.skillData.u_NeedHero[2]))
                end
            end
        end
        local width2 = self:getWigthForFont(Text_chat_info_content:getString(),Text_chat_info_content:getFontSize())
        local width 
        print( width2,text:getContentSize().width )
        if math.ceil( width2/text:getContentSize().width ) >1 then
            width = math.min(text:getContentSize().width,width2)
        else
            width = text:getContentSize().width  
        end
        Text_chat_info_content:setContentSize(width,0)
        Text_chat_info_content:ignoreContentAdaptWithSize(false)
        Text_chat_info_content:formatText()

        self.ListView_1:addChild(item5)
    end
    if  self.isOpenLock and next(self.isOpenLock) and self.isOpenLock.isOpen then
        local item5 = self.Panel_account_0_0:clone()
        local text = g_seekWidgetByName(item5,"Text_account_0_0")
        text:setString(self.isOpenLock.des)
        -- local Text_chat_info_content , calWidth = g_createRichLabelByCopy(text,string.format(g_getStrById(4403),self.isOpenLock.des))
        self.ListView_1:addChild(item5)
    end
    

    -- self.listChild = self.ListView_1:getChildren()
    -- local height = 0
    -- for i, v in ipairs(self.listChild) do
    --     height = height + v:getContentSize().height
    -- end
    -- self.ListView_1:setContentSize(self.ListView_1:getContentSize().width,height)
    -- self.Image_Sure_Gg:setContentSize(self.Image_Sure_Gg:getContentSize().width,150+self.ListView_1:getContentSize().height)
    -- self.ListView_1:setTouchEnabled(false)
    -- -- self.Image_Sure_Gg:setPositionY(self.Image_Sure_Gg:getPositionY() -self.Image_Sure_Gg:getContentSize().height/2 )
    -- self.Panel_tips_show:setContentSize(self.Panel_tips_show:getContentSize().width,150+self.ListView_1:getContentSize().height)

    -- -- self.Panel_tips_show:setPositionY( self._root:getContentSize().height/2+self.Panel_tips_show:getContentSize().height/2   )
    -- local tipsHeight = self.Panel_tips_show:getContentSize().height
    -- self.Panel_tips_show:setPositionY( self._root:getContentSize().height/2+self.Panel_tips_show:getContentSize().height/2   )
    -- local tipsY = self.Panel_tips_show:getPositionY()
    -- local moveY = 0
    -- if tipsHeight > self.initHeight then
    --     moveY = tipsHeight - self.initHeight
    -- else
    --     moveY = self.initHeight - tipsHeight 
    -- end
    -- print(moveY,tipsY,self.initY)
    -- self.allChild = self.Panel_tips_show:getChildren()
    -- for i,v in ipairs(self.allChild) do
    --     if self.Panel_tips_show:getContentSize().height > self._root:getContentSize().height/2 then
    --         v:setPositionY(v:getPositionY() +moveY )
    --     else
    --         v:setPositionY(v:getPositionY()  -moveY  )

    --     end
    -- end
    self.ListView_1:setTouchEnabled(false)
    self.listChild = self.ListView_1:getChildren()
    local height = 0
    local heitab = {}
    for i, v in ipairs(self.listChild) do
        table.insert(heitab, height)
        height = height + v:getContentSize().height
    end
    dump(height)
    self.ListView_1:setContentSize(self.ListView_1:getContentSize().width,height)
    if GAME_NAME == "xiyou" then
        self.Panel_tips_show:setContentSize(self.Panel_tips_show:getContentSize().width,200+height)  
        self.Image_Sure_Gg:setContentSize(self.Image_Sure_Gg:getContentSize().width,200+height)  
    else
        if height>350 then
            self.Panel_tips_show:setContentSize(self.Panel_tips_show:getContentSize().width,150+height)  
            self.Image_Sure_Gg:setContentSize(self.Image_Sure_Gg:getContentSize().width,150+height)
        else
            self.Panel_tips_show:setContentSize(self.Panel_tips_show:getContentSize().width,200+height)  
            self.Image_Sure_Gg:setContentSize(self.Image_Sure_Gg:getContentSize().width,150+height)  
        end
    end
    
    local tipsHeight = self.Panel_tips_show:getContentSize().height
   
        local tipsY = self.Panel_tips_show:getPositionY()
        local moveY = 0
        if tipsHeight > self.initHeight then
            moveY = tipsHeight - self.initHeight
        else
            moveY = self.initHeight - tipsHeight 
        end
      
       
        self.Panel_tips_show:setPositionY( self.nodes.Panel_aciton:getContentSize().height/2 +self.Panel_tips_show:getContentSize().height/2 )
        print(self.nodes.Panel_aciton:getContentSize().height/2,self.Panel_tips_show:getContentSize().height/2,display.height/2)
        self.allChild = self.Panel_tips_show:getChildren()
        for i,v in ipairs(self.allChild) do
           
            v:setPositionY(v:getPositionY() +self.Panel_tips_show:getPositionY() - self.initY + self.Panel_tips_show:getContentSize().height/2 - 185 )
        end
end

function UITipsSkill:updateItem(item)
    local v = item.data
    local Image_magic_att_icon = g_seekWidgetByName(item,"Image_att_type")
    local Text_basic_num = g_seekWidgetByName(item,"Text_basic_num"):hide()
    local Text_basic_name = g_seekWidgetByName(item,"Text_basic_name")
    local att = g_tab("TAB_Attribute",v[1])
    local str = att.s_Describe.." "
    if att.Percent == 1 then
        str = str ..v[2]
    else
        str = str ..v[2]/100 .."%"
    end
    Text_basic_name:setString(str)
    self:loadIcon(Image_magic_att_icon,"UIAttribute","attribute_"..att.Icon)
end

function UITipsSkill:artReponLv(id)
    if not self.param.artifactblessreopen.reopen_lv or self.param.artifactblessreopen.reopen_lv == 0 then
        return -1
    end
    local lv = math.floor(ArtifactCache.reopen[self.param.artifactblessreopen.reopen_lv].Lv/5)
    local mof =  ArtifactCache.reopen[self.param.artifactblessreopen.reopen_lv].Lv%5

    if mof >= id then
        lv = lv + 1
    end

    return lv
end

function UITipsSkill:getWigthForFont(str,font)
    local fontSize = font
    local lenInByte = #str
    local width = 0
    for i=1,lenInByte do
        local curByte = string.byte(str, i)
        local byteCount = 1;
        if curByte>0 and curByte<=127 then
            byteCount = 1
        elseif curByte>=192 and curByte<223 then
            byteCount = 2
        elseif curByte>=224 and curByte<239 then
            byteCount = 3
        elseif curByte>=240 and curByte<=247 then
            byteCount = 4
        end    
        local char = string.sub(str, i, i+byteCount-1)
        i = i + byteCount -1
        if byteCount == 1 then
            width = width + fontSize * 0.2
        else
            width = width + fontSize
        end
    end
    return width
    
end

return UITipsSkill