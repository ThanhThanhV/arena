--
-- Created by IntelliJ IDEA.
-- User: Administrator
-- Date: 2020/6/10 0010
-- Time: 下午 4:27
-- To change this template use File | Settings | File Templates.
--

--任务
local UITask = class("UITask",UIBase)
local UITaskData = g_requireByDecode("src.app.task.UITaskData")
--初始化ui
function UITask:onInit()
    --csb路径
    self.csbPath = "res/ccs/UITask.csb"
    self:createNode()
    g_manager:find("MapRoad"):lockUI()
    g_seekWidgetByName(self._root,"Button_back",handler(self,self.closeUI))

    self.Button_Task = g_seekWidgetByName(self._root,"Button_Task",handler(self,self.setTask))
    self.Button_Task:loadTextureNormal("common_4.png",1)
    self.Button_Achieve = g_seekWidgetByName(self._root,"Button_Achieve",handler(self,self.setAchieve))

    self.Text_Ingots_num = g_seekWidgetByName(self._root,"Text_Ingots_num")
    self.Text_Gold_num = g_seekWidgetByName(self._root,"Text_Gold_num")
    self.Text_Prestige_num = g_seekWidgetByName(self._root,"Text_Prestige_num")

    self.Button_get = g_seekWidgetByName(self._root,"Button_Get",handler(self,self.oneKeyGet))

    self.Panel_Task = g_seekWidgetByName(self._root,"Panel_Task")
    g_seekWidgetByName(self.Panel_Task,"Image_Get"):hide()

    self.ListView_Task = g_seekWidgetByName(self._root,"ListView_Task")

    self.Text_Task_des = g_seekWidgetByName(self._root,"Text_Task_des")
    self.Text_Task_des:setColor(cc.c3b(255,228,136))
    self.Text_Achieve_des = g_seekWidgetByName(self._root,"Text_Achieve_des")

    self.UITaskData = UITaskData:getInstance()
    
    if self.UITaskData:erevyTaskState() then
        if not self.taskRedPoint then
            g_redPoint(self.Button_Task,"taskRedPoint")
        end
    end
    if self.UITaskData:achieveTaskRedPoint() then
        if not self.achieveRedPoint then
            g_redPoint(self.Button_Achieve,"achieveRedPoint")
        end
    end
    self:setTextNum()
    self.Text_Achieve_des:setColor(cc.c3b(156,125,105))
    self:setListView("task")
end

function UITask:setTextNum()
    --todo 先取缓存的数据 在赋值
    self.Text_Ingots_num:setString(UserDataCache.playinfo.myGem)
    self.Text_Gold_num:setString(UserDataCache.playinfo.myGold)
    self.Text_Prestige_num:setString(UserDataCache.getItemCount(3))
end

function UITask:setTask()
    self:setListView("task")
    self.Button_Achieve:loadTextureNormal("common_5.png",1)
    self.Button_Task:loadTextureNormal("common_4.png",1)
    self.Text_Task_des:setColor(cc.c3b(255,228,136))
    self.Text_Achieve_des:setColor(cc.c3b(156,125,105))

end

function UITask:setAchieve()
    self:setListView("achieve")
    self.Button_Achieve:loadTextureNormal("common_4.png",1)
    self.Button_Task:loadTextureNormal("common_5.png",1)
    self.Text_Achieve_des:setColor(cc.c3b(255,228,136))
    self.Text_Task_des:setColor(cc.c3b(156,125,105))

end

function UITask:setListView(id)
    self.finish = {}
    self.Type = id
    self.ListView_Task:removeAllChildren()
    self.taskData = {}
    self.achieveTask = {}
    self.cacheData = table.clone(UserDataCache.playinfo.taskData)
    -- dump(self.cacheData)
    self.everyDayTask = self:getErveyDataTask()
    -- for i,v in ipairs(self.everyDayTask) do
    --     self.cacheData[i].process = v.process
    --     self.cacheData[i].state = v.state
    -- end
    -- dump(UserDataCache.playinfo.taskData)
    -- dump(self.cacheData)
    for i,v in ipairs(g_tabSrc("TAB_Mission")) do
        if v.Type == 0 then
            table.insert(self.taskData,v)
        else
            table.insert(self.achieveTask,v)
        end
    end
    if id == "task" then
        self.data = self.taskData
    elseif id == "achieve" then
        self.data = self.UITaskData:getAchieveTask()
    end
    local key = {"Boss","getTower","videoTimes","everyDayTimes"}
    local itemArray = {}
    for i,v in ipairs(self.data) do
        local process 
        local state 
        if id == "task" then
            -- for i,v in ipairs(self.everyDayTask) do
            --    if v.process then
            --         process = v.process
            --         state = v.state
            --    end
            -- end
            process = self.everyDayTask[key[i]].process
            state = self.everyDayTask[key[i]].state
            
        else
            process = self.cacheData[i + #self.taskData].process
            state = self.cacheData[i + #self.taskData].state    
        end
        local item = self.Panel_Task:clone()
        local Text_Mission = g_seekWidgetByName(item,"Text_Mission")
        item.i = i
        g_createRichLabelByCopy(Text_Mission,v.s_Des)
        -- Text_Mission:setString(v.s_Des)
        local LoadingBar_Task = g_seekWidgetByName(item,"LoadingBar_Task")
        LoadingBar_Task:setPercent(100* process/v.ConditionNumberN)
        local Text_Task_Schedule = g_seekWidgetByName(item,"Text_Task_Schedule")
        Text_Task_Schedule:setString(process .."/"..v.ConditionNumberN)
        local Image_Status = g_seekWidgetByName(item,"Image_Status")
        Image_Status:loadTexture("ui_task_1.png",1)
        item.index = 100+i
        if process >= v.ConditionNumberN and state == 1 then
            table.insert( self.finish,{item = v,index = i})
            Image_Status:loadTexture("ui_task_2.png",1)
            item.index = 50+i
        end
        if state == 2 then
            Image_Status:loadTexture("ui_task_3.png",1)
            g_seekWidgetByName(item,"Image_Get"):show()
            g_seekWidgetByName(item,"Image_item"):show()
            item.index = 150+i
        end
        local Image_item = g_seekWidgetByName(item,"Image_item")
        g_loadTextureByCode(Image_item,"res/icon/itemBig/item_big_"..v.u_Reward[1]..".png",self)
        -- g_loadTextureByCode(Image_item,"res/icon/itemBig/item_big_2.png")
        
        local Text_item_num = g_seekWidgetByName(item,"Text_item_num")
        Text_item_num:setString("x"..v.u_Reward[2])
        local Image_Get = g_seekWidgetByName(item,"Image_Get")
        UIBase:addTouchEventListenerWithType(item,function()
            if process < v.ConditionNumberN or  state == 2 then
                return 
            end
            self:setTaskState(id,i,v.id)
            self:setListView(id)
            g_seekWidgetByName(item,"Image_Get"):show()
            g_seekWidgetByName(item,"Image_item"):show()
            g_openDlgWithName("UIReward", nil, {{configid = v.u_Reward[1],itemNum = v.u_Reward[2]}})
            UserDataCache.updateItemInfo({configid = v.u_Reward[1],itemNum = v.u_Reward[2]})
            g_manager:find("UIMainHomeTitle"):setRedPoint()
            for k,p in ipairs(self.finish) do
                if i == v.index then
                    table.remove( self.finish,k)
                end
            end
            self:setBtnState()
            self:setTextNum()
            self:setRedPoint()
        end)
        table.insert( itemArray,item )
        -- self.ListView_Task:pushBackCustomItem(item)
    end
    table.sort(itemArray,function(a,b)
        return a.index<b.index
    end)

    for i,v in ipairs(itemArray) do
        self.ListView_Task:pushBackCustomItem(v)
    end

    self:setBtnState()
    -- dump(self.finish)
end

function UITask:setTaskState(_type,index,id)
    local Type = {"Boss","getTower","videoTimes","everyDayTimes"}
    local data = self:getErveyDataTask()
    dump(data)
    if _type == "task" then
       
        data[Type[tonumber(index)]].state = 2
        GameUserDefault.setDayCache("everyDay",data)
        -- self:setListView("task")
    else
        self.UITaskData:upDateTaskState({taskId = id, index= index})    
    end
end

function UITask:setBtnState()
    if next(self.finish) then
        self.Button_get:setEnabled(true)
        self.Button_get:setBright(true)    
    else
        self.Button_get:setEnabled(false)
        self.Button_get:setBright(false)
    end
end

--一键领取
function UITask:oneKeyGet()
    --领取完更新货币数量
    local award = {}
    local num = 0
    for i,v in ipairs(self.finish) do
        num = num + v["item"].u_Reward[2]
    end
    table.insert( award,{configid = self.finish[1]["item"].u_Reward[1],itemNum = num})
    g_openDlgWithName("UIReward", nil, award)
    UserDataCache.updateItemInfos(award)
    if self.Type == "task" then
        for i,v in ipairs(self.finish) do
            self:setTaskState(self.Type,v.index)
        end
    else
        for i,v in ipairs(self.finish) do
            self.UITaskData:upDateTaskState(self.finish)
        end
    end
    self.finish = {}
    -- self:setBtnState()
    self:setListView(self.Type)
    self:setTextNum()
    self:setRedPoint()
end

function UITask:setRedPoint()
    self.UITaskData:setState()
    if not self.UITaskData:erevyTaskState() then
        self.taskRedPoint = g_seekWidgetByName(self.Button_Task,"taskRedPoint")
        if self.taskRedPoint then
            self.taskRedPoint:removeFromParent()
        end
    end
    if not  self.UITaskData:achieveTaskRedPoint() then
        self.achieveRedPoint = g_seekWidgetByName(self.Button_Task,"achieveRedPoint")
        if self.achieveRedPoint then
            self.achieveRedPoint:removeFromParent()
        end
    end
    g_manager:find("UIMainHomeTitle"):setRedPoint()
end
--close界面
function UITask:closeUI()
    g_manager:find("MapRoad"):unlockUI()
    self:close()
end

function UITask:getAllDataByType(data,type)
    local array = {}
    local i = 1
    if data then
        for k, v in ipairs(data) do
            if v.Condition and v.Condition == type then
                array[i] = v
                i = i + 1
            end
        end

        return array
    end
end

function UITask:getErveyDataTask()
    local allTask = g_tabSrc("TAB_Mission")
    local data = {
        Boss = {process = 0,state = 0},
        getTower = {process = 0,state = 0},
        videoTimes = {process = 0,state = 0},
        everyDayTimes = {process = 0,state = 0}
    }
    local everyDay = GameUserDefault.getDayCache("everyDay")
    if not everyDay  then
        everyDay = data
    end
    
    
    if GameUserDefault.getDayCache("getTower") then
        everyDay["getTower"].process = GameUserDefault.getDayCache("getTower").times or 0
    else
        everyDay["getTower"].process =  0
    end
	if GameUserDefault.getDayCache("videoTimes") then
        everyDay["videoTimes"].process = GameUserDefault.getDayCache("videoTimes").times or 0
    else
        everyDay["videoTimes"].process =  0
    end

    if GameUserDefault.getDayCache("Boss") then
        everyDay["Boss"].process = UserDataCache.playinfo.nowDayKillBossCount or 0
    else
        everyDay["Boss"].process =  0
    end
    local Boss = everyDay["Boss"].process
    local getTower = everyDay["getTower"].process
    local videoTimes = everyDay["videoTimes"].process
    local everyDayTimes = 0
    dump(everyDay)
    if Boss >= allTask[1].ConditionNumberN then
        if everyDay and everyDay["Boss"].state == 2 then
            everyDay["Boss"].state = 2
            everyDayTimes = everyDayTimes + 1
        else
            everyDay["Boss"].state = 1
        end
        
    end
    if getTower >=allTask[2].ConditionNumberN  then
        if everyDay and everyDay["getTower"].state == 2 then
            everyDay["getTower"].state = 2
            everyDayTimes = everyDayTimes + 1
        else
            everyDay["getTower"].state = 1
        end
    end
    if videoTimes >= allTask[3].ConditionNumberN then
        if everyDay and everyDay["videoTimes"].state == 2 then
            everyDay["videoTimes"].state = 2
            everyDayTimes = everyDayTimes + 1
        else
            everyDay["videoTimes"].state = 1
        end
    end
    if everyDayTimes > allTask[4].ConditionNumberN then
        if everyDay and everyDay["everyDayTimes"].state == 2 then
            everyDay["everyDayTimes"].state = 2
        else
            everyDay["everyDayTimes"].state = 1
        end
    end
    everyDay["everyDayTimes"].process = everyDayTimes
    -- dump(everyDay)
    GameUserDefault.setDayCache("everyDay",everyDay)
    return everyDay
end

return UITask