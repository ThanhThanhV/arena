local UITipsCard = class("UITipsCard",UIBase)

function UITipsCard:onInit( ... )
    self.csbPath = "res/ccs/UITipsCard.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.data = self._args.data
    dump(self.data)
    self.totemData = g_tab("TAB_Totem",self.data.configid)
    self.levelAtt = {}
    for i,v in ipairs(g_tabSrc("TAB_TotemLevel")) do
        if v.Type == self.data.configid and v.Level == self.data.lv then
            self.levelAtt = v
        end
    end
    self.gradeAtt = {}
    self.gradeData = {}
    for i,v in ipairs(g_tabSrc("TAB_TotemGrade")) do
        if v.Type == self.data.configid then
            table.insert( self.gradeAtt,v )
        end
        if v.Type == self.data.configid and v.Grade == self.data.grade then
            self.gradeData = v
        end
    end
    self.configid = self.totemData.Icon
    self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
    self.Text_card_name = g_seekWidgetByName(self._root,"Text_card_name")
    self.Text_show_1 = g_seekWidgetByName(self._root,"Text_show_1")
    self.Text_show_3 = g_seekWidgetByName(self._root,"Text_show_3")
    self.Text_show_2 = g_seekWidgetByName(self._root,"Text_show_2")
    self.ListView_2 = g_seekWidgetByName(self._root,"ListView_2")
    self.Panel_basic = g_seekWidgetByName(self._root,"Panel_basic")
    self.Panel_basic_att = g_seekWidgetByName(self._root,"Panel_basic_att")
    self.Panel_suits_att = g_seekWidgetByName(self._root,"Panel_suits_att")
    self.Panel_suits = g_seekWidgetByName(self._root,"Panel_suits")
    self.Image_show_pes = g_seekWidgetByName(self._root,"Image_show_pes")

    self.ListView_basic = g_seekWidgetByName(self._root,"ListView_basic")
    self.ListView_suits = g_seekWidgetByName(self._root,"ListView_suits")
    self.Panel_text = g_seekWidgetByName(self._root,"Panel_text")
    self:drawUI()
end

function UITipsCard:drawUI( ... )
    local nitem = G_ItemAll:icon({configid = self.totemData.Icon,netData = self.gradeData})
    dump(self.gradeData)
    self.Panel_item:addChild(nitem)

    g_loadTextureByCode(self.Image_show_pes,"res/icon/TipsQuality/tipsquality_"..self.gradeData.Quality+1 ..".png",self)
    self.Text_show_2:setString(self.gradeAtt[self.data.grade].s_QualityName)
    self.Text_show_3:setString(string.format( g_getStrById(361),self.data.lv ))
    self.Text_show_1:setString(g_tab("TAB_Item",self.configid,"s_TypeDesc"))
    self.Text_card_name:setString(self.totemData.s_Name)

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
    -- for i,v in ipairs(self:merge(allAtt)) do
    --     local item = self.Panel_basic_att:clone()
    --     local Image_att_type_suit = g_seekWidgetByName(item,"Image_att_type")
    --     local Text_suits_name = g_seekWidgetByName(item,"Text_basic_name")
    --     local Text_suits_num = g_seekWidgetByName(item,"Text_basic_num")
    --     local attData = g_tab("TAB_Attribute",v[1])
    --     dump(attData)
    --     Text_suits_name:setString(attData.s_Describe)
    --     if attData.Percent == 1 then
    --         Text_suits_num:setString(v[2])
    --     else
    --         Text_suits_num:setString(v[2]/100 .."%")    
    --     end
    --     g_loadTextureByCode(Image_att_type_suit,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",v[1],"Icon")..".png",self)

    -- end

    -- self.ListView_basic:pushBackCustomItem(item)
    self.ListView_basic:stopAllActions()
    self.ListView_basic:removeAllChildren()
        local args = {
        parentUI = self, -- 父节点
        listView = self.ListView_basic, -- 列表
        num = 2, --每行多少列
        datas = self:merge(allAtt), --所有数据
        item = self.Panel_basic_att, -- 需要多次创建的控件
        updateFunc = handler(self,self.upDateList), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #self:merge(allAtt), --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 6 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    g_createListViewItemNew(args)

    
    for i,v in ipairs(self.gradeAtt) do
        local item = self.Panel_suits_att:clone()
        local Image_light = g_seekWidgetByName(item,"Image_light"):hide()
        local ListView_text = g_seekWidgetByName(item,"ListView_text")
        local Panel_text = g_seekWidgetByName(item,"Panel_text"):clone()
        local Text_suits_name = g_seekWidgetByName(Panel_text,"Text_suits_name")
        local Image_att_type_suit = g_seekWidgetByName(item,"Image_att_type_suit"):show()
        Text_suits_name:setString(v.s_AttDes)
        Text_suits_name:getVirtualRenderer():setMaxLineWidth(Text_suits_name:getContentSize().width)
        Text_suits_name:ignoreContentAdaptWithSize(true)
        Text_suits_name:setString(v.s_AttDes)
        Panel_text:setContentSize(Panel_text:getContentSize().width,Text_suits_name:getContentSize().height+5   ) 

        if Panel_text:getContentSize().height < ListView_text:getContentSize().height then
            ListView_text:setTouchEnabled(false)
        end
        ListView_text:pushBackCustomItem(Panel_text)
        if i <= self.data.grade then
            Image_light:show()
            Text_suits_name:setColor(g_convertColor("755D41"))
        else
            Text_suits_name:setColor(g_convertColor("898362"))  
        end
        self.ListView_suits:pushBackCustomItem(item)
    end

end

function UITipsCard:upDateList(item)
    -- local item = self.Panel_basic_att:clone()
    local Image_att_type_suit = g_seekWidgetByName(item,"Image_att_type")
    local Text_suits_name = g_seekWidgetByName(item,"Text_basic_name")
    local Text_suits_num = g_seekWidgetByName(item,"Text_basic_num"):hide()
    local attData = g_tab("TAB_Attribute",item.data[1])
    dump(attData)
    Text_suits_name:setString(attData.s_Describe)
    if attData.Percent == 1 then
        Text_suits_name:setString(attData.s_Describe.." "..item.data[2])
    else
        Text_suits_name:setString(attData.s_Describe.." "..item.data[2]/100 .."%")    
    end
    g_setLabelScale(Text_suits_name)
    g_loadTextureByCode(Image_att_type_suit,"res/icon/UIAttribute/attribute_"..g_tab("TAB_Attribute",item.data[1],"Icon")..".png",self)
end

function UITipsCard:merge( data )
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
            -- if re[2] and re[2] > v[2] then
            -- 	re[2] = v[2]
            -- else
            -- 	re[2] = re[2] or v[2]
            -- end	

        else
            table.insert(tempx,{ v[1],v[2]})
            pos = pos + 1
            temp[index] = pos
        end
    end

    return tempx
end

return UITipsCard