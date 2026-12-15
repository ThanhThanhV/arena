local UIMyHeroTreasureAdd = class("UIMyHeroTreasureAdd",UIBase)

function UIMyHeroTreasureAdd:onInit( ... )
    self.csbPath = "res/ccs/UIMyHeroTreasureAdd.csb"
    self:createNode()
    self:hide()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    local reader = hero_pb.MSG_HERO_TREASURE_INFO_REQ()
    reader.heroid = self._args.data.id
    NetWorkManager.sendMsg(msg_pb.MSGID_HERO_TREASURE_INFO_REQ, reader)
end

function UIMyHeroTreasureAdd:onMessage(msgid, reader)
    if msgid == msg_pb.MSGID_HERO_TREASURE_INFO_RESP and reader.returncode == 0 then
        self.data = self._args.data
        self.att = {}
        print('属性列表')
        local baseatt = {}
        local baseid = {18, 19, 20, 21}
        local highatt = {}
        for i,v in ipairs(reader.attribute) do
            print(v)
            if g_tab('TAB_Attribute', v.id, 'Display') == 1  then
                local attr = {}
                attr.id = v.id
                attr.value = v.value
                if table.indexOf(baseid, v.id) then
                    table.insert(baseatt, attr)
                else
                    table.insert(highatt, attr)
                end
            end
        end
        table.sort(baseatt, function(a, b)
            if a.id ~= b.id then
                return a.id < b.id
            end
        end)
        table.sort(highatt, function(a, b)
            if a.id ~= b.id then
                return a.id < b.id
            end
        end)
        for i,v in ipairs(baseatt) do
            table.insert(self.att, v)
        end
        for i,v in ipairs(highatt) do
            table.insert(self.att, v)
        end
        self.skill = {}
        for i,v in ipairs(reader.skillid) do
            table.insert(self.skill, {'nil', 'nil', v})
        end
        print('绘制内容')
        dump(self.att)
        dump(self.skill)
        self.Panel_atts = g_seekWidgetByName(self._root,"Panel_atts")
        self.Panel_att = g_seekWidgetByName(self._root,"Panel_att")
        self.ListView_plan = g_seekWidgetByName(self._root,"ListView_plan")
        self.Panel_special = g_seekWidgetByName(self._root,"Panel_special")
        self.Panel_skill = g_seekWidgetByName(self._root,"Panel_skill")
        self.Panel_7 = g_seekWidgetByName(self._root,"Panel_7")
        self.Image_bg = g_seekWidgetByName(self._root,"Image_bg")
        self.initY = self.Image_bg:getPositionY()
        self.Text_17 = g_seekWidgetByName(self._root,"Text_17")
        self.Text_17:setString(string.format( g_getStrById(2765), reader.poweroff))
        self:drawUI()
        self:show()
    end
end

function UIMyHeroTreasureAdd:initdata()
    self.data = self._args.data
    self.att = {}
    self.skill = {}
    for i,v in ipairs(self.data.treasure_hole) do
        if v ~= 0 then
            local prop = ItemCache.getItemInfo(v).prop
            for _i,_v in ipairs(prop) do
                table.insert( self.att, _v )
            end
        end
    end
    
    local tzAtt = self:tt()
    dump(tzAtt)
    for i,v in ipairs(tzAtt) do
        for _i,_v in ipairs(g_tabSrc("TAB_TreasureSuitAtt")) do
            if v[1] == _v.Type and _v.Star == v[2] then
                for k,p in ipairs(_v.u_SuitAtt) do
                    if p[1] <= v[3] and p[1] ~= 4 then
                        local data = {}
                        data.id = p[3]
                        data.value = p[4]
                        table.insert(self.att  , data)
                    elseif    p[1] == 4 and v[3] == 4 then
                        table.insert(self.skill,p) 
                    end
                end
                break
            end
        end
    end
    self.att = self:mergeAtt(self.att)
    dump(self.att)
    dump(self.skill)
    self.Panel_atts = g_seekWidgetByName(self._root,"Panel_atts")
    self.Panel_att = g_seekWidgetByName(self._root,"Panel_att")
    self.ListView_plan = g_seekWidgetByName(self._root,"ListView_plan")

    self.Panel_special = g_seekWidgetByName(self._root,"Panel_special")
    self.Panel_skill = g_seekWidgetByName(self._root,"Panel_skill")
    self.Panel_7 = g_seekWidgetByName(self._root,"Panel_7")

    self.Image_bg = g_seekWidgetByName(self._root,"Image_bg")
    self.initY = self.Image_bg:getPositionY()

    self.Text_17 = g_seekWidgetByName(self._root,"Text_17")
    self:drawUI()

    self:fightAdd()
    self.Text_17:setString(string.format( g_getStrById(2765), self:fightAdd()))
end

function UIMyHeroTreasureAdd:fightAdd()
    local power = 0
    for i,v in ipairs(self.att) do --图鉴属性
        -- local _int_attr = v.id
        local radomAtt = g_tab("TAB_TreasureRandomAtt",v.id)
        local _int_attr = radomAtt.AttType
        -- local att = g_tab("TAB_Attribute",radomAtt.AttType)
        local _int_value = v.value
        -- if _int_attr == 105 then --105命中-100% 102暴击-150%
        --     _int_value = -(_int_value - 10000) * 100 / 100
        -- elseif _int_attr == 106 then
        --     _int_value = _int_value - 15000
        -- elseif _int_attr == 102 then
        --     _int_value = -_int_value * 150 / 100
        -- end
        power = power + _int_value * g_tab('TAB_Attribute', _int_attr, 'f_FightValue')
    end

    for i,v in ipairs(self.skill) do
        local skillId = v[3]
        local skillData = g_tab("TAB_Skill",skillId)
        power = power +skillData.ScoreAdd 
    end
    return math.floor(power)
end

function UIMyHeroTreasureAdd:drawUI()
    local item1 = self.Panel_att:clone()
    local ListView_att = g_seekWidgetByName(item1,"ListView_att")
    local Text_att = g_seekWidgetByName(item1,"Text_att")
    
    local args = {
		parentUI = self, -- 父节点
		listView = ListView_att, -- 列表
		num = 2, --每行多少列
		datas = self.att, --所有数据
		item = self.nodes.Panel_atts, -- 需要多次创建的控件
		updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		itemAction = nil, -- 控件效果 有默认的
		parentLayer = nil, -- 默认参数 可以不传
		boder = nil, -- 默认参数 可以不传 会自动计算
		index = nil, -- 默认参数 可以不传 默认从1 开始
		haveAction = nil, -- 是否要动画
		showNum = #self.att -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)

    if #self.att ~= 0 then
        ListView_att:setContentSize(ListView_att:getContentSize().width,ListView_att:getContentSize().height*math.ceil(#self.att/2))
        item1:setContentSize(item1:getContentSize().width,ListView_att:getContentSize().height+Text_att:getContentSize().height+2)
        Text_att:setPositionY(Text_att:getContentSize().height/2+ListView_att:getContentSize().height)
        ListView_att:setPositionY(ListView_att:getContentSize().height)

        self.ListView_plan:pushBackCustomItem(item1)
    end    
    

    local item2 = self.Panel_special:clone()
    local ListView_skill = g_seekWidgetByName(item2,"ListView_skill")
    local Text_special = g_seekWidgetByName(item2,"Text_special")
    if next(self.skill) then
        local args = {
            parentUI = self, -- 父节点
            listView = ListView_skill, -- 列表
            num = 1, --每行多少列
            datas = self.skill, --所有数据
            item = self.nodes.Panel_skill, -- 需要多次创建的控件
            updateFunc = handler(self,self.updateItemSkill), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
            itemAction = nil, -- 控件效果 有默认的
            parentLayer = nil, -- 默认参数 可以不传
            boder = nil, -- 默认参数 可以不传 会自动计算
            index = nil, -- 默认参数 可以不传 默认从1 开始
            haveAction = nil, -- 是否要动画
            showNum = #self.skill -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
        }
        g_createListViewItemNew(args)
        ListView_skill:setContentSize(ListView_skill:getContentSize().width,ListView_skill:getContentSize().height*#self.skill)
        item2:setContentSize(item2:getContentSize().width,ListView_skill:getContentSize().height+ Text_special:getContentSize().height+2)
        Text_special:setPositionY(Text_special:getContentSize().height/2+ListView_skill:getContentSize().height)
        ListView_skill:setPositionY(ListView_skill:getContentSize().height)
        self.ListView_plan:pushBackCustomItem(item2)
        ListView_skill:setTouchEnabled(false)

    end

    self.ListView_plan:setTouchEnabled(false)
    self.listChild = self.ListView_plan:getChildren()

    local height = 0
    local heitab = {}
    for i, v in ipairs(self.listChild) do
        table.insert(heitab, height)
        height = height + v:getContentSize().height
    end
    self.ListView_plan:setContentSize(self.ListView_plan:getContentSize().width,height)
    -- self.Panel_tips_show:setContentSize(self.Panel_tips_show:getContentSize().width,80+height)  
    self.Image_bg:setContentSize(self.Image_bg:getContentSize().width,100+height)

    self.Image_bg:setPositionY( self.nodes.Panel_action:getContentSize().height/2 +self.Image_bg:getContentSize().height/2 +100  )
    self.allChild = self.Image_bg:getChildren()
    for i,v in ipairs(self.allChild) do
        v:setPositionY(v:getPositionY() +self.Image_bg:getPositionY() - self.initY + self.Image_bg:getContentSize().height/2 -360   )
    end
end

function UIMyHeroTreasureAdd:updateItemSkill(item)
    local data = item.data
    dump(data)
    local skillId = data[3]
    local skillData = g_tab("TAB_Skill",skillId)
    local ListView_text = g_seekWidgetByName(item,"ListView_des")
    local skill = Skill:create({skillId = skillId,isHide = true,lock = false })
    -- skill:setScale(0.8)
    local Text_skill = g_seekWidgetByName(item,"Text_skill")
    Text_skill:setString(g_getStrById(2777).."["..skillData.s_Name.."]")
    local Panel_skill = g_seekWidgetByName(item,"Panel_skill_item")
    Panel_skill:addChild(skill)
    
    local text_Panel = self.Panel_7:clone()
    text_Panel:show()
    local text = g_seekWidgetByName(text_Panel,"Text_explain")
    text:show()
    text = g_createRichLabelByCopy(text,'#C(#796F5A)'.. skillData.s_Describe)
    text:setContentSize(text_Panel:getContentSize().width,text_Panel:getContentSize().height)
        text:ignoreContentAdaptWithSize(false)
        text:formatText()
    -- dump(skillData.s_Describe)
    -- text:setString("治疗时，目标获得等同治疗量20%的护盾（该效果不可被驱散），持续2回合")
    -- text:getVirtualRenderer():setMaxLineWidth(text:getContentSize().width)
    -- dump(text:getContentSize().width)
    -- dump(text:getContentSize().height+5)
    -- -- text:ignoreContentAdaptWithSize(true)
    -- text_Panel:setContentSize(text_Panel:getContentSize().width,text:getContentSize().height+5   ) 
    ListView_text:pushBackCustomItem(text_Panel)
    if text_Panel:getContentSize().height <= ListView_text:getContentSize().height then
        ListView_text:setTouchEnabled(false)
    end
end

function UIMyHeroTreasureAdd:updateItem(item)
    local data = item.data
    -- local radomAtt = g_tab("TAB_TreasureRandomAtt",data.id)
        
    local att = g_tab("TAB_Attribute",data.id)
    local Image_att_type = g_seekWidgetByName(item,"Image_att_type")
    local Text_basic_name = g_seekWidgetByName(item,"Text_name")
    local Text_basic_num = g_seekWidgetByName(item,"Text_num")
    if att.Percent == 1 then
        Text_basic_num:setString(data.value)
    else
        Text_basic_num:setString(data.value/100 .."%")    
    end
    Text_basic_name:setString(att.s_Describe)
    g_loadTextureByCode(Image_att_type,"res/icon/UIAttribute/attribute_"..att.Icon..".png",self)

end

function UIMyHeroTreasureAdd:mergeAtt( data )
    local function generateIndex( ty )
        assert(type(ty) == "number")
    	return ty * 1000000  
    end
    -- 合并
    local temp = {}
    local tempx = {}
    local pos = 0
    for i, v in ipairs(data) do
        local index = generateIndex( v.id )
        local p = temp[index]
        if p then
            local re = tempx[p]
            re.value = re.value + v.value
        else
            table.insert(tempx,{ id = v.id,value = v.value})
            pos = pos + 1
            temp[index] = pos
        end
    end

    return tempx
end


function UIMyHeroTreasureAdd:tt()
	local a = {}
	for i,v in ipairs(self.data.treasure_hole) do
		if v ~= 0 then
			local data = g_tab('TAB_Treasure',ItemCache.getItemInfo(v).configid)
			local b = {}
			b[1] = data.Type
			b[2] = data.Star
			b[3] = 1
			table.insert(a,b)
		end	
	end
	a = self:merge(a)
	return a
end	

function UIMyHeroTreasureAdd:merge( data )
    local function generateIndex( ty )
        assert(type(ty) == "number")
    	return ty * 1000000  
    end
    -- 合并
    local temp = {}
    local tempx = {}
    local pos = 0
    for i, v in ipairs(data) do
        local index = generateIndex( v[1] )
        local p = temp[index]
        if p then
            local re = tempx[p]
            -- re[2] = re[2] + v[2]
            if re[2] and re[2] > v[2] then
            	re[2] = v[2]
            else
            	re[2] = re[2] or v[2]
            end	

            re[3] = re[3] + v[3]
        else
            table.insert(tempx,{ v[1],v[2],v[3]})
            pos = pos + 1
            temp[index] = pos
        end
    end

    return tempx
end

return UIMyHeroTreasureAdd