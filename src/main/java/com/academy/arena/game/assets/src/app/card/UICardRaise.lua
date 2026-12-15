local UICardRaise = class("UICardRaise",UIBase)

function UICardRaise:onInit( ... )
    self.csbPath = "res/ccs/UICardRaise.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.data = self._args.data
    self.heroData = self._args.heroData
    self.Panel_head_1 = g_seekWidgetByName(self._root,"Panel_head_1")
    self.Panel_card = g_seekWidgetByName(self._root,"Panel_card")
    self.Image_one = g_seekWidgetByName(self.Panel_card,"Image_1")
    self.Text_card = g_seekWidgetByName(self._root,"Text_card")
    self.Text_card_name = g_seekWidgetByName(self._root,"Text_card_name")
    self.Panel_base_attr = g_seekWidgetByName(self._root,"Panel_base_attr")
    self.Text_card_qua = g_seekWidgetByName(self._root,"Text_card_qua")
    self.Text_card_level = g_seekWidgetByName(self._root,"Text_card_level")

    self.Panel_head_2 = g_seekWidgetByName(self._root,"Panel_head_2")
    self.Panel_card_1 = g_seekWidgetByName(self._root,"Panel_card_1")
    self.Image_two_1 = g_seekWidgetByName(self.Panel_card_1,"Image_1")

    self.Text_name_1 = g_seekWidgetByName(self._root,"Text_name_1")
    self.Panel_card_2 = g_seekWidgetByName(self._root,"Panel_card_2")
    self.Image_two_2 = g_seekWidgetByName(self.Panel_card_2,"Image_1")

    self.Text_name_2 = g_seekWidgetByName(self._root,"Text_name_2")
    self.Text_data_1 = g_seekWidgetByName(self._root,"Text_data_1")
    self.Text_data_2 = g_seekWidgetByName(self._root,"Text_data_2")

    self.Image_now = g_seekWidgetByName(self._root,"Image_now")
    self.ListView_now_data = g_seekWidgetByName(self._root,"ListView_now_data")
    self.Panel_rule = g_seekWidgetByName(self._root,"Panel_rule")
    self.Panel_skill = g_seekWidgetByName(self._root,"Panel_skill")

    self.listItems = {}

    self.Image_circle = g_seekWidgetByName(self.Panel_head_1,"Image_circle")
    self.Image_circle_1 = g_seekWidgetByName(self.Panel_head_2,"Image_circle_1")
    self.Image_circle_2 = g_seekWidgetByName(self.Panel_head_2,"Image_circle_2")
    self.Button_tips = g_seekWidgetByName(self._root,"Button_tips",handler(self,self.showRule))
    
    -- for i=1,3 do
    --     local ListView = g_seekWidgetByName(self._root,"ListView_"..i)
    --     ListView.Image_rule = g_seekWidgetByName(self._root,"Image_rule_"..i)
    --     ListView.Image_will = g_seekWidgetByName(self._root,"Image_will_"..i)
    --     table.insert(  self.listItems, ListView )
    -- end

    self.Panel_no_cost = g_seekWidgetByName(self._root,"Panel_no_cost")
    self.Panel_cost = g_seekWidgetByName(self._root,"Panel_cost")

    self.ListView_rules = g_seekWidgetByName(self._root,"ListView_rules")

    self.Button_out = g_seekWidgetByName(self.Panel_no_cost,"Button_out",handler(self,self.CardDel))
    self.Button_change = g_seekWidgetByName(self.Panel_no_cost,"Button_change",handler(self,self.CardChange))
    self.Button_up = g_seekWidgetByName(self.Panel_no_cost,"Button_up",handler(self,self.CardUp))
    
    self.text_cz = g_seekWidgetByName(self.Button_up,"Text_1")
    self.Image_max = g_seekWidgetByName(self._root,"Image_max"):hide()
    
    self.Button_out_cost = g_seekWidgetByName(self.Panel_cost,"Button_out",handler(self,self.closeLevel))
    self.Button_out_cost.x = self.Button_out_cost:getPositionX()
    self.Button_change_cost = g_seekWidgetByName(self.Panel_cost,"Button_change",handler(self,self.CardRestar))
    self.Button_Grad_up = g_seekWidgetByName(self.Panel_cost,"Button_up",handler(self,self.CardGradeUp))
    self.Button_Grad_up.x = self.Button_Grad_up:getPositionX()
    self.btnName = g_seekWidgetByName(self.Button_Grad_up,"Text_1")
    self.items = {}
    for i=1,2 do
        local Image_item = g_seekWidgetByName(self.Panel_cost,"Image_item_"..i)
        Image_item.Text_num = g_seekWidgetByName(self.Panel_cost,"Text_num_"..i)
        table.insert( self.items, Image_item )
    end
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_164.png",self)

    self.Image_ji = g_seekWidgetByName(self._root,"Image_ji")
    self.Image_jie = g_seekWidgetByName(self._root,"Image_jie")
    self.Panel_no_cost:show()
    self.Panel_cost:hide()
    self.Panel_head_1:show()
    self.Panel_head_2:hide()
    self:drawUI()
    self:drawOne()

end 

function UICardRaise:showRule( ... )
    g_openDlgWithName("UIRule",nil,{86})
end

function UICardRaise:closeLevel( ... )
    self.Panel_no_cost:show()
    self.Panel_cost:hide()
    self.Panel_head_1:show()
    self.Panel_head_2:hide()
    self:drawUI()
    self:drawOne()
end

function UICardRaise:drawUI(isChnage)
    dump(self.data)
    self.totemData = g_tab("TAB_Totem",self.data.configid)
    self.levelData = {}
    self.nextLevelData = {}
    if self.data.lv <= 1 then
        self.Button_change_cost:hide()
        self.Button_out_cost:setPositionX(164)
        self.Button_Grad_up:setPositionX(395)
    else
        self.Button_change_cost:show()    
        self.Button_out_cost:setPositionX(self.Button_out_cost.x)
        self.Button_Grad_up:setPositionX(self.Button_Grad_up.x)
    end
   
    for i,v in ipairs(g_tabSrc("TAB_TotemLevel")) do
        if v.Type == self.data.configid and v.Level == self.data.lv then
            self.levelData = v
        end
        if v.Type == self.data.configid and v.Level == self.data.lv + 1 then
            self.nextLevelData = v
        end
    end
    self.gradeData = {}
    self.nextGradeData = {}

    for i,v in ipairs(g_tabSrc("TAB_TotemGrade")) do
        if v.Type == self.data.configid and v.Grade == self.data.grade then
            self.gradeData = v
        end
        if v.Type == self.data.configid and v.Grade == self.data.grade + 1 then
            self.nextGradeData = v
        end
    end
    self.gradeAtt = {}
    for i,v in ipairs(g_tabSrc("TAB_TotemGrade")) do
        if v.Type == self.data.configid  then
            table.insert( self.gradeAtt, v )
        end
    end
    if self.data.lv  == self.gradeData.MaxLevel then
        self.text_cz:setString(g_getStrById(3110))
    else
        self.text_cz:setString(g_getStrById(132))
    end
    self:remReddot(self.Button_up)
    self:remReddot(self.Button_Grad_up)
    self:addReddot(self.__cname,self.Button_up,-6,-6,HeroCache.checkTotemLeveUp,1,self.heroData)
    self:addReddot(self.__cname,self.Button_Grad_up,-6,-6,HeroCache.checkTotemLeveUp,1,self.heroData)
    self:showReddot()
    self.ListView_now_data:removeAllChildren()
    for i,v in ipairs(self:att()) do
        local item = self.Panel_skill:clone()
        local Image_att_type_suit = g_seekWidgetByName(item,"Image_attribute")
        local Text_suits_name = g_seekWidgetByName(item,"Text_data_head")
        local attData = g_tab("TAB_Attribute",v[1])
        local num = 0        
        if attData.Percent == 1 then
            num = v[2]
        else
            num = v[2]/100 .."%"
        end
        Text_suits_name:setString(attData.s_Describe..":"..num)

        g_loadTextureByCode(Image_att_type_suit,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",v[1],"Icon")..".png",self)

        local Panel_att_up = g_seekWidgetByName(item,"Panel_att_up")
        local Text_data_head_0 = g_seekWidgetByName(item,"Text_data_head_0")
        local func = function ()
            if not next(self.nextLevelData) then
                Panel_att_up:hide()
            else    
                local attData2 = g_tab("TAB_Attribute",self.nextLevelData.u_Attitude[i][1])
                local num = 0        
                if attData2.Percent == 1 then
                    num = self.nextLevelData.u_Attitude[i][2]
                else
                    num = self.nextLevelData.u_Attitude[i][2]/100 .."%"
                end
                Text_data_head_0:setString(attData2.s_Describe..":"..num)
            end
            
        end
        if not self.nextGradeData or not isChnage or not self.nextLevelData then
            Panel_att_up:hide()
        else
            if self.gradeData.MaxLevel == self.data.lv then
                if next(self.nextGradeData) then
                    local attData2 = g_tab("TAB_Attribute",self.nextGradeData.u_Attitude[i][1])
                    local num = 0        
                    if attData2.Percent == 1 then
                        num = self.nextGradeData.u_Attitude[i][2]
                    else
                        num = self.nextGradeData.u_Attitude[i][2]/100 .."%"
                    end
                    Text_data_head_0:setString(attData2.s_Describe..":"..num)
                else
                    func()
                end
            else
                func()
            end
        end

        self.ListView_now_data:pushBackCustomItem(item)

    end
    self.ListView_rules:removeAllChildren()
    for i,v in ipairs(self.gradeAtt) do
        local item = self.Panel_rule:clone()
        local Image_att_type_suit = g_seekWidgetByName(item,"Image_rule_1")
        local Image_rule_1 = g_seekWidgetByName(item,"Image_rule_1")
        local Image_will = g_seekWidgetByName(item,"Image_will_1"):hide()
        local ListView_text = g_seekWidgetByName(item,"ListView_1")
        local Panel_text = g_seekWidgetByName(item,"Panel_text"):clone()
        local Text_suits_name = g_seekWidgetByName(Panel_text,"Text_rule")
        local Image_light = g_seekWidgetByName(item,"Image_light"):hide()
        Text_suits_name:setString(v.s_AttDes)
        Text_suits_name:getVirtualRenderer():setMaxLineWidth(Text_suits_name:getContentSize().width)
        Text_suits_name:ignoreContentAdaptWithSize(true)
        Text_suits_name:setString(v.s_AttDes)
        Panel_text:setContentSize(Panel_text:getContentSize().width,Text_suits_name:getContentSize().height+5   ) 
        if Panel_text:getContentSize().height < ListView_text:getContentSize().height then
            ListView_text:setTouchEnabled(false)
        end
        ListView_text:removeAllChildren()
        ListView_text:pushBackCustomItem(Panel_text)
        Panel_text:setPosition(0,0)
        if not isChnage then
            if i <= self.data.grade then
                Text_suits_name:setColor(g_convertColor("755D41"))
            else
                Text_suits_name:setColor(g_convertColor("c8bd82"))  
                Image_rule_1:hide()
            end
        else
            if i <= self.data.grade then
                Text_suits_name:setColor(g_convertColor("755D41"))
            -- elseif i == self.data.grade+1 then
                -- Text_suits_name:setColor(g_convertColor("e1842a"))
            else
                Text_suits_name:setColor(g_convertColor("c8bd82"))  
                Image_rule_1:hide()
            end
           
        end
        if next(self.nextGradeData)  and self.nextGradeData.Grade == i and self.data.lv  == self.gradeData.MaxLevel then
            Image_will:show()
            Image_light:show()
            Text_suits_name:setColor(g_convertColor("e1842a"))
            Image_rule_1:show()
        end
       
        self.ListView_rules:pushBackCustomItem(item)
    end
    -- self.text_cz:setString(g_getStrById(132))
    
    
end

function UICardRaise:drawOne( )
    -- self.Panel_card:removeAllChildren()
    -- local nitem = G_ItemAll:icon({configid = g_tab("TAB_Totem",self.heroData.totemid,"Icon")})
    -- self.Panel_card:addChild(nitem)
    -- self.Text_card_name:setString(g_tab("TAB_Totem",self.heroData.totemid,"s_Name"))
    self.Text_card_qua:setString(self.gradeData.s_QualityName)
    self.Text_card_qua:setColor(g_convertColor(g_tab("TAB_Color",self.gradeData.Quality+1,"s_Color")))
    self.Text_card_level:setString(string.format( g_getStrById(361),self.data.lv ))
    self.Text_card_name:setString(self.totemData.s_Name)
    -- local nitem = G_ItemAll:icon({configid = self.totemData.Icon})
    -- self.Panel_card:addChild(nitem)  
    g_loadTextureByCode(self.Image_one,"res/icon/UICard/card_"..self.totemData.Icon..".png",self)
    self.Image_circle:loadTexture("ui_cardraise_"..self.gradeData.Quality..".png",1)
    if not next(self.nextLevelData) then
        self.text_cz:setString(g_getStrById(254))
        self:remReddot(self.Button_up)
    end
end

function UICardRaise:costUI()
    self.Panel_no_cost:hide()
    self.Panel_cost:show()
    self:drawUI(true)
    self:drawOne()
    print(self.data.lv,self.gradeData.MaxLevel,"==========")
    if self.data.lv  == self.gradeData.MaxLevel then
        self:drawGradeUI()
    elseif next(self.nextLevelData) then
        self:drawLevelUI()
    end
    dump(self.nextLevelData)
    self.Image_max:hide()
    if not next(self.nextLevelData) then
        self.Panel_no_cost:show()
        self.Panel_cost:hide()
        self.Panel_head_1:show()
        self.Panel_head_2:hide()

        self.Image_max:show()
        self.text_cz:setString(g_getStrById(254))
    end
end

function UICardRaise:att()
    local allAtt = {}
    for i,v in ipairs(g_tabSrc("TAB_TotemLevel")) do
        if v.Type == self.data.configid and v.Level <= self.data.lv then
            for k,p in ipairs(v.u_Attitude) do
                table.insert( allAtt,p )
            end
        end
    end
    for i,v in ipairs(g_tabSrc("TAB_TotemGrade")) do
        if v.Type == self.data.configid and v.Grade <= self.data.grade and next(v.u_Attitude[1]) then
            for k,p in ipairs(v.u_Attitude) do
                table.insert( allAtt,p )
            end
        end
    end

    return self:merge(allAtt)
end
function UICardRaise:merge( data )
    local function generateIndex( ty )
        assert(type(ty) == "number")
    	return ty * 1000000  
    end
    -- 合并
    local temp = {}
    local tempx = {}
    local pos = 0
    for i, v in ipairs(data) do
        local index =  v[1] 
        local p = temp[index]
        if p then
            local re = tempx[p]
            re[2] = re[2] + v[2]
        else
            table.insert(tempx,{ v[1],v[2]})
            pos = pos + 1
            temp[index] = pos
        end
    end

    return tempx
end
function UICardRaise:drawGradeUI( ... )
   
    self.Panel_head_1:hide()
    self.Panel_head_2:show()
    self.btnName:setString(g_getStrById(3110))
    if not next(self.nextGradeData) then
    else
        self.Text_data_1:setString(self.gradeData.s_QualityName)
        self.Text_data_1:setColor(g_convertColor(g_tab("TAB_Color",self.gradeData.Quality+1,"s_Color")))
        self.Text_data_2:setString(self.nextGradeData.s_QualityName)
        self.Text_data_2:setColor(g_convertColor(g_tab("TAB_Color",self.nextGradeData.Quality+1,"s_Color")))

        self.Text_name_1:setString(self.totemData.s_Name)
        self.Text_name_2:setString(self.totemData.s_Name)
        self.Image_circle_1:loadTexture("ui_cardraise_"..self.gradeData.Quality..".png",1)
        self.Image_circle_2:loadTexture("ui_cardraise_"..self.nextGradeData.Quality..".png",1)

        -- local nitem = G_ItemAll:icon({configid = self.totemData.Icon,netData = self.gradeData})
        -- local nitem2 = G_ItemAll:icon({configid = self.totemData.Icon,netData = self.nextGradeData})
        -- self.Panel_card_1:addChild(nitem)
        -- self.Panel_card_2:addChild(nitem2)
        g_loadTextureByCode(self.Image_two_1,"res/icon/UICard/card_"..self.totemData.Icon..".png",self)
        g_loadTextureByCode(self.Image_two_2,"res/icon/UICard/card_"..self.totemData.Icon..".png",self)

        self.costData = self.gradeData.u_Cost
        for i,v in ipairs(self.costData) do
            local item = g_seekWidgetByName(self._root,"Image_use_"..i)
            local Image_item = g_seekWidgetByName(item,"Image_item_"..i)
            local Text_num = g_seekWidgetByName(item,"Text_num_"..i)
    
            g_loadTextureByCode(Image_item,"res/icon/Item/item_"..g_tab("TAB_Item",v[1],"Icon")..".png",self)
            g_showItemTips(Image_item,{configid = v[1]})
            Text_num:setString(g_getBigNumString(ItemCache.getItemCount(v[1])).."/"..g_getBigNumString(v[2]))
            if v[2] > ItemCache.getItemCount(v[1]) then
                Text_num:setColor(cc.c3b(255,0,0 ))
            else
                Text_num:setColor(cc.c3b(255,255,255 ))
            end
        end
    end
end
function UICardRaise:drawLevelUI( ... )
   
    self.Panel_head_1:show()
    self.Panel_head_2:hide()
    local lvData = self.levelData
    self.btnName:setString(g_getStrById(132))
    if next(lvData) then
        self.costData = lvData.u_Cost
        for i,v in ipairs(self.costData) do
            local item = g_seekWidgetByName(self._root,"Image_use_"..i)
            local Image_item = g_seekWidgetByName(item,"Image_item_"..i)
            local Text_num = g_seekWidgetByName(item,"Text_num_"..i)

            g_loadTextureByCode(Image_item,"res/icon/Item/item_"..g_tab("TAB_Item",v[1],"Icon")..".png",self)
            g_showItemTips(Image_item,{configid = v[1]})
            Text_num:setString(g_getBigNumString(ItemCache.getItemCount(v[1])).."/"..g_getBigNumString(v[2]))
            if v[2] > ItemCache.getItemCount(v[1]) then
                Text_num:setColor(cc.c3b(255,0,0 ))
            else
                Text_num:setColor(cc.c3b(255,255,255 ))
            end
        end
    end
    

end
function UICardRaise:CardDel( ... )
    local reader = totem_pb.MSG_TOTEM_DETTACH_REQ()
    reader.configid = self.data.configid
    reader.heroid = self.heroData.id
    NetWorkManager.sendMsg(msg_pb.MSGID_TOTEM_DETTACH_REQ,reader)
end
function UICardRaise:CardOut( ... )
    -- self:close()
    local reader = totem_pb.MSG_TOTEM_DETTACH_REQ()
    reader.configid = self.data.configid
    reader.heroid = self.heroData.id
    NetWorkManager.sendMsg(msg_pb.MSGID_TOTEM_DETTACH_REQ,reader)
end
function UICardRaise:CardChange( ... )
    g_openDlgWithName("UICardSelect",DlgManager._ui,{heroData = self.heroData})
    self:close()
end
function UICardRaise:CardUp( ... )
    if next(self.nextLevelData) then
        self:costUI()
    else
        g_openDlgWithName("UICardRaiseSell",nil,{data = self.data})
    end
   
end
function UICardRaise:CardRestar( ... )
   g_openDlgWithName("UICardRaiseSell",nil,{data = self.data})
end
function UICardRaise:CardGradeUp(  )
    
    for i,v in ipairs(self.costData) do
        if v[2] > ItemCache.getItemCount(v[1]) then
            g_showItemNotEnough(v[1])
            return 
        end
    end

    if self.data.lv  == self.gradeData.MaxLevel then
        local reader = totem_pb.MSG_TOTEM_GRADE_REQ()
        reader.configid = self.data.configid
        NetWorkManager.sendMsg(msg_pb.MSGID_TOTEM_GRADE_REQ,reader)
    else
        local reader = totem_pb.MSG_TOTEM_LEVEL_REQ()
        reader.configid = self.data.configid
        NetWorkManager.sendMsg(msg_pb.MSGID_TOTEM_LEVEL_REQ,reader)
    end
    

    
end
function UICardRaise:onMessage(msgId,reader)
   if msgId == msg_pb.MSGID_TOTEM_LEVEL_RESP then    
        if reader.returncode == 0 then
            -- g_showTipsById(1659)
            self.Image_jie:hide()
            self.Image_ji:show()
            -- self._actions:play("up_action",false)
            g_openDlgWithName("UIUpSuccess",DlgManager._tips,{pic = 4})
            if self.data.configid == reader.totem.configid then
                self.data.lv = reader.totem.lv
                self.data.grade = reader.totem.grade
            end
            self:costUI()
        end
    elseif msgId == msg_pb.MSGID_TOTEM_GRADE_RESP then    
        if reader.returncode == 0 then
            -- g_showTipsById(3159)
            self.Image_jie:show()
            self.Image_ji:hide()
            -- self._actions:play("up_action",false)
            g_openDlgWithName("UIUpSuccess",DlgManager._tips,{pic = 5})
            if self.data.configid == reader.totem.configid then
                self.data.lv = reader.totem.lv
                self.data.grade = reader.totem.grade
            end
            self:costUI()
        end
    elseif msgId == msg_pb.MSGID_TOTEM_RESOLVE_RESP then
        if reader.returncode == 0 then
            if self.data.configid == reader.totem.configid then
                self.data.lv = reader.totem.lv
                self.data.grade = reader.totem.grade
            end
            self:costUI()
        end
    elseif msgId == msg_pb.MSGID_TOTEM_DETTACH_RESP then
        if reader.returncode == 0 then
           self:close()
        end
    end
end


return UICardRaise