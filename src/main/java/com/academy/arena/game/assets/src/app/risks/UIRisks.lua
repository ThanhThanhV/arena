local UIRisks = class("UIRisks",UIBase)
function UIRisks:onInit()
	NetWorkManager.sendMsg(msg_pb.MSGID_ADVENTURE_LIST_REQ)

	self.csbPath = "res/ccs/UIRisks.csb"
	self:createNode()
	
	self.image = {
        "ui_risk_1.png",
        "ui_risk_2.png",
        "ui_risk_3.png",
        "ui_risk_4.png",
        "ui_risk_5.png",
        "ui_risk_6.png",
    }
    self.needCost = 1
    if ActivityCache.isOpen1013 then
        self.needCost = 1- ActivityCache.parameters1013[1]/100
    end
	-- g_seekWidgetByName(self._root, 'Button_back', handler(self, self.close))
    g_seekWidgetByName(self._root, 'Panel_touch', handler(self, self.close))
    self.des = {
        1824,1825,1826,1827,1828,1829
    }
    
    -- self.CheckBox_skip = g_seekWidgetByName(self._root,"CheckBox_skip",handler(self,self.selectAutoUp))
    -- self.CheckBox_skip:setSelected(GameUserDefault.getString(g_player.id.."CheckBox_skip_risk","false") == "true")
    g_seekWidgetByName(self._root,"Button_close",handler(self,self.close))
    self.Button_privilege = g_seekWidgetByName(self._root,"Button_privilege",handler(self,self.privilege))
    self.Button_tips = g_seekWidgetByName(self._root,"Button_tips",handler(self,self.showTips))
    self.Panel_privilege_tips = g_seekWidgetByName(self._root,"Panel_privilege_tips",handler(self,self.privilege)):hide()
    self.Panel_get_item = g_seekWidgetByName(self._root,"Panel_get_item")
    self.Panel_goods = g_seekWidgetByName(self._root,"Panel_goods")

    self.Text_risk_value_num = g_seekWidgetByName(self._root,"Text_risk_value_num")
    self.LoadingBar_risk_value = g_seekWidgetByName(self._root,"LoadingBar_risk_value")

    self.Image_cost_coin = g_seekWidgetByName(self._root,"Image_cost_coin")
    self.Text_cost_coin = g_seekWidgetByName(self._root,"Text_cost_coin")

    self.Button_refresh_cost = g_seekWidgetByName(self._root,"Button_refresh_cost",handler(self,self.refrushFunc))
    self.Image_refresh_icon = g_seekWidgetByName(self._root,"Image_refresh_icon")
    self.Text_refresh_num = g_seekWidgetByName(self._root,"Text_refresh_num")
    self.Text_refresh = g_seekWidgetByName(self._root,"Text_refresh")
    self.Button_oneclick = g_seekWidgetByName(self._root,"Button_oneclick",handler(self,self.oneKey)):hide()
    self.Button_refresh = g_seekWidgetByName(self._root,"Button_refresh",handler(self,self.refrushFunc))

    self.ListView_chapter_reward = g_seekWidgetByName(self._root,"ListView_chapter_reward")
    
    self.Panel_goods = g_seekWidgetByName(self._root,"Panel_goods")
    self.Button_tips = g_seekWidgetByName(self._root,"Button_tips",handler(self,self.openHelp))
    self.Image_no_list = g_seekWidgetByName(self._root,"Image_no_list"):hide()
    self.timeTable = {}
    self.barTable = {}
    self.TextCost = {}
    self.refreshcount = AdventureCache.refreshcount
    self.Panel_effect_btn = g_seekWidgetByName(self._root,"Panel_effect_btn")
    if RechargeCache.risksVip or RechargeCache.risksVip1 then
        local effect =  GameEffect.createEffect(self,4, 132,nil,nil,false)
        effect:addTo(self.Panel_effect_btn)
        effect:setAnimation(0,"animation",true)
        effect:setPosition(self.Panel_effect_btn:getContentSize().width/2,self.Panel_effect_btn:getContentSize().height/2)
    end
    
    self.Text_privilege_des_1 = g_seekWidgetByName(self._root,"Text_privilege_des_1")
    self.Text_privilege_des_2 = g_seekWidgetByName(self._root,"Text_privilege_des_2")
    local Text_chat_info_content , calWidth = g_createRichLabelByCopy(self.Text_privilege_des_1,g_getStrById(774))
    local width = math.min(self.Text_privilege_des_1:getContentSize().width,calWidth)
    Text_chat_info_content:setContentSize(width,0)
    Text_chat_info_content:ignoreContentAdaptWithSize(false)
    Text_chat_info_content:formatText()
    local Text_chat , Width = g_createRichLabelByCopy(self.Text_privilege_des_2,g_getStrById(776))
    local width = math.min(self.Text_privilege_des_2:getContentSize().width,Width )
    Text_chat:setContentSize(width,0)
    Text_chat:ignoreContentAdaptWithSize(false)
    Text_chat:formatText()
    self:drawUI()
    self:setList()
    if AdventureCache.reddotRisks() then
        self.Button_oneclick:show()
        self:addReddot(self.__cname, self.Button_oneclick, -10, -6, AdventureCache.reddotRisks, 1, nil, nil, 'noinsert')
    else
        self.Button_oneclick:hide()
        self:remReddot(self.Button_oneclick)
    end

    if GAME_NAME == "xiyou" then
        self.Text_coins_num_1 = g_seekWidgetByName(self._root,"Text_coins_num_1")
        self.Text_coins_num_1:setString(g_getBigNumString(g_player.diamond))
        self.Button_coins_add_1 = g_seekWidgetByName(self._root,"Button_coins_add_1",handler(self,self.Recharge))
    end
end

function UIRisks:selectAutoUp()
    if self.CheckBox_skip:isSelected() then
        -- self.CheckBox_automatic:setSelected(true)
        GameUserDefault.setString(g_player.id.."CheckBox_skip_risk","false")
    else
        -- self.CheckBox_automatic:setSelected(false)
        GameUserDefault.setString(g_player.id.."CheckBox_skip_risk","true")
    end

end

function UIRisks:Recharge( )
    --todo 充值界面
    -- g_showTipsById(161)
    self:closeUI()
    if g_player.lv < g_tab("TAB_GlobleValue",10142,"Value") then
        -- g_showListTips()
        g_openTips(string.format( g_getStrById(1865),g_tab("TAB_GlobleValue",10142,"Value") ))
        return 
    end
    g_openDlgWithName("UIRechargeTitle",DlgManager._ui,{selectPage = 3},9999)
end


function UIRisks:showTips()
    if RechargeCache.risksVip then
       self.nodes.Text_not_active_1:hide()
       self.nodes.Text_activate_1:show()
    else
        self.nodes.Text_not_active_1:show()
        self.nodes.Text_activate_1:hide()
    end
    if RechargeCache.risksVip1 then
        self.nodes.Text_not_active_2:hide()
        self.nodes.Text_activate_2:show()
    else
        self.nodes.Text_not_active_2:show()
        self.nodes.Text_activate_2:hide()
    end
    
end

function UIRisks:privilege()
    -- g_openDlgWithName("UIRechargeTitle",DlgManager._ui,{selectPage = 4},9999)
    -- self:close()
    if self.nodes.Panel_privilege_tips:isVisible() then
        self.nodes.Panel_privilege_tips:hide()
    else
        self.nodes.Panel_privilege_tips:show()    
    end
    self:showTips()
end

function UIRisks:openHelp( ... )
    g_openDlgWithName("UIRule",nil,{14})
end

function UIRisks:getNowData()
	local datas = {}
	local scaleNum = 60 / g_tab("TAB_GlobleValue",13,"Value")
	local levelData = ChapterCache.getLevelDataByChapterId(ChapterCache.nowChapter)
	local MaxLevel = math.max(ChapterCache.MaxLevel,1)
	for i=1,MaxLevel do
		local u_ResDrop = g_tab("TAB_Level",i,"u_ResDrop")
		for k,m in ipairs(u_ResDrop) do
			local itemId = m[1]
			if itemId == 8003 then
				local itemNum = m[2] * scaleNum
				datas[itemId] = datas[itemId] or 0
				datas[itemId] = datas[itemId] + itemNum
			end
		end
	end

	local datasI = {}
	for k,v in pairs(datas) do
		local t = {
			id = k,
			num = v,
		}
		table.insert(datasI,t)
	end
	table.sort( datasI,function (a,b)
		return a.id < b.id
	end)
	return datasI
end


function UIRisks:update()
	local vip = g_getPlayerVipLevel()
	-- self.Button_gobuy:setVisible(vip<2)
	-- self.Button_gobuy1:setVisible(vip<4)
	-- if vip>=2 then
	-- 	self.Text_PrivilegeNot:setString(g_getStrById(68))
	-- 	self.Text_PrivilegeNot:setColor(cc.c3b(48,177,139))
	-- else
	-- 	self.Text_PrivilegeNot:setString(g_getStrById(69))
	-- 	self.Text_PrivilegeNot:setColor(cc.c3b(0x7E,0x82,0x8D))
	-- end

	-- if vip>=4 then
	-- 	self.Text_ReceiveNot:setString(g_getStrById(68))
	-- 	self.Text_ReceiveNot:setColor(cc.c3b(48,177,139))
	-- else
	-- 	self.Text_ReceiveNot:setString(g_getStrById(69))
	-- 	self.Text_ReceiveNot:setColor(cc.c3b(0x7E,0x82,0x8D))
	-- end

	-- local hour,min,sec,_type = AdventureCache.getAdentureTime()
	-- if hour and min and sec then
	-- 	local strTime = string.format("%02d:%02d:%02d'", hour, min, sec)
	-- 	if _type == 3 then
	-- 		self.Text_doublenotice:setString(g_getStrById(1366).." : "..strTime)
	-- 		self.Text_doublenotice:setColor(cc.c3b(0x31, 0xDA, 0x68))
	-- 	else
	-- 		self.Text_doublenotice:setString(g_getStrById(1365).." : "..strTime)
	-- 		self.Text_doublenotice:setColor(cc.c3b(0xFF, 0xBF, 0x00))
	-- 	end
	
		
    -- end
    
    if #self.timeTable ~= 0 then
        for i,v in ipairs(self.timeTable) do
            -- dump()
            if  v.time then
                v:setString(g_getLeaveTimeH(v.time - g_server_time + g_init_zone_time))
            end
        end
    end
	if #self.barTable ~= 0 then
        for i,v in ipairs(self.barTable) do
            -- dump((v.time - g_now_time())/v.LastTime)
            if  v.time then
                v:setPercent(100 * (1-(v.time - g_server_time + g_init_zone_time)/v.LastTime))
            end
        end
    end
    if #self.TextCost ~= 0 then
        for i,v in ipairs(self.TextCost) do
            -- dump(v.time)
            if v.time then
                local time2  = self:getLeaveTimeH(v.time - g_server_time + g_init_zone_time) 
                if time2 > #v.sp then
                    time2 = #v.sp
                end
                local t = #v.sp - time2
                if t == 0 then
                    t = 1
                end
                v:setString(v.sp[t][3])
            end
            
        end
    end
end

function UIRisks:gobuyFunc()
	self:close()
	g_openDlgWithName("UIVip")
end

function UIRisks:chooseTypeFunc(sender)
	for i=1,2 do
		self.btn[i]:setBright(false)
	end
	sender:setBright(true)
	local name = sender:getName()
	if name == "Button_RiskTask" then
		self.choosePage = 1
		self.Button_Refurbish:setVisible(self.refreshcount > 0)
		self.Button_free:setVisible(self.refreshcount == 0)
		self.Text_Countdown:show()
		
	elseif name == "Button_AidTask" then
		self.choosePage = 2
		self.Button_Refurbish:hide()
		self.Text_Countdown:hide()
		self.Button_free:hide()
	end
	self:updateCenterBoard()
end


function UIRisks:getInfoByPos(pos)
	local adventureInfo
	if self.choosePage == 1 then
		adventureInfo = AdventureCache.getMyAdventureList()
		for k,v in pairs(adventureInfo) do
			if v.index == pos then
				return v
			end
		end
		
	else
		adventureInfo = AdventureCache.getOtherAdventureList()
		return adventureInfo[pos]
	end
end

function UIRisks:updateCenterBoard()
	
	--礼包
    -- local percent = g_player.adventure_star/30*100
    self.Text_risk_value_num:setString(ItemCache.getItemCount(8003).."/".. g_tab("TAB_RoleExp",g_player.lv,"RiskValueLimit"))
	self.LoadingBar_risk_value:setPercent(100 *ItemCache.getItemCount(8003)/g_tab("TAB_RoleExp",g_player.lv,"RiskValueLimit"))
end

function UIRisks:setList()
    self.timeTable = {}
    self.barTable = {}
    self.TextCost = {}
    self:stopAllActions()
    self.ListView_chapter_reward:removeAllChildren()
    -- table.sort( AdventureCache.AdventureList,function(a,b)
    --     return g_sort_table_max(a,b,{"Quality","starttime"})
    -- end )
    local starRisks = {}
    local complete = {}
    local notStarRisks = {}
    local task = {}
    for i,v in ipairs(AdventureCache.AdventureList) do
        if v.complete == 1 then
            table.insert( complete,v )
        elseif v.starttime ~= 0 then
            table.insert( starRisks,v )
        else
            table.insert( notStarRisks,v )
        end
    end
    table.sort( complete,function(a,b)
        return g_sort_table_max(a,b,{"Quality"})
    end )
    table.sort( starRisks,function(a,b)
        return g_sort_table_max(a,b,{"starttime"})
    end )
    table.sort( notStarRisks,function(a,b)
        return g_sort_table_max(a,b,{"Quality"})
    end )
    
    for i,v in ipairs(complete) do
        table.insert( task,v )
    end

    for i,v in ipairs(notStarRisks) do
        table.insert( task,v )
    end

    for i,v in ipairs(starRisks) do
        table.insert( task,v )
    end
    if #task == 0 then
        self.Image_no_list:show()
    else
        self.Image_no_list:hide()    
    end

    local args = {
        parentUI = self, -- 父节点
        listView = self.ListView_chapter_reward, -- 列表
        num = 1, --每行多少列
        datas = task, --所有数据
        item = self.Panel_get_item, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #task, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 8 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    g_createListViewItemNew(args)
    
    -- g_createListViewItem(self,self.ListView_chapter_reward,1,task,self.Panel_get_item,handler(self,self.updateItem),#task)
end

function UIRisks:updateItem(item)
    local data = item.data
    local taskData = g_tab("TAB_AdventureMission",data.configid)
    local Image_mission = g_seekWidgetByName(item,"Image_mission")
    local Text_risks_des = g_seekWidgetByName(item,"Text_risks_des")
    local Button_get = g_seekWidgetByName(item,"Button_get",handler(self,self.taskGet))
    local Button_takeover = g_seekWidgetByName(item,"Button_takeover",handler(self,self.takeover))
    if not Button_takeover then
        Button_takeover = Button_takeover or g_seekWidgetByName(item,"Button_takeover_"..item.index)
    end
    Button_takeover:setName("Button_takeover_"..item.index)
    local Button_speed = g_seekWidgetByName(item,"Button_speed",handler(self,self.speed))
    local Image_offline_bg = g_seekWidgetByName(item,"Image_offline_bg")
    local LoadingBar_offline = g_seekWidgetByName(item,"LoadingBar_offline")
    local Text_offline_time = g_seekWidgetByName(item,"Text_offline_time")
    local Image_cost_icon = g_seekWidgetByName(item,"Image_cost_icon")
    local Text_cost_num = g_seekWidgetByName(item,"Text_cost_num")
    local time = data.starttime + taskData.LastTime*3600 
    data.time = time
    Button_get.data = data
    Button_takeover.data = data
    Button_speed.data = data
    local ListView_reward = g_seekWidgetByName(item,"ListView_reward")
    local Text_mission_name = g_seekWidgetByName(item,"Text_mission_name")
    local Panel_risks_cost = g_seekWidgetByName(item,"Panel_risks_cost")
    local Image_risks_icon = g_seekWidgetByName(item,"Image_risks_icon")
    local Text_risks_cost_num = g_seekWidgetByName(item,"Text_risks_cost_num")
    if data.starttime == 0 then
        Panel_risks_cost:show()
        Image_offline_bg:hide()
    else
        Panel_risks_cost:hide()  
        Image_offline_bg:show() 
        table.insert( self.timeTable,Text_offline_time )
        table.insert( self.barTable, LoadingBar_offline )
        table.insert( self.TextCost, Text_cost_num )
        -- LoadingBar_offline:setPercent(100 *time/taskData.LastTime*3600)
    end
    Text_offline_time.time = time
    LoadingBar_offline.LastTime = taskData.LastTime*3600
    LoadingBar_offline.time = time
    Text_cost_num.time = time
    if time > 0 and data.starttime ~= 0 then
        Button_speed:show()
        Button_get:hide()
        Button_takeover:hide()
        local time2  = self:getLeaveTimeH(time - g_server_time) 
        Text_cost_num.sp = taskData.u_SpeedUp
        -- Text_cost_num.time = time
        if time2 > #taskData.u_SpeedUp then
            time2 = #taskData.u_SpeedUp
        end
        print("________________",time2 )
        local t = #taskData.u_SpeedUp - time2
        if t == 0 then
            t = 1
        end
        Text_cost_num:setString(taskData.u_SpeedUp[t][3])

        -- dump(taskData.u_SpeedUp)
        g_loadTextureByCode(Image_cost_icon,"res/icon/Item/item_"..taskData.u_SpeedUp[t][2]..".png",self)
    elseif    data.starttime == 0 then
        Button_speed:hide()
        Button_get:hide()
        Button_takeover:show()
    end    
    if  data.complete == 1 then    
        Button_speed:hide()
        Button_get:show()
        Button_takeover:hide()
        Image_offline_bg:hide()
        Panel_risks_cost:hide()
        self:remReddot(Button_get)
        self:addReddot(self.__cname, Button_get, -10, -6, AdventureCache.reddotRisksStage, 1, item.data.id)
        self.Button_oneclick:show() 
    end
    if string.find(FAXINGNAME,"obt") then
        Text_mission_name:setString(taskData.s_Name.."["..g_getStrById(self.des[taskData.Quality+1]).."]")
    else
        Text_mission_name:setString(taskData.s_Name.."【"..g_getStrById(self.des[taskData.Quality+1]).."】")
    end
    Image_mission:loadTexture(self.image[taskData.Quality+1],1)
    g_loadTextureByCode(Image_risks_icon,"res/icon/Item/item_"..taskData.u_NeedAdventure[1]..".png",self)

    local myr = ItemCache.getItemCount(8003)
    if myr >= taskData.u_NeedAdventure[2]* self.needCost then
        Text_risks_cost_num:setColor(cc.c3b(255,255,255))
    else
        Text_risks_cost_num:setColor(cc.c3b(255,96,96))
    end
    Text_risks_cost_num:setString(taskData.u_NeedAdventure[2] * self.needCost)

    -- local dropItem = g_tab("TAB_Drop",taskData.Reward)
    local dropItem = {}
    for i,v in ipairs(g_tabSrc("TAB_Drop")) do
        if v.DropID == taskData.Reward then
           table.insert( dropItem, v )
        end
    end
    ListView_reward:removeAllItems()
    for i,v in ipairs(dropItem) do
        local cell = self.Panel_goods:clone()
        local itemData = {}
        itemData.configid = v.DropItemID
        itemData.count = v.MinDropNum
        itemData.star = g_tab("TAB_Item",itemData.configid,"Star")
        local nitme = G_ItemAll:icon({configid = itemData.configid,netData = itemData})
        cell:addChild(nitme)
        g_showItemTips(cell,{configid = itemData.configid,netData = itemData})
        ListView_reward:pushBackCustomItem(cell)
    end
    if item.index == #item.allDatas then
        self:showReddot()
    end
end

function UIRisks:onExit( ... )
   
end

function UIRisks:getLeaveTimeH(leaveSecond)
	local newHour = math.floor(leaveSecond/3600)
	if leaveSecond < 0 then
		newHour = 0
	end
	
	return newHour
end

function UIRisks:taskGet(sender)
    local reader = adventure_pb.MSG_ADVENTURE_AWARD_REQ()
    reader.id:append(sender.data.id)
    NetWorkManager.sendMsg(msg_pb.MSGID_ADVENTURE_AWARD_REQ,reader)
end

function UIRisks:takeover(sender)
    local data = sender.data
    local taskData = g_tab("TAB_AdventureMission",data.configid)

    if ItemCache.getItemCount(taskData.u_NeedAdventure[1]) < taskData.u_NeedAdventure[2] * self.needCost then
        -- g_showItemNotEnough(taskData.u_NeedAdventure[1])
       
        g_openTips(string.format(g_getStrById(312),g_tab("TAB_Item",taskData.u_NeedAdventure[1],"s_Name")))
        g_main_task_id = 0
        g_closeDlgWithName("UIWeakGuide")
        return 
    end

    g_openDlgWithName("UIRisksDispatch",nil,{data = data})
end

function UIRisks:speed(sender)
    local data = sender.data
    local taskData = g_tab("TAB_AdventureMission",data.configid)
    local time2  = self:getLeaveTimeH(data.time - g_server_time) 
    time2 = math.min(time2,#taskData.u_SpeedUp)
    local t = #taskData.u_SpeedUp - time2
    if t == 0 then
        t = 1
    end
    dump(taskData.u_SpeedUp[t])

    if ItemCache.getItemCount(taskData.u_SpeedUp[t ][2]) < taskData.u_SpeedUp[t][3] then
        g_showItemNotEnough(taskData.u_SpeedUp[t][2])
        return 
    end
    -- MSGID_ADVENTURE_SPEEDUP_REQ
    local reader = adventure_pb.MSG_ADVENTURE_SPEEDUP_REQ()
    reader.id = data.id
    NetWorkManager.sendMsg(msg_pb.MSGID_ADVENTURE_SPEEDUP_REQ,reader)

end


function UIRisks:sureReset( )
	if self.refreshcount and self.refreshcount <= 0 and ItemCache.getItemCount(1006) == 0 then
		if ItemCache.getItemCount(8002) < g_tab("TAB_GlobleValue", 10036, "Value") then
			g_showItemNotEnough(8002)
			return 
		end
	end
	NetWorkManager.sendMsg(msg_pb.MSGID_ADVENTURE_RENOVAT_REQ)
end

function UIRisks:oneKey()
    local reader = adventure_pb.MSG_ADVENTURE_AWARD_REQ()
    local id = {}
    for i,v in ipairs(AdventureCache.AdventureList) do
        if v.complete == 1 then
            reader.id:append(v.id)
            table.insert( id,v.id )
        end
    end
    if #id ~= 0 then
        NetWorkManager.sendMsg(msg_pb.MSGID_ADVENTURE_AWARD_REQ,reader)
    else
        g_showTipsById(1030)    
    end
    
end

--刷新任务按钮
function UIRisks:refrushFunc()	
	local adventureInfo = AdventureCache.AdventureList
	local startNum = 0
	local isHaveThreeStar = false
    for i,v in pairs(adventureInfo) do
        if v.starttime == 0 then
            local starSum = g_tab("TAB_AdventureMission", v.configid, "Quality")
		    if starSum>=3  then
                isHaveThreeStar = true
            end
           
        end
		
		
	end

	if startNum == 5 then
		g_showTipsById(920)
		return 
	end

	if isHaveThreeStar then
		g_openDlgWithName("UISureAgain"):setData(g_getStrById(772),handler(self,self.sureReset),nil,1)
	else
		self:sureReset()
	end

end

function UIRisks:openDlgFunc()
	g_openDlgWithName("UIChat")
	self:closeFunc()
end


function UIRisks:updateTime()
	local hour = tonumber(os.date("%H", g_server_time))
	local min = tonumber(os.date("%M", g_server_time))
	local strTime = string.format("%02d:%02d", 24-hour-1, 60-min)
	local str = string.format(g_getStrById(888), strTime)
	self.Text_Countdown:setString(str)
end

function UIRisks:drawUI()
    -- if self.refreshcount <=0 and ItemCache.getItemCount(1006) <=0 then
    --     self.Button_refresh:show()
    --     self.Button_refresh_cost:hide()

    --     self.Text_refresh_num:setString(g_tab("TAB_GlobleValue", 10036, "Value"))
    --     self.Text_cost_coin:setString(g_getBigNumString(ItemCache.getItemCount(8002)))  
    --     g_loadTextureByCode(self.Image_refresh_icon,"res/icon/Item/item_8002.png") 
    --     g_loadTextureByCode(self.Image_cost_coin,"res/icon/Item/item_8002.png") 
    -- else
    --     if self.refreshcount >0 then
    --         self.Button_refresh:show()
    --         self.Button_refresh_cost:hide()   
    --         self.Text_refresh_num:setString(1)
    --         self.Text_cost_coin:setString(g_getBigNumString(ItemCache.getItemCount(1006)))
    --         g_loadTextureByCode(self.Image_refresh_icon,"res/icon/Item/item_1006.png")
    --         g_loadTextureByCode(self.Image_cost_coin,"res/icon/Item/item_1006.png")   
    --     else
    --         self.Button_refresh:hide()
    --         self.Button_refresh_cost:show()   
            
    --         if ItemCache.getItemCount(1006) >0 then
    --             self.Text_refresh_num:setString(1)
    --             self.Text_cost_coin:setString(g_getBigNumString(ItemCache.getItemCount(1006)))
    --             g_loadTextureByCode(self.Image_refresh_icon,"res/icon/Item/item_1006.png")
    --             g_loadTextureByCode(self.Image_cost_coin,"res/icon/Item/item_1006.png")   

    --         else
    --             self.Text_refresh_num:setString(g_tab("TAB_GlobleValue", 10036, "Value"))
    --             self.Text_cost_coin:setString(g_getBigNumString(ItemCache.getItemCount(8002)))  
    --             g_loadTextureByCode(self.Image_refresh_icon,"res/icon/Item/item_8002.png") 
    --             g_loadTextureByCode(self.Image_cost_coin,"res/icon/Item/item_8002.png")   
                
    --         end    
    --     end
       
       
    -- end
    if self.refreshcount >0 then
        self.Button_refresh:show()
        self.Button_refresh_cost:hide()   
        self.Text_refresh_num:setString(1)
        self.Text_cost_coin:setString(g_getBigNumString(ItemCache.getItemCount(1006)))
        g_loadTextureByCode(self.Image_refresh_icon,"res/icon/Item/item_1006.png",self)
        g_loadTextureByCode(self.Image_cost_coin,"res/icon/Item/item_1006.png",self)
    else
        self.Button_refresh:hide()
        self.Button_refresh_cost:show()   
        if ItemCache.getItemCount(1006) >0 then
            self.Text_refresh_num:setString(1)
            self.Text_cost_coin:setString(g_getBigNumString(ItemCache.getItemCount(1006)))  
            g_loadTextureByCode(self.Image_refresh_icon,"res/icon/Item/item_1006.png",self)
            g_loadTextureByCode(self.Image_cost_coin,"res/icon/Item/item_1006.png",self)
        else
            self.Text_refresh_num:setString(g_tab("TAB_GlobleValue", 10036, "Value"))
            self.Text_cost_coin:setString(g_getBigNumString(ItemCache.getItemCount(8002)))  
            g_loadTextureByCode(self.Image_refresh_icon,"res/icon/Item/item_8002.png",self)
            g_loadTextureByCode(self.Image_cost_coin,"res/icon/Item/item_8002.png",self)
        end          
    end


   

end

function UIRisks:updateDrawEffect(id,starttime)
    for i,v in ipairs(self.ListView_chapter_reward.cells) do
        if v and v ~= "nil" and v.data.id == id then
            v.data.starttime = starttime
            self:updateItem(v)
            self:updateItemColor()
            local Panel_effect_rush = g_seekWidgetByName(v,"Panel_effect_rush")
            local effect =  GameEffect.createEffect(self,4, 108)
            effect:addTo(Panel_effect_rush)
            effect:setAnimation(0,"animation",false)
            effect:setPosition(Panel_effect_rush:getContentSize().width/2,Panel_effect_rush:getContentSize().height/2)
        end
    end
end

function UIRisks:updateItemColor()
    for i,v in ipairs(self.ListView_chapter_reward.cells) do
        if v and v ~= "nil" then
            local Text_risks_cost_num = g_seekWidgetByName(v,"Text_risks_cost_num")
            local myr = ItemCache.getItemCount(8003)
            local taskData = g_tab("TAB_AdventureMission",v.data.configid)
            if myr >= taskData.u_NeedAdventure[2]* self.needCost then
                Text_risks_cost_num:setColor(cc.c3b(255,255,255))
            else
                Text_risks_cost_num:setColor(cc.c3b(255,96,96))
            end
        end
    end
end

function UIRisks:onMessage(msgId,reader)
    self:updateCenterBoard()
	if msgId == msg_pb.MSGID_ADVENTURE_LIST_RESP then--主动请求
		if reader.returncode == 0 then
            self.refreshcount = reader.refreshcount
            self:drawUI()
		end
	elseif msgId == msg_pb.MSGID_ADVENTURE_RENOVAT_RESP then  --钻石刷新
		if reader.returncode == 0 then
            self.refreshcount = reader.refreshcount
            dump(self.refreshcount)

            self:drawUI()
            self:setList()
		end
	elseif msgId == msg_pb.MSGID_ADVENTURE_STATUS_RESP then--冒险状态切换
	
	elseif msgId == msg_pb.MSGID_ADVENTURE_AWARD_RESP then--领取冒险奖励
        if reader.returncode == 0 then
            local award = {}
            for i,v in ipairs(reader.award) do
                local data = {}
                data.configid = v.configid
                data.count = v.count
                table.insert( award,data )
            end
            local ids = {}
			for i,v in ipairs(reader.id) do
				ids[i] = v
            end
            self:removeByid(ids)
            g_openDlgWithName("UIReward",nil,award)
            -- for i,v in ipairs(AdventureCache.AdventureList) do
            --     print("____________________________",v.id,reader.id)
			-- 	if reader.id == v.id then
					
			-- 		table.remove( AdventureCache.AdventureList, i )
			-- 	end
			-- end
            self:setList()
            if AdventureCache.reddotRisks() then
                self.Button_oneclick:show()
                self:addReddot(self.__cname, self.Button_oneclick, -10, -6, AdventureCache.reddotRisks, 1, nil, nil, 'noinsert')
            else
                self.Button_oneclick:hide()
                self:remReddot(self.Button_oneclick)
            end
            -- self:showReddot()
            self:drawUI()
		end
	elseif msgId == msg_pb.MSGID_ADVENTURE_STAR_AWARD_RESP then--领取星星宝箱奖励
		
	elseif msgId == msg_pb.MSGID_ADVENTURE_START_RESP then--发起冒险
        if reader.returncode == 0 then
            g_showTipsById(967)
            self:updateDrawEffect(reader.id,reader.starttime)
            -- self:setList()
            
        end
    elseif msgId == msg_pb.MSGID_ADVENTURE_SPEEDUP_RESP then
        if reader.returncode == 0 then
            local reader2 = adventure_pb.MSG_ADVENTURE_AWARD_REQ()
            -- for i,v in ipairs(reader.id) do
            --     dump(v)
            -- printLog(reader.id)
            local id = reader.id
            -- for i,v in ipairs(id) do
            --     dump(v)
            -- end
            dump(id)
            reader2.id:append(id)
            -- end
            
            NetWorkManager.sendMsg(msg_pb.MSGID_ADVENTURE_AWARD_REQ,reader2)

            
            -- self:setList()
        end
    elseif msgId == msg_pb.MSGID_PLAYER_UPDATE_RESP then
        if GAME_NAME == "xiyou" then
            self.Text_coins_num_1:setString(g_getBigNumString(g_player.diamond))
        end
	end
	
end

function UIRisks:removeByid(ids)
	for i,v in ipairs(ids) do
		self:removeMail(v)
	end
end
function UIRisks:removeMail(id)
	table.removebyvalue(AdventureCache.AdventureList,self:getInfo(id))
end
function UIRisks:getInfo(id)
	for i,v in ipairs(AdventureCache.AdventureList) do
		if v.id == id then
			return v
		end
	end
end

function UIRisks:closeFunc()
	self:close()
end


function UIRisks:onExit()
    if g_manager:find("UIHookFunction") then
	   g_manager:find("UIHookFunction"):DrawUI()
    end
end

-- function UIRisks:onMessage(msgId,reader)
--     if msg_pb.MSGID_ADVENTURE_START_RESP == msgId then
--         if condition then
--             -- body
--         end
--     end

-- end
return UIRisks