local UITipsEquip = class("UITipsEquip",UIBase)

function UITipsEquip:onInit()
    self.csbPath = "res/ccs/UITipsEquip.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.configid = self._args.configid
    self.hero = self._args.hero
    self.score = self._args.score
    self.sunData = nil
    if self.hero then
        self.equip = self.hero.heroData.equip_hole[self.hero.equipIndex]
        self.hero.configid = self.configid
        self.sunData = ResonanceCache.isSunHero( self.hero.heroData.id)
    end
    self.quality = {
        77,78,79,80,81
    }
    
    -- self.configid = 1400101
    self.equipData = g_tab("TAB_Item",self.configid)
    self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
    self.Text_equip_name = g_seekWidgetByName(self._root,"Text_equip_name")
    self.Text_type_show = g_seekWidgetByName(self._root,"Text_type_show")
    self.Text_score = g_seekWidgetByName(self._root,"Text_score")
    self.Panel_basic = g_seekWidgetByName(self._root,"Panel_basic")
    self.ListView_suits = g_seekWidgetByName(self._root,"ListView_suits")
    self.Text_account = g_seekWidgetByName(self._root,"Text_account")
    self.Panel_put_btn = g_seekWidgetByName(self._root,"Panel_put_btn")
    self.Panel_change_btn = g_seekWidgetByName(self._root,"Panel_change_btn")
    self.Panel_basic_att = g_seekWidgetByName(self._root,"Panel_basic_att")
    self.Panel_suits_att = g_seekWidgetByName(self._root,"Panel_suits_att")
    self.ListView_2 = g_seekWidgetByName(self._root,"ListView_2")
    self.Image_Sure_Gg = g_seekWidgetByName(self._root,"Image_Sure_Gg")
    self.Panel_suits = g_seekWidgetByName(self._root,"Panel_suits")
    self.Panel_tips_show = g_seekWidgetByName(self._root,"Panel_tips_show")
    self.Image_show_pes = g_seekWidgetByName(self._root,"Image_show_pes")
    self.Panel_soul = g_seekWidgetByName(self._root,"Panel_soul")

    self.initHeight = self.Panel_tips_show:getContentSize().height
    self.initY = self.Panel_tips_show:getPositionY()

    self:DrawUI()
end

function UITipsEquip:DrawUI()
    local data ={}
    data.configid =  self.configid
    data.count = 0
    data.star = g_tab("TAB_Item",self.configid,"Star")
    local nitem = G_ItemAll:icon({configid = data.configid,netData = data})
    if self.hero and self.hero.heroData and self.hero.heroData.soul_hole then
         if  self.hero.heroData.soul_hole[self.hero.equipIndex] and self.hero.heroData.soul_hole[self.hero.equipIndex] >0 and g_tab("TAB_Item",self.configid,"Quality") >= 5 then
            local itemData = g_tab("TAB_Item",self.hero.configid)
            local costdata = {}
            for k,p in ipairs(g_tabSrc("TAB_ForgeLevel")) do
                if self.hero.equipIndex == p.Position    then
                    if  p.EffQuality < itemData.Quality then
                        table.insert( costdata, p)
                    end 
                    
                    if  p.EffQuality == itemData.Quality and p.EffStar <= itemData.Star then
                        table.insert( costdata, p)
                    end 
                    
                end
            end
            if #costdata ~=0 and costdata[#costdata].Level ~= 0 then
                for k,p in ipairs(costdata) do
                    if self.hero.heroData.soul_hole[self.hero.equipIndex] >= p.Level then
                        local Image_soul_bg = g_seekWidgetByName(nitem,"Image_soul_bg"):show()
                        local Text_soul_lv = g_seekWidgetByName(nitem,"Text_soul_lv")
                        Text_soul_lv:setString(string.format( g_getStrById(1319),p.Level))
                        -- break
                    end
                end
                
            end
        end

        -- local Image_soul_bg = g_seekWidgetByName(nitem,"Image_soul_bg"):show()
        -- local Text_soul_lv = g_seekWidgetByName(nitem,"Text_soul_lv")
        -- Text_soul_lv:setString(string.format( g_getStrById(1319),self.hero.heroData.soul_hole[self.hero.equipIndex]))
    end    
    g_seekWidgetByName(nitem,"Text_num"):hide()
    self.Panel_item:addChild(nitem)

    self.Text_equip_name:setString(self.equipData.s_Name)
    self.Text_equip_name:setColor(g_convertColor(g_tab("TAB_Color",self.equipData.Quality+1,"s_Color")))
    self.Text_type_show:setString(self.equipData.s_TypeDesc)
    self.Text_score:setString(g_getEquipScore(self.configid))
    if g_getEquipScore(self.configid) == 0 then
        self.Text_score:hide()
    end
    g_loadTextureByCode(self.Image_show_pes,"res/icon/TipsQuality/tipsquality_"..(g_tab("TAB_Item",self.configid,"Quality") + 1)..".png",self)
    if not self.hero then
        -- g_seekWidgetByName(self._root,"Image_1"):hide()
        -- self.Text_score:hide()
        -- g_seekWidgetByName(self._root,"Text_equip_score"):hide()
    end

   self:DrawList()
    -- g_createListViewItem(self,self.ListView_suits,2,attData,self.Panel_suits_att,handler(self,self.updateItemSuit),#attData,nil,nil,nil,nil)

end

function UITipsEquip:DrawList()
    local attData = self.equipData.u_AttributeID
    self.parentLayer = ccui.Layout:create()
    self.height = 0
    local item1 = self.Panel_basic:clone()
    local ListView_basic = g_seekWidgetByName(item1,"ListView_basic")
    if math.ceil(#attData / 2) > 1 then
        ListView_basic:setContentSize(ListView_basic:getContentSize().width,ListView_basic:getContentSize().height + self.Panel_basic_att:getContentSize().height * (math.ceil(#attData / 2) - 1) )
        -- item1:setContentSize(item1:getContentSize().width,item1:getContentSize().height + ListView_basic:getContentSize().height * (math.ceil(#attData / 2) - 1))
    end
    g_createListViewItem(self,ListView_basic,2,attData,self.Panel_basic_att,handler(self,self.updateItemAtt),#attData,nil,nil,nil,nil)
    item1:setName("item1")
    item1:setPosition(0,0)
    self.height = self.height + self.Panel_basic:getContentSize().height + self.Panel_basic_att:getContentSize().height * (math.ceil(#attData / 2) - 1)
    self.parentLayer:addChild(item1)
    -- self.ListView_2:pushBackCustomItem(item1)
    local height1 = item1:getContentSize().height
    print("item1",height1)
    local Quality = {}

    
    if (g_manager:find("UIMyHero") or  g_manager:find("UISpaceHeroMessage") or g_manager:find("UIResonanceShow")) and not g_manager:find("UIMyHeroEquip") and self.hero and  self.hero.heroData  then
        local equipConfigid = self.hero.heroData.equip_hole
        for i,v in ipairs(equipConfigid) do
            if v~= 0 and g_tab("TAB_Item",v,"Quality") >=3 then
                table.insert( Quality, g_tab("TAB_Item",v,"Quality") )
            end
        end
        if  self.equipData .Quality >=4 or  (self.equipData .Quality >=3 and self.equipData .Star >=3) then
            self:starAtt()
        end
    else
        if  self.equipData .Quality >=4 or  (self.equipData .Quality >=3 and self.equipData .Star >=3) then
             self:grayStarAtt()
        end
    end
    
    local item4 = self.Panel_soul:clone()
    -- if true then
    --     return 
    -- end
    if self.hero and self.hero.heroData.soul_hole and self.hero.heroData.soul_hole[self.hero.equipIndex]  and self.hero.heroData.soul_hole[self.hero.equipIndex] > 0 and g_tab("TAB_Item",self.configid,"Quality") >= 5 then
        local Text_lv = g_seekWidgetByName(item4,"Text_lv")
        local Panel_lock = g_seekWidgetByName(item4,'Panel_lock')
        local Button_preview = g_seekWidgetByName(item4,"Button_preview",handler(self,self.openSoulTips))
        -- local Text_entry = g_seekWidgetByName(item4,"Text_entry")
        local Panel_skill = g_seekWidgetByName(item4,"Panel_skill")

        local skill = g_tab("TAB_Hero",self.hero.heroData.configid,"u_SkillID")[self.hero.equipIndex]
       
        local costdata2 = nil
        for i,v in ipairs(g_tabSrc("TAB_ForgeLevel")) do
            if self.hero.equipIndex == v.Position and v.Level == self.hero.heroData.soul_hole[self.hero.equipIndex] then
                costdata2 = v
                break
            end
        end
        local data = {}
        for i,v in ipairs(g_tabSrc("TAB_Skill")) do
            if v.GroupID == skill then
                table.insert( data,v )
            end
        end
        local Panel_lock = g_seekWidgetByName(item4,"Panel_lock")
        local Text_entry_1 = g_seekWidgetByName(item4,"Text_entry_1") 
        
        

        local itemData = g_tab("TAB_Item",self.hero.configid)
        local costdata = {}
        for k,p in ipairs(g_tabSrc("TAB_ForgeLevel")) do
            if self.hero.equipIndex == p.Position    then
                if  p.EffQuality < itemData.Quality then
                    table.insert( costdata, p)
                end 
                
                if  p.EffQuality == itemData.Quality and p.EffStar <= itemData.Star then
                    table.insert( costdata, p)
                end 
                
            end
        end
        local soulLv 
        if #costdata ~=0 and costdata[#costdata].Level ~= 0 then
            for k,p in ipairs(costdata) do
                if self.hero.heroData.soul_hole[self.hero.equipIndex] >= p.Level then
                    Text_lv:setString(string.format( g_getStrById(1319),p.Level))
                    soulLv = p.Level
                end
            end
            
        end
        if   g_tab("TAB_Item",self.configid,"Star") < costdata2.EffStar then
            local Text_lock = g_seekWidgetByName(Panel_lock,"Text_lock")
            Text_entry_1:hide()
            local Text_entry = g_seekWidgetByName(Panel_lock,"Text_entry")
            Text_lock:setString(g_getStrById(1330))
            g_createRichLabelByCopy(Text_entry,string.format(g_getStrById(1321),data[math.max(self.hero.heroData.soul_hole[self.hero.equipIndex],1)].s_Name, self.hero.heroData.fixed_skill[self.hero.equipIndex].lv))
        else
            Text_entry_1:setString("")
            g_createRichLabelByCopy(Text_entry_1,string.format(g_getStrById(1321),data[math.max(self.hero.heroData.soul_hole[self.hero.equipIndex],1)].s_Name,self.hero.heroData.fixed_skill[self.hero.equipIndex].lv))
            Panel_lock:hide()
        end
        local nskill = Skill:create({skillId = skill,lv = math.max( self.hero.heroData.fixed_skill[self.hero.equipIndex].lv ,1)})

        Panel_skill:addChild(nskill)
        Button_preview.data = data
        -- self.ListView_2:pushBackCustomItem(item4)
    end

    local item2 = self.Text_account:clone()
    item2:setString(self.equipData.s_Describe)
    local width = g_getWigthForFont(self.equipData.s_Describe,18)
    dump(width)
    dump(#self.equipData.s_Describe)
    local widthNum = math.ceil(width/item2:getContentSize().width)
    if widthNum <=1 then
    else
        item2:setContentSize(item2:getContentSize().width,(item2:getAutoRenderSize().height )*widthNum) 
    end
    item2:setPosition(0,-self.height - 10)
    self.height = self.height + self.Text_account:getContentSize().height + 10
    self.parentLayer:addChild(item2)
    -- self.ListView_2:pushBackCustomItem(item2)

    local item3
    if not g_manager:find("UIResonanceShow") and not self.sunData and  (g_manager:find("UITipsSelect") or g_manager:find("UIReward") or g_manager:find("UISpaceHeroMessage") or g_manager:find("UIEquipRecord") or g_manager:find("UIEquip") or g_manager:find("UIChat") or g_manager:find("UICity")or g_manager:find("UIHook") or g_manager:find("UITipsItem") or g_manager:find("UIWin"))   then
        print(debug.traceback())
    elseif self.sunData then
        item3 = self.nodes.Panel_reson:clone()
        -- self.ListView_2:pushBackCustomItem(item3)
        self.height = self.height + self.nodes.Panel_reson:getContentSize().height
        item3:setPosition(0,-self.height)
        self.parentLayer:addChild(item3)
    else
        if g_manager:find("UIBag") then
            item3 = self.Panel_put_btn:clone()
            g_seekWidgetByName(item3,"Button_sell",handler(self,self.equipSell))
            g_seekWidgetByName(item3,"Button_put",handler(self,self.equipPut))
            -- self.ListView_2:pushBackCustomItem(item3)
            item3:setPosition(0,-self.height)
            self.height = self.height + self.nodes.Panel_reson:getContentSize().height
            self.parentLayer:addChild(item3)
        else
            if not self.hero or not  self.hero.heroData then
            else
                local sunData = ResonanceCache.isSunHero(self.hero.heroData.id)
               
                if sunData  then
                    item3 = self.nodes.Panel_reson:clone()
                    -- self.ListView_2:pushBackCustomItem(item3)
                    item3:setPosition(0,-self.height)
                    self.height = self.height + self.nodes.Panel_reson:getContentSize().height
                    self.parentLayer:addChild(item3)
                else 
                    item3 = self.Panel_change_btn:clone()
                    g_seekWidgetByName(item3,"Button_change",handler(self,self.equipChange))
                    g_seekWidgetByName(item3,"Button_unloads",handler(self,self.equipUnloads))
                    if g_manager:find("UIMyHeroEquip") then
                    else
                        -- self.ListView_2:pushBackCustomItem(item3)
                        self.height = self.height + self.nodes.Panel_reson:getContentSize().height
                        item3:setPosition(0,-self.height)
                        self.parentLayer:addChild(item3)
                    end
                end
               
            end
            
            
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
    -- self.ListView_2:setContentSize(self.ListView_2:getContentSize().width,height)
    -- self.ListView_2:setPositionY()
    self.Panel_tips_show:setContentSize(self.Panel_tips_show:getContentSize().width,200+self.ListView_2:getContentSize().height)
    -- self.Image_Sure_Gg:setContentSize(self.Image_Sure_Gg:getContentSize().width,200+self.ListView_2:getContentSize().height)
    self.Image_Sure_Gg:setContentSize(self.Image_Sure_Gg:getContentSize().width,self.height + self.Image_show_pes:getContentSize().height)
    self.ListView_2:pushBackCustomItem(self.parentLayer)
    -- for i,v in ipairs(self.listChild) do
    --     -- v:setPosition(0, 0)
    --     if i == 1 then
            
    --             v:setPosition(0, height - heitab[i])
    --     else
    --         v:setPosition(0, height - heitab[i])
    --     end
    --     -- dump(height - heitab[i])
    -- end
    local tipsHeight = self.Panel_tips_show:getContentSize().height
    self.Panel_tips_show:setPositionY( self._root:getContentSize().height/2+self.Panel_tips_show:getContentSize().height/2   )
    local tipsY = self.Panel_tips_show:getPositionY()
    local moveY = 0
    if tipsHeight > self.initHeight then
        moveY = tipsHeight - self.initHeight
    else
        moveY = self.initHeight - tipsHeight 
    end
    -- if tipsY > self.initY then
    --     moveY = tipsY - self.initY
    -- else
    --     moveY = self.initY - tipsY 
    -- end

    print(moveY,tipsY,self.initY)
    self.allChild = self.Panel_tips_show:getChildren()
    for i,v in ipairs(self.allChild) do
        if self.Panel_tips_show:getContentSize().height > self._root:getContentSize().height/2 then
            v:setPositionY(v:getPositionY() + moveY)
        else
            v:setPositionY(v:getPositionY()  -moveY  )

        end
    end
end

function UITipsEquip:openSoulTips(sender)
    
    g_openDlgWithName("UIEquipSoulTip",DlgManager._border,{data = sender.data,lv = self.hero.heroData.soul_hole[self.hero.equipIndex]})
end    

function UITipsEquip:grayStarAtt()
    local itemData  = g_tab("TAB_Item",self.configid)
    local index = 0
    if self.hero and not g_manager:find("UIMyHeroEquip") then
        for i,v in ipairs(self.hero.heroData.equip_hole) do
            if v~=0 then
                local equipData = g_tab("TAB_Item",v) 
                if  equipData .Quality >=4 or  (equipData .Quality >=3 and equipData .Star >=3) then
                    index = index + 1    
                end
            end
        end
    end
    
    local color = {
        g_getStrById(79),
        g_getStrById(80),
        g_getStrById(81),
        g_getStrById(4498)
    }
    
    local attData = {}
    
    if index <= 1 then
        for i,v in ipairs(g_tabSrc("TAB_EquipSuite")) do
            if v.Quality == itemData.Quality and v.Star == itemData.Star then
                attData = v.u_Suite
            end
        end
    else
        for i,v in ipairs(g_tabSrc("TAB_EquipSuite")) do
            if v.Quality == itemData.Quality and v.Star >= itemData.Star then
                attData = v.u_Suite
            end
        end
    end
    dump(attData)
    local item4 = self.Panel_suits:clone()
    item4:setPosition(0,-self.height)
    self.height = self.height + self.Panel_suits:getContentSize().height + 10
    self.parentLayer:addChild(item4)
    local itemList = g_seekWidgetByName(item4,"ListView_suits")
    for i,v in ipairs(attData) do
        local item = self.Panel_suits_att:clone()
        local Image_att_type_suit = g_seekWidgetByName(item,"Image_att_type_suit")
        local Text_suits_name = g_seekWidgetByName(item,"Text_suits_name")
        local Text_suits_num = g_seekWidgetByName(item,"Text_suits_num")
        local Text_suits_activate = g_seekWidgetByName(item,"Text_suits_activate")
        Text_suits_activate:setString(string.format(g_getStrById(196),color[itemData.Quality-2],itemData.Star,i+1))
        local attData = g_tab("TAB_Attribute",v[2])
        dump(attData.Percent)
        Text_suits_name:setString(attData.s_Describe)
        if attData.Percent == 1 then
            Text_suits_num:setString(v[3])
        else
            Text_suits_num:setString(v[3]/100 .."%")    
        end
        g_loadTextureByCode(Image_att_type_suit,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",v[1],"Icon")..".png",self)
        -- Image_att_type_suit:loadTexture(g_tab("TAB_Attribute",v[1],"Icon")..".png",1)
        -- if i<=#itemData.Quality-1 then
        --     Text_suits_activate:setColor(cc.c3b(0,160,34))
        --     Text_suits_name:setColor(cc.c3b(0,160,34))
        --     Text_suits_num:setColor(cc.c3b(0,160,34))
        -- else
                 Text_suits_activate:setColor(cc.c3b(121,111,90))
            Text_suits_name:setColor(cc.c3b(121,111,90))
            Text_suits_num:setColor(cc.c3b(121,111,90)) 
        -- end
        itemList:addChild(item)
    end
end

function UITipsEquip:countQualityStar(dataconfig, Quality, Star)
    local num = 0
    local selfbody = false
    for i,v in ipairs(dataconfig) do
       local Item = g_tab("TAB_Item", v)
       if Item.Quality >= Quality and Item.Star >= Star then
            num = num + 1
       end
       if Item.Quality == Quality and Item.Star == Star then
            selfbody = true
       end
    end
    return num, selfbody
end

function UITipsEquip:starAtt()
    local localHeroData = g_tab("TAB_Hero",self.hero.heroData.configid)
    local equipConfigid = self.hero.heroData.equip_hole
    local star = {}
    local item4 = self.Panel_suits:clone()
    
    local itemList = g_seekWidgetByName(item4,"ListView_suits")
    local data = g_tabSrc("TAB_EquipSuite")
    local dataconfig = {}
    local star = {}
    local starnum = {}
    local Quality = {}
    local Qualitynum = {}
    for i,v in ipairs(equipConfigid) do
        if v~= 0 and g_tab("TAB_Item",v,"Quality") >=3 then
            table.insert(dataconfig, v)
        end
    end
    local attData = {}
    for i,v in ipairs(equipConfigid) do
        if v~= 0  then
            if g_tab("TAB_Item",v,"Quality") >=4 or  (g_tab("TAB_Item",v,"Quality") >=3 and g_tab("TAB_Item",v,"Star") >=3)  then
                local data = {}
                data.Quality = g_tab("TAB_Item",v,"Quality")
                data.Star = g_tab("TAB_Item",v,"Star")
                table.insert(attData, data)
            end
           
        end
    end
    -- for i,Suitet in ipairs(data) do
    --     if #attData < 3 then
    --         local Num, Selfbody = self:countQualityStar(dataconfig, Suitet.Quality, Suitet.Star)
    --         -- print(Num, Selfbody)
    --         if Selfbody then
    --             for j,Sut in ipairs(Suitet.u_Suite) do
    --                 if Num >= Suitet.u_Suite[#Suitet.u_Suite - j + 1][1]  then
    --                     table.insert(attData, {Suitet = Suitet.u_Suite[#Suitet.u_Suite - j + 1], Quality = Suitet.Quality, Star= Suitet.Star})
    --                     break
    --                 end
    --             end
    --         end
    --     else
    --         break
    --     end
    -- end
    table.sort( attData,function(a,b)
        return g_sort_table_max(a,b,{"Quality","Star"})
    end )
    local color = {
        g_getStrById(79),
        g_getStrById(80),
        g_getStrById(81),
        g_getStrById(4498)
    }
    dump(attData)
    -- if #attData == 1 then
    --     self:grayStarAtt()    
    -- else
        for i=1,3 do
            local item = self.Panel_suits_att:clone()
            local Image_att_type_suit = g_seekWidgetByName(item,"Image_att_type_suit")
            local Text_suits_name = g_seekWidgetByName(item,"Text_suits_name")
            local Text_suits_num = g_seekWidgetByName(item,"Text_suits_num")
            local Text_suits_activate = g_seekWidgetByName(item,"Text_suits_activate")
           
            if i<= #attData-1  then
                local equipsAtt = self:getEquipsAtt(attData[i+1])
                Text_suits_activate:setString(string.format(g_getStrById(196),color[attData[i+1].Quality-2],attData[i+1].Star,equipsAtt[i][1]))
                
                local att = g_tab("TAB_Attribute",equipsAtt[i][2])
                Text_suits_name:setString(att.s_Describe)
                if att.Percent == 1 then
                    Text_suits_num:setString(equipsAtt[i][3])
                else
                    Text_suits_num:setString(equipsAtt[i][3]/100 .."%")    
                end
                g_loadTextureByCode(Image_att_type_suit,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",equipsAtt[i][2],"Icon")..".png",self)
                
                Text_suits_activate:setColor(cc.c3b(0,160,34))
                Text_suits_name:setColor(cc.c3b(0,160,34))
                Text_suits_num:setColor(cc.c3b(0,160,34))
                
            else
                local equipsAtt = self:getEquipsAtt({Quality = g_tab("TAB_Item",self.configid,"Quality"),Star = g_tab("TAB_Item",self.configid,"Star")})
                dump(equipsAtt)
                if equipsAtt then
                    Text_suits_activate:setString(string.format(g_getStrById(196),color[g_tab("TAB_Item",self.configid,"Quality") - 2],g_tab("TAB_Item",self.configid,"Star"),equipsAtt[i][1]))
                    local att = g_tab("TAB_Attribute",equipsAtt[i][2])
                    Text_suits_name:setString(att.s_Describe)
                    if att.Percent == 1 then
                        Text_suits_num:setString(equipsAtt[i][3])
                    else
                        Text_suits_num:setString(equipsAtt[i][3]/100 .."%")    
                    end
                    g_loadTextureByCode(Image_att_type_suit,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",equipsAtt[i][2],"Icon")..".png",self)
                    
                    Text_suits_activate:setColor(cc.c3b(121,111,90))
                    Text_suits_name:setColor(cc.c3b(121,111,90))
                    Text_suits_num:setColor(cc.c3b(121,111,90))  
                end
                  
            end
            itemList:addChild(item)
        end
        -- self.ListView_2:addChild(item4)
        item4:setPosition(0,-self.height)
        self.height = self.height + item4:getContentSize().height
        self.parentLayer:addChild(item4)
    -- end
    
    -- dump(Quality)
    -- for i,v in ipairs(attData) do
    --     local item = self.Panel_suits_att:clone()
    --     local Image_att_type_suit = g_seekWidgetByName(item,"Image_att_type_suit")
    --     local Text_suits_name = g_seekWidgetByName(item,"Text_suits_name")
    --     local Text_suits_num = g_seekWidgetByName(item,"Text_suits_num")
    --     local Text_suits_activate = g_seekWidgetByName(item,"Text_suits_activate")
    --     Text_suits_activate:setString(string.format(g_getStrById(196),g_getStrById(76 + v.Quality),v.Star,v.Suitet[1]))
    --     local attData = g_tab("TAB_Attribute",v.Suitet[2])
    --     Text_suits_name:setString(attData.s_Describe)
    --     if attData.Percent == 1 then
    --         Text_suits_num:setString(v.Suitet[3])
    --     else
    --         Text_suits_num:setString(v.Suitet[3]/100 .."%")    
    --     end
    --     g_loadTextureByCode(Image_att_type_suit,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",v.Suitet[2],"Icon")..".png")
    --     -- Image_att_type_suit:loadTexture(g_tab("TAB_Attribute",v[1],"Icon")..".png",1)
    --     -- if i<=#Quality-1 then
    --         Text_suits_activate:setColor(cc.c3b(0,160,34))
    --         Text_suits_name:setColor(cc.c3b(0,160,34))
    --         Text_suits_num:setColor(cc.c3b(0,160,34))
    --     -- else
    --     --     Text_suits_activate:setColor(cc.c3b(121,111,90))
    --     --     Text_suits_name:setColor(cc.c3b(121,111,90))
    --     --     Text_suits_num:setColor(cc.c3b(121,111,90))     
    --     -- end
    --     itemList:addChild(item)
    -- end
    
    
    
end

function UITipsEquip:getEquipsAtt(data)
    for i,v in ipairs(g_tabSrc("TAB_EquipSuite")) do
        if v.Quality == data.Quality and v.Star == data.Star then
            return  v.u_Suite
        end
    end
end

function UITipsEquip:updateItemAtt(item)
    local data = item.data
    local Image_att_type = g_seekWidgetByName(item,"Image_att_type")
    local Text_basic_name = g_seekWidgetByName(item,"Text_basic_name")
    local Text_basic_num = g_seekWidgetByName(item,"Text_basic_num"):hide()
    local att = g_tab("TAB_Attribute",data[1])
    local str = ""
    if att.Percent == 1 then
        -- Text_basic_num:setString(data[2])
        str = data[2]
    else
        -- Text_basic_num:setString(data[2]/100 .."%")    
        str = data[2]/100 .."%"
    end
    -- dump(att.s_Describe)
    Text_basic_name:setString(att.s_Describe.."  "..str)
    g_loadTextureByCode(Image_att_type,"res/icon/UIAttribute/attribute_"..att.Icon..".png",self)
end


function UITipsEquip:equipChange()
    -- body
    dump(self.hero.equipIndex)
    dump(self.hero.heroData)
    g_openDlgWithName("UIMyHeroEquip",nil,{configid = self.configid, equipIndex =self.hero.equipIndex ,heroData = self.hero.heroData})
    self:close()
end

function UITipsEquip:equipUnloads()
    local reader = hero_pb.MSG_HERO_DETTACH_EQUIPMENT_REQ()
    reader.heroid = self.hero.heroData.id
    print( reader.heroid)
    reader.index = self.hero.equipIndex
    NetWorkManager.sendMsg(msg_pb.MSGID_HERO_DETTACH_EQUIPMENT_REQ,reader)
    self:close()
end

function UITipsEquip:equipSell()
    -- body
    g_openDlgWithName("UITipsSell",DlgManager._border,{self.configid,self._args})
    self:close()
end

function UITipsEquip:equipPut()
    self:close()
    g_openDlgWithName("UIMyHeroBag",DlgManager._ui)
    if g_manager:find("UIBag") then
        g_closeDlgWithName("UIBag")
    end
end
return UITipsEquip