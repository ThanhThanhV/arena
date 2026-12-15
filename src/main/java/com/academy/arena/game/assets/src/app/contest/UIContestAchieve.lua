local UIContestAchieve = class("UIContestAchieve",UIBase)

function UIContestAchieve:onInit()
	self.csbPath = "res/ccs/UIContestAchieve.csb"
	self:createNode()
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.Button_warjournal = g_seekWidgetByName(self._root,"Button_warjournal",handler(self,self.showPerson))
	self.Button_myjournal = g_seekWidgetByName(self._root,"Button_myjournal",handler(self,self.showTeam))
	self.Text_warjournal = g_seekWidgetByName(self._root,"Text_warjournal")
	self.Text_myjournal = g_seekWidgetByName(self._root,"Text_myjournal")
	self.ListView_journal = g_seekWidgetByName(self._root,"ListView_journal")
	self.Panel_list = g_seekWidgetByName(self._root,"Panel_list")
	self.Panel_item = g_seekWidgetByName(self._root,"Panel_item")
	self.selectType = 1
	self:initData()
	self:showPerson()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_67.png",self)
	self:addReddot(self.__cname,self.Button_warjournal,-8,-8,ContestCache.personPush)
	self:addReddot(self.__cname,self.Button_myjournal,-8,-8,ContestCache.teamPush)
	self:showReddot()
end

function UIContestAchieve:initData()
	self.personData = {}
	self.teamData = {}
	for i,v in ipairs(MissionCache.contest) do
		local taskData = g_tab("TAB_UnrealAchievement",v.configid)
		if taskData.GroupiD == 1 then
			table.insert(self.personData,v)
		elseif taskData.GroupiD == 2 then
			table.insert(self.teamData,v)
		end
	end
end

function UIContestAchieve:showPerson( ... )
	self.Button_warjournal:setBright(false)
	self.Button_myjournal:setBright(true)


	self.Text_warjournal:setColor(cc.c3b(113,49,11))
	self.Text_warjournal:disableEffect()

	self.Text_myjournal:setColor(cc.c3b(242,226,176))
	self.Text_myjournal:disableEffect()
	self.selectType = 1
	self:drawPerson()
end

function UIContestAchieve:showTeam( ... )
	self.Button_myjournal:setBright(false)
	self.Button_warjournal:setBright(true)

	self.Text_myjournal:setColor(cc.c3b(113,49,11))
	self.Text_myjournal:disableEffect()

	self.Text_warjournal:setColor(cc.c3b(242,226,176))
	self.Text_warjournal:disableEffect()
	self.selectType = 2
	self:drawTeam()
end

function UIContestAchieve:drawPerson( ... )
-- 	self.personData = {}

	for i,data in ipairs(self.personData) do
		local taskData = g_tab("TAB_UnrealAchievement",data.configid)
		if data.progress >= taskData.Progress and data.status == 0 then
	        data.sort = 3
	    end
	    if data.progress < taskData.Progress then
	        data.sort = 2
	    end
	    if data.status == 1 then
	        data.sort = 1
	    end

	end
	table.sort( self.personData, function (a,b)
		return a.sort > b.sort or a.sort == b.sort and a.configid < b.configid
	end)


	local args = {
	    parentUI = self, -- 父节点
	    listView = self.ListView_journal, -- 列表
	    num = 1, --每行多少列
	    datas = self.personData, --所有数据
	    item = self.Panel_list, -- 需要多次创建的控件
	    updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #self.personData, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 7 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
end

function UIContestAchieve:drawTeam( ... )
-- self.teamData = {}	
	for i,data in ipairs(self.teamData) do
		local taskData = g_tab("TAB_UnrealAchievement",data.configid)
		if data.progress >= taskData.Progress and data.status == 0 then
	        data.sort = 3
	    end
	    if data.progress < taskData.Progress then
	        data.sort = 2
	    end
	    if data.status == 1 then
	        data.sort = 1
	    end

	end
	table.sort( self.teamData, function (a,b)
		return a.sort > b.sort or a.sort == b.sort and a.configid < b.configid
	end)

	local args = {
	    parentUI = self, -- 父节点
	    listView = self.ListView_journal, -- 列表
	    num = 1, --每行多少列
	    datas = self.teamData, --所有数据
	    item = self.Panel_list, -- 需要多次创建的控件
	    updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #self.teamData, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 7 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)
end

function UIContestAchieve:getReward(sender)
	local data = sender.data    
    if data.status == 1 then
        return 
    end
    -- dump(data)
    local reader = mission_pb.MSG_MISSION_GET_REWARD_REQ()
    reader.configid = data.configid
    reader.datatype = data.datatype
    NetWorkManager.sendMsg(msg_pb.MSGID_MISSION_GET_REWARD_REQ,reader)
end

function UIContestAchieve:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_MISSION_GET_REWARD_RESP then
		if reader.returncode == 0 then
			g_award(reader)
			self:initData()
			if self.selectType == 1 then
				self:drawPerson()
			else
				self:drawTeam()
			end
		end
	end
end

function UIContestAchieve:updateItem(item)
	local Text_mission = g_seekWidgetByName(item,"Text_mission")
	local Text_mission_num = g_seekWidgetByName(item,"Text_mission_num")
	local ListView_item_list = g_seekWidgetByName(item,"ListView_item_list")
	local Button_get = g_seekWidgetByName(item,"Button_get",handler(self,self.getReward))
	local Image_get = g_seekWidgetByName(item,"Image_get"):hide()
	local taskData = g_tab("TAB_UnrealAchievement",item.data.configid)
	local data = item.data
	Button_get.data = data

	Text_mission:setString(string.format(taskData.s_Des,taskData.Progress))
    
    Text_mission_num:setString(g_getBigNumString(data.progress).."/"..g_getBigNumString(taskData.Progress))

    if data.progress >= taskData.Progress and data.status == 0 then
        Button_get:show()
        -- Image_complete:hide()
        
        -- Image_share:hide()
    end
    if data.progress < taskData.Progress then
        Button_get:show()
        -- Image_complete:hide()
        
        -- Image_share:hide()
        g_gray(Button_get)
    end
    if data.status == 1 then
        Button_get:hide()
        Image_get:show()
        -- Image_complete:show()
        
        -- Image_share:show()
    end


	local  dataValue= {}
    for k,p in ipairs(g_tabSrc("TAB_Drop")) do
        if p.DropID == taskData.Dropid then
            table.insert( dataValue,p )
        end
    end

	local award = {}
    for i,v in ipairs(dataValue) do
        local data = {}
        data.configid = v.DropItemID
        data.count = v.MinDropNum
        table.insert( award,data )
    end


    for i,v in ipairs(award) do
        local goods = self.Panel_item:clone()
        local nitem = G_ItemAll:icon({configid = v.configid,netData = v})
        goods:addChild(nitem)
        g_showItemTips( goods,{configid = v.configid})
        ListView_item_list:pushBackCustomItem(goods)
    end


end

return UIContestAchieve