local UICardSelect = class("UICardSelect",UIBase)

function UICardSelect:onInit( ... )
    self.csbPath = "res/ccs/UICardSelect.csb"
    self:createNode()
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))

    self.heroData = self._args.heroData
    self.Button_have = g_seekWidgetByName(self._root,"Button_have",handler(self,self.changeType))
    self.Button_have.index = 1
    self.Button_no_have = g_seekWidgetByName(self._root,"Button_no_have",handler(self,self.changeType))
    self.Button_no_have.index = 2
    self.btns = {
        self.Button_have,self.Button_no_have
    }
    g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_165.png",self)
    self.totemData = g_tabSrc("TAB_Totem")
    dump(self.totemData)
    self.selectPage = 1
    self.isFirstIn = true
    self.Button_go = g_seekWidgetByName(self._root,"Button_go",handler(self,self.goTo))
    NetWorkManager.sendMsg(msg_pb.MSGID_TOTEM_LIST_REQ) 				--塔罗牌

end

function UICardSelect:goTo()
    g_openUIBySouceType(165)
end

function UICardSelect:changeType(sender)
    
    if self.isFirstIn then
    else
        if self.selectPage == sender.index then
            return
        end
    end
    self.isFirstIn = false
    self.selectPage = sender.index
    local data = {}
    local haveId = {}
    for i,v in ipairs(CardCache.info) do
        table.insert( haveId, v.configid )
    end
    dump(haveId)
    local list = self.nodes.ListView_list_have

    if self.selectPage == 2 then
        data = {}
        list = self.nodes.ListView_list_no_have
        for i,v in ipairs(self.totemData) do
            if not table.indexOf(haveId,v.id) then
               
                table.insert( data,v )
            end
            
        end
    else
        data = {}
        for i,v in ipairs(self.totemData) do
            if  table.indexOf(haveId,v.id) then
                table.insert( data,v )
            end
        end
    end
    list:removeAllChildren()
    if next(data) then
        self.nodes.Image_no_list:hide()
    else
        self.nodes.Image_no_list:show()    
        if  self.selectPage == 2 then
            self.nodes.Text_no_list_des:setString(g_getStrById(3241))
        end     
    end
    local args = {
	    parentUI = self, -- 父节点
	    listView = self.nodes.ListView_list_no_have, -- 列表
	    num = 1, --每行多少列
	    datas = data, --所有数据
	    item = self.nodes.Panel_card, -- 需要多次创建的控件
	    updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #data, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 6 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)

    self:updatePageBtns()
end



function UICardSelect:updateItem(item)
    local data = item.data

    local Panel_card_item = g_seekWidgetByName(item,"Panel_card_item",handler(self,self.showCardTips))
    local Panel_no_hero = g_seekWidgetByName(item,"Panel_no_hero")
    local Panel_hero = g_seekWidgetByName(item,"Panel_hero")
    local Text_name = g_seekWidgetByName(item,"Text_name")
    Text_name:setString(data.s_Name)
    local Text_name_1 = g_seekWidgetByName(item,"Text_name_1")
    local Text_name_2 = g_seekWidgetByName(item,"Text_name_2")
    local nitem = G_ItemAll:icon({configid = data.Icon,netData = data})
    Panel_card_item:addChild(nitem)
  
    Panel_card_item.data = CardCache.getCard(data.id)
    local Button_dress = g_seekWidgetByName(Panel_hero,"Button_dress",handler(self,self.wear))
    Button_dress.data = data
    Button_dress.index = 2
    local Panel_hero_item = g_seekWidgetByName(Panel_hero,"Panel_hero_item")
    local Text_tips = g_seekWidgetByName(Panel_hero,"Text_tips")
    local Image_level_bg = g_seekWidgetByName(item,"Image_level_bg")
    local Text_level = g_seekWidgetByName(item,"Text_level")
    Image_level_bg:hide()
    local Button_dress_no = g_seekWidgetByName(Panel_no_hero,"Button_dress",handler(self,self.wear))
    Button_dress_no.index = 1
    Text_name_2:setString(data.s_Des)
    Text_name_1:setString(g_getStrById(3105))
    if self.selectPage == 2 then
        Panel_hero:hide()
        Panel_no_hero:hide()
    else
        Image_level_bg:show()
        local cardData =  CardCache.getCard(data.id)
        Text_level:setString(string.format( g_getStrById(361),cardData.lv ))
        Text_name_2:hide()
        Button_dress.data = cardData
        Button_dress_no.data = cardData
        if cardData.heroid and cardData.heroid ~= 0 then
            Panel_no_hero:hide()
            Panel_hero:show()
            local hero = table.clone(HeroCache.getHeroInfo(cardData.heroid))
            local nitem = G_ItemAll:icon({configid = hero.configid,netData = hero})
            Panel_hero_item:addChild(nitem)
            if self.heroData.id == cardData.heroid then
                Button_dress:hide()
                Panel_hero:setPositionY(Panel_hero:getPositionY() - Panel_hero:getContentSize().height/3)
                -- Panel_hero_item:setScale(1.2)
            end
        else    
            Panel_no_hero:show()
            Panel_hero:hide()
        end
    end
end

function UICardSelect:showCardTips(sender)
    g_openDlgWithName("UITipsCard",nil,{data = sender.data})
end

function UICardSelect:wear(sender)
    -- if sender.index == 1 then
        if self.heroData.totemid and self.heroData.totemid ~= 0 then
            local reader = totem_pb.MSG_TOTEM_DETTACH_REQ()
            reader.configid = self.heroData.totemid
            reader.heroid = self.heroData.id
            NetWorkManager.sendMsg(msg_pb.MSGID_TOTEM_DETTACH_REQ,reader)    
        end
        if  sender.data.heroid and  sender.data.heroid ~= 0 then
            local reader = totem_pb.MSG_TOTEM_DETTACH_REQ()
            reader.configid = sender.data.configid
            reader.heroid =sender.data.heroid
            NetWorkManager.sendMsg(msg_pb.MSGID_TOTEM_DETTACH_REQ,reader)    
        end
        local reader = totem_pb.MSG_TOTEM_ATTACHE_REQ()
        reader.configid = sender.data.configid
        reader.heroid = self.heroData.id
        NetWorkManager.sendMsg(msg_pb.MSGID_TOTEM_ATTACHE_REQ,reader)
    -- else
    
    -- end
end

function UICardSelect:updatePageBtns()
	for i,v in ipairs(self.btns) do
		if v.index == self.selectPage then
			v:setBright(false)
			g_seekWidgetByName(v,"Text_1"):setColor(cc.c3b(113,49,11 ))
		else
			-- self.selectPage = v.index
			v:setBright(true)
			g_seekWidgetByName(v,"Text_1"):setColor(cc.c3b(242,226,176))
		end
	end
end

function UICardSelect:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_TOTEM_ATTACHE_RESP then    
        if reader.returncode == 0 then
           self:close()
        end
    elseif msgId == msg_pb.MSGID_TOTEM_DETTACH_RESP then    
        if reader.returncode == 0 then
            self:close()
        end  
    elseif msgId == msg_pb.MSGID_TOTEM_LIST_RESP then
        self:changeType({index = self.selectPage})   
    end
end

return UICardSelect