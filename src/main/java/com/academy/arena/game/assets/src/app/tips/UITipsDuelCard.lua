local UITipsDuelCard = class("UITipsDuelCard",UIBase)

function UITipsDuelCard:onInit(  )
    self.csbPath = "res/ccs/UITipsDuelCard.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.data = self._args.data
    dump(self.data)
    self.itemData = g_tab("TAB_Item",self.data.configid)
    self.cardData = g_tab("TAB_DuelCard",self.itemData.CardId)
    self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
    self.Text_equip_name = g_seekWidgetByName(self._root,"Text_equip_name")
    -- self.Button_question = g_seekWidgetByName(self._root,"Button_question",handler(self, self.openRule))
    self.ListView_2 = g_seekWidgetByName(self._root,"ListView_2")
    self.Panel_skill_1 = g_seekWidgetByName(self._root,"Panel_skill_1")
    self.Panel_skill_2 = g_seekWidgetByName(self._root,"Panel_skill_2")
    self.Panel_button = g_seekWidgetByName(self._root,"Panel_button")
    self.Button_resolve = g_seekWidgetByName(self._root,"Button_resolve",handler(self, self.resolve))
    self.Button_up = g_seekWidgetByName(self._root,"Button_up",handler(self, self.cardUp))
    -- self.Button_off = g_seekWidgetByName(self._root,"Button_off",handler(self, self.cardOff))
    self.Button_dress = g_seekWidgetByName(self._root,"Button_dress",handler(self, self.cardDress))
    self.Image_show_pes = g_seekWidgetByName(self._root,"Image_show_pes")
    self.Panel_tips_show = g_seekWidgetByName(self._root,"Panel_tips_show")
    self.Image_Sure_Gg = g_seekWidgetByName(self._root,"Image_Sure_Gg")
    self.initHeight = self.Panel_tips_show:getContentSize().height
    self.initY = self.Panel_tips_show:getPositionY()
    self:drawUI()
end

function UITipsDuelCard:drawUI( ... )
    local nitem = G_ItemAll:icon({configid = self.cardData.Item,netData = self.itemData})
    self.Panel_item:addChild(nitem)
    dump(self.itemData)
    if self.cardData.EvoLevel > 0 then
        self.Text_equip_name:setString(self.itemData.s_Name..'+'..self.cardData.EvoLevel)
    else
        self.Text_equip_name:setString(self.itemData.s_Name)
    end
    self.Text_equip_name:setColor(g_getColor(self.itemData.Quality + 1))
    self.nodes.Text_type_name:setString(self.itemData.s_UseDesc)
    g_loadTextureByCode(self.Image_show_pes,"res/icon/TipsQuality/tipsquality_"..self.cardData.Quality+1 ..".png",self)

    local item1 = self.Panel_skill_1:clone()
    local Text_skill = g_seekWidgetByName(item1,"Text_skill")
    local Panel_skill = g_seekWidgetByName(item1,"Panel_skill")
    local Text_skill_name = g_seekWidgetByName(item1,"Text_skill_name")
    local Text_type = g_seekWidgetByName(item1,"Text_type")
    local Text_type_skill = g_seekWidgetByName(item1,"Text_type_skill")
    local ListView_text = g_seekWidgetByName(item1,"ListView_text")
    local Text_cool = g_seekWidgetByName(item1,"Text_cool")
    local Panel_text = g_seekWidgetByName(item1,"Panel_text"):clone()
    local skillData = g_tab("TAB_Skill",self.cardData.u_Skill[1][2])
    dump(self.cardData.u_Skill)
    for i,v in ipairs(self.cardData.u_Skill) do
        dump(v)
        if v[1] == 1 then
            dump(g_tab("TAB_Skill",v[2], 's_Name'))
            Text_skill_name:setString(g_tab("TAB_Skill",v[2], 's_Name')..'Lv.'..g_tab("TAB_Skill",v[2], 'Level'))
        end
    end
    local Text_explain = g_seekWidgetByName(Panel_text,"Text_explain")
    dump(skillData)
    local skill = Skill:create({skillId = self.cardData.u_Skill[1][2],isHide = true,isLock = true})
    Panel_skill:addChild(skill)
    if self.cardData.u_Skill[1][1] == 1 then
        Text_type_skill:setString(g_getStrById(338))
    else
        Text_type_skill:setString(g_getStrById(339))    
    end
    if skillData.CoolDown == 0 then
        Text_cool:setString(g_getStrById(209))
    else
        local text = Text_cool
        local Text_chat_info_content , calWidth = g_createRichLabelByCopy(Text_cool,string.format(g_getStrById(240),skillData.CoolDown,skillData.StartRound))
    end
    Text_explain:setString(skillData.s_Describe)
    Text_explain:getVirtualRenderer():setMaxLineWidth(Text_explain:getContentSize().width)
    Text_explain:ignoreContentAdaptWithSize(true)
    Panel_text:setContentSize(Panel_text:getContentSize().width,Text_explain:getContentSize().height+5   ) 
    ListView_text:pushBackCustomItem(Panel_text)

    self.ListView_2:addChild(item1)

    if self.cardData.EvoLevel ~= 0 then
        local item2 = self.Panel_skill_2:clone()
        local Text_skill = g_seekWidgetByName(item2,"Text_skill")
        local Panel_skill = g_seekWidgetByName(item2,"Panel_skill")
        local ListView_text = g_seekWidgetByName(item2,"ListView_text")
        local Panel_text = g_seekWidgetByName(item2,"Panel_text"):clone()
        local Text_explain = g_seekWidgetByName(Panel_text,"Text_explain")

        local skillData = g_tab("TAB_Skill",self.cardData.u_Skill[2][2])
        -- Text_skill_name:setString(skillData.s_Name)
        local skill = Skill:create({skillId = self.cardData.u_Skill[2][2],isHide = true,isLock = 0})
        Panel_skill:addChild(skill)

        Text_explain:setString(skillData.s_Describe)
        Text_explain:getVirtualRenderer():setMaxLineWidth(Text_explain:getContentSize().width)
        Text_explain:ignoreContentAdaptWithSize(true)
        Text_explain:setString(skillData.s_Describe)
        Panel_text:setContentSize(Panel_text:getContentSize().width,Text_explain:getContentSize().height+5   ) 
        
        ListView_text:pushBackCustomItem(Panel_text)
        self.ListView_2:addChild(item2)

    end

    local height = 0

    if self._args.hidetabs then
    else
        local item3 = self.Panel_button:clone()
        self.ListView_2:addChild(item3)
    end

    self.ListView_2:setTouchEnabled(false)
    self.listChild = self.ListView_2:getChildren()
    
    local heitab = {}
    for i, v in ipairs(self.listChild) do
        table.insert(heitab, height)
        height = height + v:getContentSize().height
    end
    dump(height)
    self.ListView_2:setContentSize(self.ListView_2:getContentSize().width,height)

    if height>350 then
        self.Panel_tips_show:setContentSize(self.Panel_tips_show:getContentSize().width,190+height)  
        self.Image_Sure_Gg:setContentSize(self.Image_Sure_Gg:getContentSize().width,190+height)
    else
        self.Panel_tips_show:setContentSize(self.Panel_tips_show:getContentSize().width,height + 20)  
        self.Image_Sure_Gg:setContentSize(self.Image_Sure_Gg:getContentSize().width,190+height)  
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
function UITipsDuelCard:getWigthForFont(str,font)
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

function UITipsDuelCard:hidetabs()
end

function UITipsDuelCard:openRule( ... )
    
end
function UITipsDuelCard:resolve( ... )
    g_openDlgWithName('UIDuelCardResolve', nil, {card = self._args.data})
    self:close()
end
function UITipsDuelCard:cardUp( ... )
    g_openDlgWithName('UIDuelCardEvolution', nil, {card = {configid = g_tab('TAB_Item', self._args.data.configid, 'CardId')}})
    self:close()
end
function UITipsDuelCard:cardOff( ... )
    
end
function UITipsDuelCard:cardDress( ... )
    g_openUIBySouceType(57)
end
return UITipsDuelCard