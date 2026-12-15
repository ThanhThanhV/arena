--用来计算成就是否完成和更新成就状态
local UITaskData = class("UITaskData")

function UITaskData:ctor()
    self.taskData = {}
    self.achieveTask = {}
    self.completeAchievel = {}
    self.completeTask = {}
    self.isAchieve = false
    self.isEveryTask = false
    self.cacheData = UserDataCache.playinfo.taskData
    for i,v in ipairs(g_tabSrc("TAB_Mission")) do
        if v.Type == 0 then

        else
            table.insert(self.achieveTask,v)
        end
    end
    self:setState()
    self:setAchieveTask()
    
    -- self:setAchieveTaskKillMoster()
end

function UITaskData:setState ()
    local tab = {
        self:setAchieveTaskKillMosterProcess(),
        self:setAchieveTaskSynthesisterProcess(),
        self:setAchieveTaskAttackProcess(),
        self:setAchieveTaskGoldProcess(),
        self:setAchieveTaskChapterProcess(),
        self:setAchieveTaskEliteChapterProcess(),
        self:setAchieveTaskGreenTechnologyProcess(),
        self:setAchieveTaskBaowuProcess(),
        self:setAchieveTaskTowerBaseLvProcess(),
        self:setAchieveTaskTowerLvProcess(),
        self:setAchieveTaskMaxlevelProcess(),
        self:setAchieveTaskTowerStarProcess(),
        self:setAchieveTaskTowerProcess()
    }
    for i,v in ipairs(tab) do
        local isAchieve = 0
        UserDataCache.playinfo.taskData[i+4].process = v
        if v>g_tab("TAB_Mission",self.cacheData[i+4].taskId,"ConditionNumberN")  then
            if UserDataCache.playinfo.taskData[i+4].state == 2 then
                -- dump(UserDataCache.playinfo.taskData[i+4])
               
            else
                UserDataCache.playinfo.taskData[i+4].state = 1
                isAchieve = 1
            end
        else
            
        end
        table.insert( self.completeAchievel,isAchieve )
    end
end

function UITaskData:getInstance()
    if self.instance == nil then
        self.instance = UITaskData.new()
    end
    return self.instance
end

function UITaskData:setAchieveTask()
    self.cacheData = table.clone(UserDataCache.playinfo.taskData)
    local aa = {}
    dump(self.taskData)
    for i = 1,#self.achieveTask do
        local a = i+1
        if a > #self.achieveTask then
            a = i
        end
        if self.achieveTask[i].Condition ~= self.achieveTask[a].Condition then
            table.insert( aa,self:getAllDataByType(self.achieveTask,self.achieveTask[i].Condition))
        end
        if  not self.achieveTask[i+1] then
            table.insert( aa,self:getAllDataByType(self.achieveTask,self.achieveTask[i].Condition))
        end
        
    end
    local bb = {}
    
    for b=1,#aa do
        for i,v in ipairs(self.cacheData) do
            for k,p in ipairs(aa[b]) do
                if v.taskId == p.id then
                    -- if v.state == 2 then
                    --     local x 
                    --     if x + 1 >= #aa[b] then
                    --         x = #aa[b]
                    --     end
                    --     table.insert(bb,aa[b][x])
                    -- else
                        table.insert(bb,p)
                    -- end
                    
                end
            end
           
        end
    end
    self.taskData = bb
    return self.taskData
end

function UITaskData:getAchieveTask()
    return self.taskData
end
--杀小兵个数
function UITaskData:setAchieveTaskKillMosterProcess()
    -- self.cacheData[5].process = UserDataCache.playinfo.totalKillNormalMonsterCount
    
    -- if UserDataCache.playinfo.totalKillNormalMonsterCount >= g_tab("TAB_Mission",self.cacheData[5].taskId,"ConditionNumberN") then
    --     UserDataCache.playinfo.taskData[5].state = 1
    -- end

    return UserDataCache.playinfo.totalKillNormalMonsterCount
end
--累计合成炮台数
function UITaskData:setAchieveTaskTowerProcess( ... )
    return UserDataCache.playinfo.totalCompurseTowerConunt
end
--最大通关数
function UITaskData:setAchieveTaskMaxlevelProcess( ... )
    return UserDataCache.playinfo.myMaxlevelId
end
--已通过章节数
function UITaskData:setAchieveTaskChapterProcess( ... )
    if UserDataCache.playinfo.myMaxlevelId > 1800   then
        return 16
    end
    local lv = UserDataCache.playinfo.mylevelId
    local chapter = g_tab("TAB_Level",lv,"Level")
    print("---------------",chapter,lv)
    return chapter - 1
end
--已完成精英关卡数
function UITaskData:setAchieveTaskEliteChapterProcess( ... )
    return 0
end
--自动合成
function UITaskData:setAchieveTaskSynthesisterProcess( ... )
    return 0
end
--双倍攻击
function UITaskData:setAchieveTaskAttackProcess( ... )
    return 0
end
--双倍攻击
function UITaskData:setAchieveTaskGoldProcess( ... )
    return 0
end
--绿色科技
function UITaskData:setAchieveTaskGreenTechnologyProcess( ... )
    local data = UserDataCache.getAllTechnology()
    if #data == 0 then
        return 0
    end
    local num = 0
    for i,v in ipairs(data) do
        if v.type == 3 then
            num = num + 1
        end
    end

    return num
end
--宝物等级
function UITaskData:setAchieveTaskBaowuProcess( ... )
    local data = UserDataCache.getSlugData()
    if #data == 0 then
        return 0
    end
    local num = 0
    local task = g_tab("TAB_Mission",self.cacheData[12].taskId,"ConditionNumberN")
    for i,v in ipairs(data) do
        if v.lv == task then
            num = num + 1
        end
    end

    return num

end
--炮塔建造器等级
function UITaskData:setAchieveTaskTowerBaseLvProcess( ... )
    return UserDataCache.playinfo.towerBaseLv
end
--拥有多少个多少级炮塔
function UITaskData:setAchieveTaskTowerLvProcess( ... )
    -- body
    local task = g_tab("TAB_Mission",self.cacheData[14].taskId,"ConditionNumberN")
    local data = {UserDataCache.playinfo.towers,UserDataCache.playinfo.downtowers}
    local num = 0
    for i,v in ipairs(data) do
        for k,m in ipairs(v) do
            if m.id~=0 and m.lv >= task then
                num = num + 1
            end
        end
        
    end
    return num
end
--拥有多少个多少星炮塔
function UITaskData:setAchieveTaskTowerStarProcess( ... )
    local data = UserDataCache.playinfo.heroStar
    local task = g_tab("TAB_Mission",self.cacheData[16].taskId,"ConditionNumberN")
    print(task)
    local num = 0
    for i,v in ipairs(data) do
        for k,m in ipairs(v) do
            if m.star >= task then
                num = num + 1
            end
        end
        
    end
    return num
end

function UITaskData:getAllDataByType(data,type)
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



--更新任务状态 任务ID 支持2维数组
function UITaskData:upDateTaskState(data)
    --data 格式为{index = 1,taskId = 5} 
    if data[1] and data[1].index then
        for i,v in ipairs(data) do
            UserDataCache.playinfo.taskData[v.index+4].state = 0
            print(math.fmod( v.item.id, 10 ) == 4)
            -- dump(UserDataCache.playinfo.taskData[v.index])
            if math.fmod( v.item.id, 10 ) == 4 then
                UserDataCache.playinfo.taskData[v.index+4].state = 2
                
            else
                UserDataCache.playinfo.taskData[v.index+4].taskId =  v.item.id + 1
            end
        end
    else
        UserDataCache.playinfo.taskData[data.index+4].state = 0
        if math.fmod(data.taskId,10) == 4 then
            UserDataCache.playinfo.taskData[data.index+4].state = 2
        else
            UserDataCache.playinfo.taskData[data.index+4].taskId = data.taskId + 1
        end
        
    end
    self:setState()
    self:setAchieveTask()
end

function UITaskData:erevyTaskState()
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
    GameUserDefault.setDayCache("everyDay",everyDay)

    local key = {"Boss","getTower","videoTimes","everyDayTimes"}

    for i,v in ipairs(everyDay) do
        local isConTask = 0
        local process = self.everyDayTask[key[i]].process
        local state = self.everyDayTask[key[i]].state
        if process >=allTask[i].ConditionNumberN and state == 1  then
            isConTask = 1
        end
        table.insert( self.completeTask,isConTask )
    end    
    for i,v in ipairs(self.completeTask) do
        if v==1 then
            self.isEveryTask = true
        else
            self.isEveryTask = false    
        end
    end
    return self.isEveryTask
end

function UITaskData:erevyTaskRedPoint()
    for i,v in ipairs(self.completeTask) do
        if v==1 then
            self.isEveryTask = true
        else
            self.isEveryTask = false    
        end
    end
    return self.isEveryTask
end

function UITaskData:achieveTaskRedPoint()
    for i,v in ipairs(self.completeAchievel) do
        if v==1 then
            self.isAchieve = true
        else
            self.isAchieve = false    
        end
    end
    return self.isAchieve
end

function UITaskData:taskRedPoint ()
    if self:erevyTaskRedPoint() or self:erevyTaskRedPoint() then
        return true
    end

    return false
end

return UITaskData