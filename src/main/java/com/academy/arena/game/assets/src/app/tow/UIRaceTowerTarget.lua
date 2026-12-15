local UIRaceTowerTarget = class("UIRaceTowerTarget",UIBase)

function UIRaceTowerTarget:onInit(  )
    self.csbPath = "res/ccs/UITowerPurTarget.csb"
    self:createNode()
    self.Button_back = g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))
    self.Button_go = g_seekWidgetByName(self._root,"Button_go",handler(self,self.close))
    g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
        self.raceType = {12,13,14,15,16}
    -- Image_3
    local title = {3,4,5,6,7}
	g_loadTextureByCode(self.nodes.Image_3,"res/icon/UITowerPur/towerpur_title_"..title[self._args.race - 1]..".png",self)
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

    self.Panel_exp = g_seekWidgetByName(self._root,"Panel_exp")
    self.Panel_king = g_seekWidgetByName(self._root,"Panel_king")
    self.selectPage = 1
    self.isFrist = true
    self.Panel_lock_item = g_seekWidgetByName(self._root,"Panel_lock_item")
    self.levelReward = g_tabSrc("TAB_StageClear")
    for i,v in ipairs(self.btns) do
        v.index = i
    end
    self.image = {
        "towerpur_6.png","towerpur_7.png"
    }
    g_seekWidgetByName(self._root,"Text_exp")
    g_seekWidgetByName(self._root,"Text_king")

    -- g_loadTextureByCode(self.nodes.Image_3, "res/icon/UITowerPur/towerpur_title_2.png",self)
    g_loadTextureByCode(self.nodes.Image_advert,"res/icon/UITowerPur/towerpur_11.png",self)

    self.texts = {
        g_seekWidgetByName(self._root,"Text_exp"),
        g_seekWidgetByName(self._root,"Text_king")
    }
    self.nodes.Text_exp:setString(g_getStrById(2243))
    self.nodes.Text_king:setString(g_getStrById(2244))
    self.nodes.Text_unlock:setString(g_getStrById(2246))
    self.nodes.Text_star_num:setString(string.format( g_getStrById(2247),g_player.tower_process))


    self.planlist = {}
	self:changeType({index = self.selectPage})
    -- self:addReddot(self.__cname, self.nodes.Button_exp, -8, -8, TowerPurgatoryCache.reddotPriceType, 1, 1)
    -- self:addReddot(self.__cname, self.nodes.Button_king, -8, -8, TowerPurgatoryCache.reddotPriceType, 1, 2)
    -- self:addReddot(self.__cname, self.nodes.Button_exp, -8, -8, PlayerCache.reddotPlanPass, 1, {tid = 2})
    local planlist = {}
    for i,v in ipairs(g_player.planlist) do
        if v.tid == self.raceType[self._args.race-1] then
            planlist.tid = v.tid
            planlist.val = v.val
            planlist.activation = v.activation
            planlist.rewardindex = v.rewardindex
        end
    end
    if  planlist.activation == 1 then
        self:remReddot(self.nodes.Button_king)
        self:addReddot(self.__cname, self.nodes.Button_king, -8, -8, PlayerCache.reddotPlanPass, 1, {tid = self.raceType[self._args.race-1]})
    end
    -- if planlist.activation == 0 then
        self.nodes.Button_exp:hide()
        self.nodes.Button_king:hide()
    -- else
    --     self.nodes.Button_exp:show()
    --     self.nodes.Button_king:show()
    -- end
    self:showReddot()
end

function UIRaceTowerTarget:sortListView( data )
	local isget = {}
	local other = {}
    dump(self.planlist.rewardindex)
	for i,v in ipairs(data) do
		if self.planlist.rewardindex >= v.RewardIndex then
			table.insert(isget,v)
		else
			table.insert(other,v)
		end
	end
	self.levelReward = {}
    table.sort( other, function( a,b )
        return a.Param <b.Param
    end )
    table.sort( isget, function( a,b )
        return a.Param <b.Param
    end )
	for i,v in ipairs(other) do
		table.insert(self.levelReward,v)
	end
	for i,v in ipairs(isget) do
		table.insert(self.levelReward,v)
	end
end
function UIRaceTowerTarget:openHelp()
    g_openDlgWithName("UIRule",nil,{103})
end

function UIRaceTowerTarget:pay()
    g_openDlgWithName("UITowerPurKing",DlgManager._window,{_type = 1})
end

function UIRaceTowerTarget:changeType(sender)
    
    if sender.index == 2 and g_player.tower_process <= g_tab("TAB_GlobleValue",10174,"Value") then
        g_openTips(string.format( g_getStrById(2002),g_tab("TAB_GlobleValue",10174,"Value") ))
        -- g_showTipsById(2253)
        return 
    end
    
    if self.isFrist then
    else
        if self.selectPage == sender.index then
            return 
        end
    end
    self.planlist = {}
    for i,v in ipairs(g_player.planlist) do
        if v.tid == self.raceType[self._args.race-1] then
            self.planlist.tid = v.tid
            self.planlist.val = v.val
            self.planlist.activation = v.activation
            self.planlist.rewardindex = v.rewardindex
        end
    end
    dump(self.planlist)
    -- if  self.planlist.activation == 1 then
    --     self:remReddot(self.nodes.Button_king)
    --     self:addReddot(self.__cname, self.nodes.Button_king, -8, -8, PlayerCache.reddotPlanPass, 1, {tid = 9})
    -- end
    -- self.image = nil
    self.listView = nil
    self.selectPage = sender.index

    if sender.index == 1 then
        self.nodes.Button_unlock:hide()
        self.nodes.Image_unlock:hide()
        self.nodes.Text_star_num:hide()
        self.Button_go:hide()
        self.nodes.Image_go_bg:hide()
        self.Panel_exp:show()
        self.Panel_king:hide()
        -- g_loadTextureByCode(self.nodes.Image_advert,"res/icon/UITowerPur/"..self.image[self.selectPage],self)
        self.listView = self.nodes.ListView_2
    else
        self.nodes.Button_unlock:show()
        self.nodes.Image_unlock:show()
        self.nodes.Text_star_num:show()
        self.Button_go:show()
        self.nodes.Image_go_bg:show()
        self.Panel_exp:hide()
        self.Panel_king:show()
        -- g_loadTextureByCode(self.nodes.Image_adv,"res/icon/UITowerPur/"..self.image[self.selectPage],self)
        self.listView = self.nodes.ListView_king
    end
    self.isFrist = false
    local data = {}
 

    self.datas = {}
	self:sortListView(self.levelReward)
	for i,v in ipairs(self.levelReward) do
		if v.Type == self.raceType[self._args.race-1] then
			table.insert(self.datas,v)
		end
	end
    if self.selectPage == 2 and self.planlist.activation == 1 then
        g_loadTextureByCode(self.nodes.Image_unlock,"res/icon/UITowerPur/towerpur_10.png",self)
        self.nodes.Button_unlock:hide()
    end
    self:updateBtnsState()
    local args = {
        parentUI = self, -- 父节点
        listView = self.listView, -- 列表
        num = 1, --每行多少列
        datas = self.datas, --所有数据
        item = self.Panel_list, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #self.datas, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 8 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    self.listView:stopAllActions()
    self.listView:removeAllChildren()
    g_createListViewItemNew(args)

end

function UIRaceTowerTarget:updateItem(item)
    local data = item.data
    if not data then
        return 
    end
    local Text_reword = g_seekWidgetByName(item,"Text_reword")
    -- if self.selectPage == 1 then
    --     Text_reword:setString(string.format(g_getStrById(385),item.data.Param,g_player.tower_process,item.data.Param))
    -- else
        Text_reword:setString(data.s_Description..("("..RaceTowerCache.info[self._args.race].current_layer.."/"..item.data.Param..")"))
    -- end
    local ListView_item = g_seekWidgetByName(item,"ListView_item")
    local Button_go = g_seekWidgetByName(item,"Button_go",handler(self,self.goChallenge))
    local Button_get = g_seekWidgetByName(item,"Button_get",handler(self,self.getAward))
    Button_get.data = data
    local Image_get = g_seekWidgetByName(item,"Image_get")
    local Image_lock = g_seekWidgetByName(item,"Image_lock")
    local Image_complete = g_seekWidgetByName(item,"Image_complete")
    local isGet = false
    local award = data.u_Reward
    Button_get.tid = item.data.Type
	Button_get.rewardindex = item.data.RewardIndex
    for i,v in ipairs(award) do
        local awardItem = self.Panel_lock_item:clone()
        awardItem:setScale(1)
        local panel_item = g_seekWidgetByName(awardItem,"Panel_item")
        local Image_knit = g_seekWidgetByName(awardItem,"Image_knit")
        if self.selectPage == 1 or self.planlist.activation == 1 then
            Image_knit:hide()
        end
        local itemData = g_tab("TAB_Item",v[1])
        local data = {}
        data.count = v[2]
        data.star = itemData.Star
        data.configid = v[1]
        local nitem = G_ItemAll:icon({configid = v[1],netData = data})
        panel_item:addChild(nitem)
        g_showItemTips(panel_item,{configid =v[1] })
        ListView_item:pushBackCustomItem(awardItem)
    end

    -- if self.selectPage == 1 then
        if self.planlist.rewardindex >= item.data.RewardIndex then --已领取
                Button_go:hide()
                Button_get:hide()
                Image_lock:hide()
                Image_complete:hide()
                Image_get:show()
        elseif self.planlist.rewardindex < item.data.RewardIndex  and self.planlist.val >= item.data.Param then  --可领取
                if self.selectPage == 1 then
                    Button_go:hide()
                    Button_get:show()
                    Image_lock:hide()
                    Image_complete:hide()
                    Image_get:hide()
                    self:addSingleReddot(Button_get,-10,-6,function ( ... )
                        return PlayerCache.reddotPalnPassindex(nil,{tid = item.data.Type, val = item.data.Param, index = item.data.RewardIndex})
                    end)
                else
                    if self.planlist.activation == 1 then
                        Button_go:hide()
                        Button_get:show()
                        Image_lock:hide()
                        Image_complete:hide()
                        Image_get:hide()
                        self:addSingleReddot(Button_get,-10,-6,function ( ... )
                            return PlayerCache.reddotPalnPassindex(nil,{tid = item.data.Type, val = item.data.Param, index = item.data.RewardIndex})
                        end)
                    end
                end
                
            
        else --未完成
            Button_go:show()
            Button_get:hide()
            Image_lock:hide()
            Image_complete:hide()
            Image_get:hide()
        end
        if self.selectPage == 2 and self.planlist.activation ~= 1 then
            Button_go:hide()
            Button_get:hide()
            Image_lock:show()
            Image_complete:hide()
            Image_get:hide()
        end
    -- else

    -- end
    -- if self.selectPage == 1 then
    --     Button_go:hide()
    --     Button_get:hide()
    --     Image_lock:hide()
    --     Image_complete:hide()
    --     Image_get:show()
    -- else
    --     if TowerPurgatoryCache.allStar >= data.Star  then
    --         if self.selectPage == 2 and TowerPurgatoryCache.activation == 0 then
    --             Button_go:hide()
    --             Button_get:hide()
    --             Image_lock:show()
    --             Image_complete:hide()
    --             Image_get:hide()
    --         else
    --             Button_go:hide()
    --             Button_get:show()
    --             Image_lock:hide()
    --             Image_complete:hide()
    --             Image_get:hide()
    --         end
          
    --     else
    --         Button_go:show()
    --         Button_get:hide()
    --         Image_lock:hide()
    --         Image_complete:hide()
    --         Image_get:hide()    
    --     end

    --     if self.selectPage == 2 and TowerPurgatoryCache.activation == 0 then
    --         Button_go:hide()
    --         Button_get:hide()
    --         Image_lock:show()
    --         Image_complete:hide()
    --         Image_get:hide()
    --     end
    -- end
    
end

function UIRaceTowerTarget:goChallenge()
    if self.selectPage == 2 and self.planlist.activation == 0 then
        g_openDlgWithName("UITowerPurKing",DlgManager._window,{_type = 1})
    else
        self:close()
    end
    
end

function UIRaceTowerTarget:getAward(sender)
    -- dump(sender.data)
    -- local reader = tower_pb.MSG_TOWER_PURGATORY_GETTASK_REQ()
    -- reader.type = sender.data.Type
    -- reader.index = sender.data.Index
    -- NetWorkManager.sendMsg(msg_pb.MSGID_TOWER_PURGATORY_GETTASK_REQ,reader)
    -- if self.selectPage == 2 and self.planlist.activation ~= 1 then
    --     g_showTipsById()
    --     return 
    -- end
    local reader = player_pb.MSG_PLAYER_GETREWARD_REQ()
	print("*******",sender.tid,sender.rewardindex)
    dump(self.selectPage)
	reader.tid = sender.tid
	if sender.rewardindex == (self.planlist.rewardindex + 1) then
		reader.rewardindex = sender.rewardindex
	
		NetWorkManager.sendMsg(msg_pb.MSGID_PLAYER_GETREWARD_REQ,reader)
	else
		-- print("不准跳着领")
		g_openTips(g_getStrById(741))
	end
end

function UIRaceTowerTarget:update( ... )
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


function UIRaceTowerTarget:updateBtnsState()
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


function UIRaceTowerTarget:onMessage(msgId,reader)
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
    elseif msgId == msg_pb.MSGID_PLAYER_GETREWARD_RESP then
        if reader.returncode == 0 then
            self.planlist.tid = reader.tid
            print(reader.tid)
            self.planlist.rewardindex = reader.rewardindex
            local type1 = {2,9}
            for i,v in ipairs(g_player.planlist) do
                if v.tid == self.raceType[self._args.race-1] then
                    v.rewardindex = reader.rewardindex
                end
            end
            -- self:drawListView()
            self.isFrist = true
            self:changeType({index = self.selectPage})
            -- self:showReddot()
            g_award(reader)
        end
    elseif msgId == msg_pb.MSGID_PLAYER_PLAN_RESP then
        if reader.returncode == 0 then
            g_player.planlist = {}
            local planlist = {}

            for i,v in ipairs(reader.planlist) do
                local data = {}
                data.tid = v.tid
                data.val = v.val
                data.activation = v.activation
                data.rewardindex = v.rewardindex
                table.insert(g_player.planlist,data)
                if v.tid == 9 then
                    planlist.tid = v.tid
                    planlist.val = v.val
                    planlist.activation = v.activation
                    planlist.rewardindex = v.rewardindex
                end
            end

            if  planlist.activation == 1 then
                self:remReddot(self.nodes.Button_king)
                self:addReddot(self.__cname, self.nodes.Button_king, -8, -8, PlayerCache.reddotPlanPass, 1, {tid = 9})
            end
            self.isFrist = true
            self:changeType({index = self.selectPage})
            -- self:showReddot()
        end    
    end
end

return UIRaceTowerTarget