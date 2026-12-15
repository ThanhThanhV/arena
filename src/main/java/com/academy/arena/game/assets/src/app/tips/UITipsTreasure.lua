local UITipsTreasure = class("UITipsTreasure",UIBase)

function UITipsTreasure:onInit( ... )
    self.csbPath = "res/ccs/UITipsTreasure.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.data = self._args
    dump(self.data)
    self.configid = self.data.configid
    self.item = self._args.item
    self.localData = g_tab("TAB_Item",self.data.configid)
	self.attData = g_tab("TAB_Treasure",self.data.configid)
    self.heroData = self._args.heroData
    -- print(debug.traceback())
    self.quil = {
        2773,2774,2775
    }
    self.title = {2630,2631,2632,2633,2634,2635,2636,2637,2638,2639,2640,2641}

    local nitem = G_ItemAll:icon({configid =self.configid})
    self.nodes.Panel_item:addChild(nitem)

    self.nodes.Text_equip_name:setString("["..g_getStrById(self.quil[self.attData.Grade]).."]"..self.localData.s_Name)
    if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") or FAXINGNAME == 'xmttw' or FAXINGNAME == 'obt' then
        g_setLabelScale(self.nodes.Text_equip_name)
    end
    self.nodes.Text_equip_name:setColor(g_convertColor(g_tab("TAB_Color",self.localData.Quality + 1,"s_Color")))
    self.nodes.Text_type_show:setString(self.localData.s_TypeDesc)
    if self.data.heroid then
        self.heroData = HeroCache.getHeroInfo(self.data.heroid)
    else    
        if self.data.data.heroid ~= 0 and not self.heroData then
            self.heroData = HeroCache.getHeroInfo(self.data.data.heroid)
        end
    end    
    if FAXINGNAME == "obt" then
        self.nodes.Text_suit_name:setString(g_getStrById(self.title[self.attData.Type]).." "..g_getStrById(2776))
    else
        self.nodes.Text_suit_name:setString(g_getStrById(self.title[self.attData.Type])..g_getStrById(2776))
    end
    g_loadTextureByCode(self.nodes.Image_blue_ball,"res/icon/UITreasureSuit/treasuresuit_"..self.attData.Type..".png",self)
    self.Panel_basic = g_seekWidgetByName(self._root,"Panel_basic")
    self.Panel_random = g_seekWidgetByName(self._root,"Panel_random")
    self.Panel_suits = g_seekWidgetByName(self._root,"Panel_suits")
    self.Panel_skill = g_seekWidgetByName(self._root,"Panel_skill")
    self.Panel_describe = g_seekWidgetByName(self._root,"Panel_describe")
    self.Panel_two_button = g_seekWidgetByName(self._root,"Panel_two_button")
    self.Panel_four_button = g_seekWidgetByName(self._root,"Panel_four_button")
    self.Panel_five_button = g_seekWidgetByName(self._root,"Panel_five_button")
    self.Panel_basic_att = g_seekWidgetByName(self._root,"Panel_basic_att")
    self.Panel_suits_att_1 = g_seekWidgetByName(self._root,"Panel_suits_att_1")
    self.Panel_suits_att_2 = g_seekWidgetByName(self._root,"Panel_suits_att_2")
    self.ListView_2 = g_seekWidgetByName(self._root,"ListView_2")
    self.Panel_tips_show = g_seekWidgetByName(self._root,"Panel_tips_show")
    self.Image_Sure_Gg = g_seekWidgetByName(self._root,"Image_Sure_Gg")
    self.Image_show_pes = g_seekWidgetByName(self._root,"Image_show_pes")
    self.Image_2 = g_seekWidgetByName(self._root,"Image_2")
    self.initHeight = self.Panel_tips_show:getContentSize().height
    self.initY = self.Panel_tips_show:getPositionY()
    self.Button_question = g_seekWidgetByName(self._root,"Button_question",handler(self,self.openRule))
    self:drawUI()
end

function UITipsTreasure:drawUI()
    
    self:drawList()

end

function UITipsTreasure:openRule( ... )
    g_openDlgWithName("UIRule",DlgManager._tips,{73})
end

function UITipsTreasure:off( ... )
    if self.data.scheme then
        local reader = treasure_pb.MSG_TREASURE_SCHEME_SAVE_REQ()
        reader.configid = self.data.scheme.configid
        for i,v in ipairs(self.data.scheme.itemid) do
            if v > 0 and ItemCache.getItemInfo(v).configid == self.configid then
                reader.treasureid:append(0)
            else
                reader.treasureid:append(v)
            end
        end
        NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_SCHEME_SAVE_REQ, reader)
    else
        local reader = hero_pb.MSG_HERO_DETTACH_TREASURE_REQ()
        reader.heroid = self.data.data.heroid
        reader.index = g_tab("TAB_Treasure", self.configid, 'Position')
        NetWorkManager.sendMsg(msg_pb.MSGID_HERO_DETTACH_TREASURE_REQ, reader)
    end
    self:close()
end
function UITipsTreasure:wash( ... )
    local jump, open = g_checkCanJump(156)
    if jump then
        g_openDlgWithName('UITreasureWash', nil, {tredata =self.data.data })
        self:close()
    end
end
function UITipsTreasure:change( ... )
    g_openDlgWithName('UIMyHeroTreasureList', nil, {tredata = self.data.data, scheme = self.data.scheme})
    self:close()
end
function UITipsTreasure:add( ... )
    local jump, open = g_checkCanJump(157)
    if jump then
        -- g_closeDlgWithName("UIMyHero")
        g_openDlgWithName('UIEquip', DlgManager._ui, {3})
        self:close()
    end
end
function UITipsTreasure:dress( ... )
    local jump, open = g_checkCanJump(159)
    if jump then
        self:close()
        g_openDlgWithName("UIMyHeroBag",DlgManager._ui)
        if g_manager:find("UIBag") then
            g_closeDlgWithName("UIBag")
        end
    end
end
function UITipsTreasure:turn( ... )
    local jump, open = g_checkCanJump(158)
    if jump then
        g_openDlgWithName('UITreasureChange', nil, {tredata =self.data.data })
        self:close()
    end
end
function UITipsTreasure:sell( ... )
    local jump, open = g_checkCanJump(155)
    if jump then
        g_openDlgWithName("UITreasureSell"):setData(function ()
            local reader = treasure_pb.MSG_TREASURE_SELL_REQ()

            reader.itemid:append(self.data.data.id)
            NetWorkManager.sendMsg(msg_pb.MSGID_TREASURE_SELL_REQ,reader)

        end,{self.data},1)
    end
    -- g_openDlgWithName("UITipsSell",DlgManager._border,{self.configid,self.data})
end
function UITipsTreasure:drawList( ... )
    local sunData
    if self.heroData and self.heroData.id then
        sunData = ResonanceCache.isSunHero(self.heroData.id)
    end
    self.sunData = sunData
    local attData = self.attData.u_BaseAtt
    local item1 = self.Panel_basic:clone()
    g_createListViewItem(self,g_seekWidgetByName(item1,"ListView_basic"),1,{attData},self.Panel_basic_att,handler(self,self.updateItemAtt),1,nil,nil,nil,nil)
    item1:setName("item1")
    self.ListView_2:pushBackCustomItem(item1)
    local height1 = item1:getContentSize().height

    local prop = self.data.data.prop
    if #prop == 0 then
        prop = {}
        
        table.insert( prop, {}  )
        table.insert( prop, {}  )
    end
    if #prop == 1 then
        table.insert( prop, {}  )
    end
    local item2 = self.Panel_random:clone()
    g_createListViewItem(self,g_seekWidgetByName(item2,"ListView_basic"),1,prop,self.Panel_basic_att,handler(self,self.updateItemAttRandom),#prop,nil,nil,nil,nil)
    item2:setName("item2")
    self.ListView_2:pushBackCustomItem(item2)
    local height2 = item2:getContentSize().height
    self.Button_preview = g_seekWidgetByName(self._root,"Button_preview",handler(self,self.yulan))
    if self.attData.Grade <= 1 then
        self.Button_preview :hide()
    end
    local num ,star= self:attAll()
   
    local suitsAtt = {}
    for i,v in ipairs(g_tabSrc("TAB_TreasureSuitAtt")) do
        if self.attData.Type == v.Type and v.Star == star then
            suitsAtt = v.u_SuitAtt
            break
        end
    end
    local suttAtt = {}
    local skills = {}
    for i,v in ipairs(suitsAtt) do
        if v[2] == 1 then
            table.insert( suttAtt, v )
        end
        if v[2] == 2 then
            table.insert( skills,v )
           
        end
    end
    local item3 = self.Panel_suits:clone()
    local Text_suits_have = g_seekWidgetByName(item3,"Text_suits_have")
    Text_suits_have:setString("("..num.."/".."4"..")")
    local Text_suits_des = g_seekWidgetByName(item3,"Text_suits_des")
    Text_suits_des:setString(g_getStrById(self.title[self.attData.Type])..g_getStrById(2776))
    local ListView_suits = g_seekWidgetByName(item3,"ListView_suits")
    for i,v in ipairs(suitsAtt) do
        local item
        if v[2] == 1 then
            item = self.Panel_suits_att_1:clone()
        else
            item = self.Panel_suits_att_2:clone()
        end
        item.data = v
        item.index = i
        self:updateSuttAtt(item)
        ListView_suits:addChild(item)
        if v[2] == 2 then
            local item4 = self.nodes.Panel_skill_1:clone()
            self:drawSuitSkill(v,item4,i)
            ListView_suits:addChild(item4)
        end
    end
    print("]]]]]]]]]]]]")
    -- g_createListViewItem(self,ListView_suits,1,suttAtt,self.Panel_suits_att_1,handler(self,self.updateSuttAtt),#suttAtt,nil,nil,nil,nil)
    item3:setAnchorPoint(0, 1)
    
    local Panel_basic_attHieght = self.nodes.Panel_suits_att_1:getContentSize().height
    ListView_suits:setContentSize(ListView_suits:getContentSize().width,Panel_basic_attHieght*#suitsAtt + self.nodes.Panel_skill_1:getContentSize().height*#skills)
    item3:setContentSize(item3:getContentSize().width,ListView_suits:getContentSize().height + Text_suits_have:getContentSize().height )
    Text_suits_have:setPositionY(Text_suits_have:getContentSize().height/2+ListView_suits:getContentSize().height)
    Text_suits_des:setPositionY(Text_suits_have:getContentSize().height/2+ListView_suits:getContentSize().height)
    ListView_suits:setPositionY(ListView_suits:getContentSize().height)
    self.ListView_2:addChild(item3)

    -- for i,v in ipairs(skills) do
       
    -- end

    local item6 = self.nodes.Panel_describe:clone()
    local Text_describe = g_seekWidgetByName(item6,"Text_describe")
    Text_describe:getVirtualRenderer():setMaxLineWidth(Text_describe:getContentSize().width)
    Text_describe:ignoreContentAdaptWithSize(true)
    Text_describe:setString(self.localData.s_Describe)
    item6:setContentSize(item6:getContentSize().width,Text_describe:getContentSize().height+5   ) 
    Text_describe:setPositionY(Text_describe:getContentSize().height + (item6:getContentSize().height - Text_describe:getContentSize().height)/2)
    
    self.ListView_2:addChild(item6)
    
    local item5
    local canTurn = g_tab("TAB_TreasureRule",1,"ExchangeGrade")
    local canWash = g_tab("TAB_TreasureRule",1,"WashGrade")
    
    if sunData and not g_isFinishByIndex(sunData.Treasure,g_tab("TAB_Treasure", self.configid, 'Position')) then
        item5 = self.nodes.Panel_reson:clone()
        self.ListView_2:pushBackCustomItem(item5)
    else 
        if self.data.scheme then
            item5 = self.Panel_two_button:clone()
        elseif self.attData.Grade >= canTurn then
            item5 = self.Panel_five_button:clone()
        else
            item5 = self.Panel_four_button:clone()
        end
        if self._args.uiFrom and self._args.uiFrom == "no" then
        else
            self.ListView_2:addChild(item5)
        end

        self.Button_sell = g_seekWidgetByName(item5,"Button_sell",handler(self,self.sell))
        --卸下
        self.Button_off_1 = g_seekWidgetByName(item5,"Button_off",handler(self,self.off))
    --  self.Button_off_2 = g_seekWidgetByName(item5,"Button_off",handler(self,self.off))
        --洗练
        self.Button_wash_1 = g_seekWidgetByName(item5,"Button_wash",handler(self,self.wash))
        self.Text_wash = g_seekWidgetByName(item5,"Text_wash")
    --  self.Button_wash_2 = g_seekWidgetByName(item5,"Button_wash",handler(self,self.wash))
        --更换
        self.Button_change_1 = g_seekWidgetByName(item5,"Button_change",handler(self,self.change))
    --  self.Button_change_2 = g_seekWidgetByName(item5,"Button_change",handler(self,self.change))
        --合成
        self.Button_add_1 = g_seekWidgetByName(item5,"Button_add",handler(self,self.add))
    --  self.Button_add_2 = g_seekWidgetByName(item5,"Button_add",handler(self,self.add))
        --穿戴
        self.Button_dress_1 = g_seekWidgetByName(item5,"Button_dress",handler(self,self.dress))
        --转化
        self.Button_turn = g_seekWidgetByName(item5,"Button_turn",handler(self,self.turn))


          --出售
      
        if canWash >self.attData.Grade then
            g_gray(self.Button_wash_1)
            self.Text_wash:setString(g_getStrById(2731))
        end
        --  self.Button_dress_2 = g_seekWidgetByName(item5,"Button_dress",handler(self,self.dress))
        if not self.data.data and not self.data.data.heroid or self.data.data.heroid == 0 and not self.data.scheme  then
            g_seekWidgetByName(item5,"Button_change"):hide()
            g_seekWidgetByName(item5,"Button_dress"):show()
            
            self.Button_sell:show()
            self.Button_off_1:hide()
            --转换
        else
            g_seekWidgetByName(item5,"Button_change"):show()
            g_seekWidgetByName(item5,"Button_dress"):hide()    
            self.Button_sell:hide()
            self.Button_off_1:show()
        end
    end    

  

    self.ListView_2:setTouchEnabled(false)
    self.listChild = self.ListView_2:getChildren()

    local height = 0
    local heitab = {}
    for i, v in ipairs(self.listChild) do
        table.insert(heitab, height)
        height = height + v:getContentSize().height
    end
    self.ListView_2:setContentSize(self.ListView_2:getContentSize().width,height)
    self.Panel_tips_show:setContentSize(self.Panel_tips_show:getContentSize().width,80+height)  
    self.Image_Sure_Gg:setContentSize(self.Image_Sure_Gg:getContentSize().width,200+height)
   
    local tipsHeight = self.Panel_tips_show:getContentSize().height
   
    local tipsY = self.Panel_tips_show:getPositionY()
    
    self.Panel_tips_show:setPositionY( self.nodes.Panel_aciton:getContentSize().height/2 +self.Panel_tips_show:getContentSize().height/2  )
    self.allChild = self.Panel_tips_show:getChildren()
    for i,v in ipairs(self.allChild) do
        v:setPositionY(v:getPositionY() +self.Panel_tips_show:getPositionY() - self.initY + self.Panel_tips_show:getContentSize().height/2 - 185  )
    end
end

function UITipsTreasure:yulan(sender)
    local pos = sender:getWorldPosition()
    g_openDlgWithName("UITipsTreasureType",DlgManager._tips,{att = self.attData.u_RandomAtt,pos = pos})
end

function UITipsTreasure:updateSuttAtt(item)
    local data = item.data
   
   
    local num ,star,StarNum= self:attAll()
    if data[2] == 1 then
        local Image_att_type = g_seekWidgetByName(item,"Image_att_type_suit")
        local Text_basic_name = g_seekWidgetByName(item,"Text_suits_name")
        local Text_basic_num = g_seekWidgetByName(item,"Text_suits_num")
        local Text_suits_activate = g_seekWidgetByName(item,"Text_suits_activate")
        Text_suits_activate:setString(string.format( g_getStrById(2521),data[1], star))
        local att = g_tab("TAB_Attribute",data[3])
        if att.Percent == 1 then
            Text_basic_num:setString(data[4])
        else
            Text_basic_num:setString(data[4]/100 .."%")    
        end
        Text_basic_name:setString(att.s_Describe)
        g_loadTextureByCode(Image_att_type,"res/icon/UIAttribute/attribute_"..att.Icon..".png",self)
        Text_suits_activate:setColor(g_convertColor("#5E4324"))
        Text_basic_num:setColor(g_convertColor("#5E4324"))
        Text_basic_name:setColor(g_convertColor("#5E4324"))
        if StarNum >=data[1] then
            Text_suits_activate:setColor(cc.c3b(13,163,44))
            Text_basic_num:setColor(cc.c3b(13,163,44))
            Text_basic_name:setColor(cc.c3b(13,163,44))
        end
    else
        local skillId = data[3]
        local skillData = g_tab("TAB_Skill",skillId)
        local Text_suits_name = g_seekWidgetByName(item,"Text_suits_name")
        local Text_suits_num = g_seekWidgetByName(item,"Text_suits_num")
        local Text_suits_activate = g_seekWidgetByName(item,"Text_suits_activate")
        local Image_att_type_suit_0 = g_seekWidgetByName(item,"Image_att_type_suit_0")
        if skillData.SmallIcon then
            g_loadTextureByCode(Image_att_type_suit_0,"res/icon/UIAttribute/attribute_"..skillData.SmallIcon..".png",self)
        end

        Text_suits_activate:setString(string.format( g_getStrById(2521),data[1], star))
        Text_suits_name:setString(g_getStrById(2777))
        Text_suits_num:setString("["..skillData.s_Name.."]")
        g_setLabelScale(Text_suits_num)
        Text_suits_activate:setColor(g_convertColor("#5E4324"))
        Text_suits_name:setColor(g_convertColor("#5E4324"))
        Text_suits_num:setColor(g_convertColor("#5E4324"))
        -- Text_basic_num:setColor(g_convertColor("#5E4324")) 
        if StarNum >=data[1] then
            Text_suits_activate:setColor(cc.c3b(13,163,44))
            Text_suits_name:setColor(cc.c3b(13,163,44))
            Text_suits_num:setColor(cc.c3b(13,163,44))
        end
    end
    
end

function UITipsTreasure:drawSuitAtt(data,node)
    
end
function UITipsTreasure:drawSuitSkill(data,node,lv)
    local skillId = data[3]
    local skillData = g_tab("TAB_Skill",skillId)
    local ListView_text = g_seekWidgetByName(node,"ListView_text")
    local skill = Skill:create({skillId = skillId,isHide = true,lock = false })
    -- skill:setScale(0.8)
    local Panel_skill = g_seekWidgetByName(node,"Panel_skill")
    Panel_skill:addChild(skill)
    local Panel_7 = g_seekWidgetByName(node,"Panel_7"):hide()
    local text_Panel = Panel_7:clone()
    text_Panel:show()
    local text = g_seekWidgetByName(text_Panel,"Text_explain")
    text:show()
    text:setString(skillData.s_Describe)
    text:getVirtualRenderer():setMaxLineWidth(text:getContentSize().width)
    text:ignoreContentAdaptWithSize(true)
    text_Panel:setContentSize(text_Panel:getContentSize().width,text:getContentSize().height+5   ) 
    ListView_text:pushBackCustomItem(text_Panel)
    if text_Panel:getContentSize().height <= ListView_text:getContentSize().height then
        ListView_text:setTouchEnabled(false)
    end
end
function UITipsTreasure:updateItemAtt(item)
    local data = item.data
    local Image_att_type = g_seekWidgetByName(item,"Image_att_type")
    local Text_basic_name = g_seekWidgetByName(item,"Text_basic_name")
    local Text_basic_num = g_seekWidgetByName(item,"Text_basic_num")
    local att = g_tab("TAB_Attribute",data[1])
    if att.Percent == 1 then
        Text_basic_num:setString(data[2])
    else
        Text_basic_num:setString(data[2]/100 .."%")    
    end
    Text_basic_name:setString(att.s_Describe)
    Text_basic_num:setColor(g_convertColor("#5E4324"))
    Text_basic_name:setColor(g_convertColor("#5E4324"))  
    g_loadTextureByCode(Image_att_type,"res/icon/UIAttribute/attribute_"..att.Icon..".png",self)
end

function UITipsTreasure:updateItemAttRandom(item)
    local data = item.data
    local Image_att_type = g_seekWidgetByName(item,"Image_att_type")
    local Text_basic_name = g_seekWidgetByName(item,"Text_basic_name")
    local Text_basic_num = g_seekWidgetByName(item,"Text_basic_num")

    local func = function(data)
        local data = data

        
        local radomAtt = {}
        -- for i,v in pairs(g_tabSrc("TAB_TreasureRandomAtt")) do
        --     print(v.id)
        --     if v.id ==data[1] then
        --         radomAtt = v
        --         break
        --     end
        -- end

        radomAtt = g_tab("TAB_TreasureRandomAtt",data[1])

        if not radomAtt or next(radomAtt) == 0 then

            return 
        end
        local id = radomAtt.AttType
        local isShowRe = false
        if self.sunData and not g_isFinishByIndex(self.sunData.Treasure,item.index) then
            id = ResonanceCache.getChildAtt(self.heroData.id,radomAtt.AttType)
            if id ~= radomAtt.AttType then
                isShowRe = true
            end    
        end 
        local att = g_tab("TAB_Attribute",id)
        
        -- local value = radomAtt.
        local value = (data[2] - radomAtt.AttMin)/(radomAtt.AttMax - radomAtt.AttMin)*10000
        if value <radomAtt.u_AttColor[1] then
            -- Text_basic_name:setColor(g_convertColor("#1a62d8"))
            Text_basic_num:setColor(g_convertColor("#1a62d8"))
        elseif value >=radomAtt.u_AttColor[1] and value <= radomAtt.u_AttColor[2] then
            -- Text_basic_name:setColor(g_convertColor("#BE69FF"))
            Text_basic_num:setColor(g_convertColor("#BE69FF"))
        elseif value > radomAtt.u_AttColor[2] then
            -- Text_basic_name:setColor(g_convertColor("#F69D1E"))
            Text_basic_num:setColor(g_convertColor("#F69D1E"))
        end
        local max = ""
        if data[2] == radomAtt.AttMax then
            max = " (MAX)"
        end
        if att.Percent == 1 then
            Text_basic_num:setString(data[2]..max)
        else
            Text_basic_num:setString(data[2]/100 .."%"..max)    
        end
        Text_basic_num:setPositionX(Text_basic_num:getPositionX() + 20)
        if isShowRe then
            Text_basic_name:setString(att.s_Describe..g_getStrById(4230))
            -- 
        else    
            Text_basic_name:setString(att.s_Describe)
        end    
        g_loadTextureByCode(Image_att_type,"res/icon/UIAttribute/attribute_"..att.Icon..".png",self)
    end
    -- Text_basic_num:setColor(g_convertColor("#5E4324"))
    Text_basic_name:setColor(g_convertColor("#5E4324")) 
    if self.attData.Grade == 1 then
        Text_basic_num:hide()
        Image_att_type:hide()
        if item.index == 1 then
            
            Text_basic_name:setString(g_getStrById(2738))
            Text_basic_name:setPositionX(Text_basic_name:getPositionX() - Image_att_type:getContentSize().width)
        else
            Text_basic_name:setString(g_getStrById(2739))  
            Text_basic_name:setPositionX(Text_basic_name:getPositionX() - Image_att_type:getContentSize().width)  
        end
    elseif  self.attData.Grade == 2 then
        if item.index == 2 then
            Text_basic_num:hide()
            Image_att_type:hide()
            Text_basic_name:setString(g_getStrById(2739))  
            Text_basic_name:setPositionX(Text_basic_name:getPositionX() - Image_att_type:getContentSize().width)
        elseif item.index == 1 then
            if not data[1] and not data.id then
                Text_basic_num:hide()
                -- Image_att_type:hide()
                g_loadTextureByCode(Image_att_type,"res/icon/UIAttribute/attribute_".. 0 ..".png",self)
                Text_basic_name:setString(g_getStrById(2740)) 
                -- Text_basic_name:setPositionX(Text_basic_name:getPositionX() - Image_att_type:getContentSize().width)
            else
                local d = {}
                d[1] = data.id
                d[2] = data.value
                func(d)      
            end
        end 
    elseif   self.attData.Grade == 3 then
       
        if  not data[1] and not data.id then
            Text_basic_num:hide()
            -- Image_att_type:hide()
            g_loadTextureByCode(Image_att_type,"res/icon/UIAttribute/attribute_".. 0 ..".png",self)
            Text_basic_name:setString(g_getStrById(2740)) 
            -- Text_basic_name:setPositionX(Text_basic_name:getPositionX() - Image_att_type:getContentSize().width)  
        else
            -- if data.id then
                local d = {}
                d[1] = data.id
                d[2] = data.value
            -- end
            func(d)     
        end
    end
    if FAXINGNAME == "obt" then
        g_setLabelScale(Text_basic_name)
    end
    
    
end

function UITipsTreasure:attAll()
    
    local num = 1
    local StarNum = 1
    local Star = self.attData.Star
    if not self.heroData then
        return 0 ,Star,0
    end
    local allStar = {}
    for i,v in ipairs(self.heroData.treasure_hole) do
        if v ~= self.data.data.id and v > 0 then
            local item = ItemCache.getItemInfo(v)
            if self._args.item then
                for k,p in ipairs(self._args.item) do
                    if p.id == v then
                        item = p
                        break
                    end
                end
            end
            local configid = item.configid
            local attData = g_tab("TAB_Treasure",configid)
            table.insert( allStar, attData.Star )
        end
    end
    table.sort( allStar, function ( a,b )
        return a > b
    end )
    -- if Star == allStar[1] then
    -- else
        
    -- end
    for i,v in ipairs(self.heroData.treasure_hole) do
        if v ~= self.data.data.id and v > 0 then
            local item = ItemCache.getItemInfo(v)
            if self._args.item then
                for k,p in ipairs(self._args.item) do
                    if p.id == v then
                        item = p
                        break
                    end
                end
            end
            local configid = item.configid
            local itemData = g_tab("TAB_Item",configid)
            local attData = g_tab("TAB_Treasure",configid)
            dump(itemData)
            if attData.Type == self.attData.Type then
                num = num + 1
            end
            if Star == allStar[1] then
                if attData.Star == Star and attData.Type == self.attData.Type then
                    StarNum = StarNum + 1
                end
            elseif Star < allStar[1] then
                if  Star <= attData.Star and attData.Type == self.attData.Type then

                    StarNum = StarNum + 1
                end    
            end
           
        end
       
    end
    return num ,Star,StarNum
end

function UITipsTreasure:onMessage( msgId,reader )
    if msgId == msg_pb.MSGID_TREASURE_SELL_RESP then  
        printLog(reader)

        if reader.returncode == 0 then
            g_award(reader)
            self:close()
        end  
    end    
end

return UITipsTreasure