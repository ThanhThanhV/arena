local UITowerPurTarget = class("UITowerPurTarget",UIBase)

function UITowerPurTarget:onInit(  )
    self.csbPath = "res/ccs/UITowerPurTarget.csb"
    self:createNode()
    -- self._type = self._args._type -- 有type类型传入时是无限之塔 没有是炼狱塔
    self.Button_back = g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
    self.Button_go = g_seekWidgetByName(self._root,"Button_go",handler(self,self.close))
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    self.btns = {
        g_seekWidgetByName(self._root,"Button_exp",handler(self,self.changeType)),
        g_seekWidgetByName(self._root,"Button_king",handler(self,self.changeType))
    }
    -- self.nodes.Button_exp:setPositionX(self.nodes.Button_exp:getPositionX() + self.nodes.Button_exp:getContentSize().width/2)
    self.Panel_list = g_seekWidgetByName(self._root,"Panel_list")
    self.ListView_king = g_seekWidgetByName(self._root,"ListView_king")
    self.Text_star_num = g_seekWidgetByName(self._root,"Text_star_num")
    self.Text_star_num:setString(g_getStrById(1922).. TowerPurgatoryCache.allStar)
    self.Button_unlock = g_seekWidgetByName(self._root,"Button_unlock",handler(self,self.pay))
    self.Button_details = g_seekWidgetByName(self._root,"Button_details",handler(self,self.openHelp))
    self.selectPage = 1
    self.isFrist = true
    self.Panel_lock_item = g_seekWidgetByName(self._root,"Panel_lock_item")
    for i,v in ipairs(self.btns) do
        v.index = i
    end
    g_seekWidgetByName(self._root,"Text_exp")
    g_seekWidgetByName(self._root,"Text_king")
    self.texts = {
        g_seekWidgetByName(self._root,"Text_exp"),
        g_seekWidgetByName(self._root,"Text_king")
    }

    self:changeType({index = self.selectPage})
    self:addReddot(self.__cname, self.nodes.Button_exp, -8, -8, TowerPurgatoryCache.reddotPriceType, 1, 1)
    self:addReddot(self.__cname, self.nodes.Button_king, -8, -8, TowerPurgatoryCache.reddotPriceType, 1, 2)
    self:showReddot()

    if TowerPurgatoryCache.activation == 1 then
        self.nodes.Button_king:show()
        self.nodes.Button_exp:show()
    else
        self.nodes.Button_king:hide()
        self.nodes.Button_exp:hide()
    end
end

function UITowerPurTarget:openHelp()
    g_openDlgWithName("UIRule",nil,{55})
end

function UITowerPurTarget:pay()
    if self._type then
        g_openDlgWithName("UITowerPurKing",DlgManager._ui,{_type = self._type})
    else
        g_openDlgWithName("UITowerPurKing",DlgManager._ui)
    end
end

function UITowerPurTarget:changeType(sender)
    if sender.index == 2 and TowerPurgatoryCache.allStar < g_tab("TAB_GlobleValue",10145,"Value") then
        g_openTips(string.format( g_getStrById(1935),g_tab("TAB_GlobleValue",10145,"Value") ))
        return 
    end
    
    if self.isFrist then
    else
        if self.selectPage == sender.index then
            return 
        end
    end
    self.selectPage = sender.index
    self.isFrist = false
    self.listView = nil
    if sender.index == 1 then
        self.nodes.Button_unlock:hide()
        self.nodes.Image_unlock:hide()
        self.nodes.Text_star_num:hide()
        self.Button_go:hide()
        self.nodes.Image_go_bg:hide()

        self.nodes.Panel_exp:show()
        self.nodes.Panel_king:hide()
        g_loadTextureByCode(self.nodes.Image_advert,"res/icon/UITowerPur/towerpur_"..sender.index..".png",self)
        self.listView = self.nodes.ListView_2
    else
        self.nodes.Button_unlock:show()
        self.nodes.Image_unlock:show()
        self.nodes.Text_star_num:show()
        self.Button_go:show()
        self.nodes.Image_go_bg:show()
        self.nodes.Panel_exp:hide()
        self.nodes.Panel_king:show()
        g_loadTextureByCode(self.nodes.Image_adv,"res/icon/UITowerPur/towerpur_"..sender.index..".png",self)
        self.listView = self.nodes.ListView_king
    end
    
    -- g_loadTextureByCode(self.nodes.Image_adv,"res/icon/UITowerPur/towerpur_"..sender.index..".png")
    local data = {}
    for i,v in ipairs(g_tabSrc("TAB_PurgatoryPrice")) do
        if self.selectPage == v.Type then
            v.sort = 50 + i

            if v.Type == 1 and TowerPurgatoryCache.allStar >= v.Star then
                v.sort = 10 + i
                if table.indexOf(TowerPurgatoryCache.getid_1,v.Index) then
                    v.sort = 10000 + i
                end
            end
            if v.Type == 2 and TowerPurgatoryCache.allStar >= v.Star and TowerPurgatoryCache.activation ~= 0 then
                v.sort = 10 + i
                if table.indexOf(TowerPurgatoryCache.getid_2,v.Index) then
                    v.sort = 10000 + i
                end
            end

            table.insert( data,v )
        end
    end
    table.sort( data, function ( a,b)
        return g_sort_table_min(a,b,{"sort"})
    end )
    if self.selectPage == 2 and TowerPurgatoryCache.activation ~= 0 then
        g_loadTextureByCode(self.nodes.Image_unlock,"res/icon/UITowerPur/towerpur_5.png",self)
        self.nodes.Button_unlock:hide()
    end
    self:updateBtnsState()
    local args = {
        parentUI = self, -- 父节点
        listView = self.listView, -- 列表
        num = 1, --每行多少列
        datas = data, --所有数据
        item = self.Panel_list, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #data, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 5 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    self.listView:stopAllActions()
    self.listView:removeAllChildren()
    g_createListViewItemNew(args)

end

function UITowerPurTarget:updateItem(item)
    local data = item.data
    if not data then
        return 
    end
    local Text_reword = g_seekWidgetByName(item,"Text_reword")
    Text_reword:setString(string.format( g_getStrById(1923), data.Star).."(".. TowerPurgatoryCache.allStar.."/".. data.Star ..")")
    local ListView_item = g_seekWidgetByName(item,"ListView_item")
    local Button_go = g_seekWidgetByName(item,"Button_go",handler(self,self.goChallenge))
    local Button_get = g_seekWidgetByName(item,"Button_get",handler(self,self.getAward))
    Button_get.data = data
    local Image_get = g_seekWidgetByName(item,"Image_get")
    local Image_lock = g_seekWidgetByName(item,"Image_lock")
    local Image_complete = g_seekWidgetByName(item,"Image_complete")
    local isGet = false
    local award = g_getRewardByDropId(data.DropId)
    for i,v in ipairs(award) do
        local awardItem = self.Panel_lock_item:clone()
        awardItem:setScale(1)
        local panel_item = g_seekWidgetByName(awardItem,"Panel_item")
        local Image_knit = g_seekWidgetByName(awardItem,"Image_knit")
        if self.selectPage == 1 or TowerPurgatoryCache.activation == 1 then
            Image_knit:hide()
        end
        local nitem = G_ItemAll:icon({configid = v.configid,netData = v.netData})
        panel_item:addChild(nitem)
        g_showItemTips(panel_item,{configid =v.configid })
        ListView_item:pushBackCustomItem(awardItem)
    end
    if data.Type == 1 then
        if table.indexOf(TowerPurgatoryCache.getid_1,data.Index) then
            isGet = true
        end
    else
        if table.indexOf(TowerPurgatoryCache.getid_2,data.Index) then
            isGet = true
        end
    end
    if isGet then
        Button_go:hide()
        Button_get:hide()
        Image_lock:hide()
        Image_complete:hide()
        Image_get:show()
    else
        if TowerPurgatoryCache.allStar >= data.Star  then
            if self.selectPage == 2 and TowerPurgatoryCache.activation == 0 then
                Button_go:hide()
                Button_get:hide()
                Image_lock:show()
                Image_complete:hide()
                Image_get:hide()
            else
                Button_go:hide()
                Button_get:show()
                Image_lock:hide()
                Image_complete:hide()
                Image_get:hide()
            end
          
        else
            Button_go:show()
            Button_get:hide()
            Image_lock:hide()
            Image_complete:hide()
            Image_get:hide()    
        end

        if self.selectPage == 2 and TowerPurgatoryCache.activation == 0 then
            Button_go:hide()
            Button_get:hide()
            Image_lock:show()
            Image_complete:hide()
            Image_get:hide()
        end
    end
    
end

function UITowerPurTarget:goChallenge()
    if self.selectPage == 2 and TowerPurgatoryCache.activation == 0 then
        g_openDlgWithName("UITowerPurKing",DlgManager._ui)
    else
        self:close()
    end
    
end

function UITowerPurTarget:getAward(sender)
    dump(sender.data)
    local reader = tower_pb.MSG_TOWER_PURGATORY_GETTASK_REQ()
    reader.type = sender.data.Type
    reader.index = sender.data.Index
    NetWorkManager.sendMsg(msg_pb.MSGID_TOWER_PURGATORY_GETTASK_REQ,reader)
end

function UITowerPurTarget:update( ... )
	-- if self.ListView_king then
	-- 	local innerSize = self.ListView_king:getInnerContainerSize()
    --     local listviewSize = self.ListView_king:getContentSize()
    --     local direct = self.ListView_king:getDirection()
    --     local posY = self.ListView_king:getInnerContainer():getPositionY()
    --     if posY ~= self.ListView_king.posY then
	--         for i,item in ipairs(self.ListView_king:getItems()) do
	--             local itemSize = item:getContentSize()
	--             local itemPosY = item:getPositionY()
	--             -- aa = bb +cc 
	--             if 0 <= itemPosY + posY + itemSize.height and listviewSize.height + itemSize.height >= itemPosY + posY then
	--                 item:reload()
	--             else
	--                 item:unload()
	--             end
	--         end
	--         self.ListView_king.posY = self.ListView_king:getInnerContainer():getPositionY()
    --     end
    -- end
end


function UITowerPurTarget:updateBtnsState()
    for i,v in ipairs(self.btns) do
        if self.selectPage == v.index then
            v:setBright(false)
            self.texts[v.index]:setColor(cc.c3b(113,49,11 ))
		else
            v:setBright(true)
            self.texts[v.index]:setColor(cc.c3b(242,226,176 ))
        end
    end
end


function UITowerPurTarget:onMessage(msgId,reader)
    if msgId == msg_pb.MSGID_TOWER_PURGATORY_GETTASK_RESP then
        if reader.returncode == 0 then
            NetWorkManager.sendMsg(msg_pb.MSGID_TOWER_PURGATORY_TASKOPEN_REQ)
            g_award(reader)
        end
    elseif msgId == msg_pb.MSGID_TOWER_PURGATORY_TASKOPEN_RESP then
        if reader.returncode == 0 then
            self.isFrist = true
            self:changeType({index = self.selectPage})
            -- self:showReddot()
        end
    end
end

return UITowerPurTarget