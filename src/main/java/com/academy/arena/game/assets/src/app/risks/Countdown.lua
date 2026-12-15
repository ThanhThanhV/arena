--倒计时类
local Countdown = class("Countdown")
function Countdown:ctor()
    self._countDList = {}
end

function Countdown:getInstance()
    if self.instance == nil then
        self.instance = Countdown.new()
    end
    return self.instance
end

function Countdown:star()
    self:startUpdate(self,1)
end

function Countdown:closeTime()
    self:closeUpdate(self)
end

--开启计时器
function Countdown:startUpdate(obj,Times)
    if obj == nil then
        return
    end
    local function update(dt)
        if obj.update then
            obj:update(dt)
        end
    end 
    Times = Times or 0
    self.AllUpdateObj = self.AllUpdateObj or {}
    table.insert(self.AllUpdateObj,obj)
    self.scheduler = cc.Director:getInstance():getScheduler()
    obj.UpdateEvent = self.scheduler:scheduleScriptFunc(update,Times,false)    
end

--获取倒计时标准显示格式  
--@param  时间戳
function Countdown:get_counttime(time)
    if time == nil then
        return ""
    end
    local _day = math.floor(time/86400)
    local _hour = math.floor((time - _day*86400)/3600)
    local _minute = math.floor((time - _day*86400 -_hour*3600)/60)
    local _sec = time - _day*86400 - _hour*3600 - _minute*60
    local _ret = ""
    if _day > 0 then
        return _day.."d "..string.format("%02d", _hour)..":"..string.format("%02d", _minute)..":"..string.format("%02d", _sec)
    end
    
    if _sec > 0 then
        return _sec
    end
    
    -- if _hour > 0 or _minute > 0 or _sec > 0 then
    --     return string.format("%02d", _hour)..":"..string.format("%02d", _minute)..":"..string.format("%02d", _sec)
    -- end
    return _ret
end

--关闭计时器
function Countdown:closeUpdate(obj)
    if obj == nil then
        return
    end
    if obj.UpdateEvent ~= nil then
        -- local scheduler = cc.Director:getInstance():getScheduler()
        self.scheduler:unscheduleScriptEntry(obj.UpdateEvent)         
    else
        print("关闭计时器失败")
    end
end

function Countdown:get_curtimes()
    return os.time() * 1000
end

function Countdown:get_curtimeSe()
    return os.time()
end

--添加计时节点
--@param  字体节点 结束时间 tag 是否需要显示剩余时间字体  结束事件
function Countdown:add(node,index,endTimes,tag,isNeedText,fun)
    if tolua.isnull(node) or endTimes == nil or tag == nil then
        return
    end
    self._countDList[tag] = {}
    self._countDList[tag]._node = node
    self._countDList[tag]._endTimes = endTimes
    self._countDList[tag]._index = index
    if isNeedText ~= nil then
        self._countDList[tag]._isNeedText = isNeedText
    else
        self._countDList[tag]._isNeedText = true
    end
    self._countDList[tag]._fun = fun
end

function Countdown:getEndTimeByTag(tag)
    if self._countDList[tag] then
        return self._countDList[tag]._endTimes
    end
    return 0
end

function Countdown:getEndSecondByTag(tag)
    if self._countDList[tag] then
        return self._countDList[tag]._endTimes - self:get_curtimeSe()
    end
    return 0
end

function Countdown:add_Node(node,tag,isNeedText,fun)
    if tolua.isnull(node) or tag == nil then
        return
    end
    self._countDList[tag] = {}
    self._countDList[tag]._node = node
    if isNeedText ~= nil then
        self._countDList[tag]._isNeedText = isNeedText
    else
        self._countDList[tag]._isNeedText = true
    end
    self._countDList[tag]._fun = fun
end

function Countdown:update()
    if next(self._countDList) == nil then
        return
    end
    for k,v in pairs(self._countDList) do
        if v and not tolua.isnull(v._node) and v._endTimes then
            --响应帧事件
            if v._eventTimes and v._eventTimesFunc and  math.floor(self:get_curtimes()/1000) >= v._eventTimes then
                v._eventTimesFunc()
            end
            local d_value = v._endTimes - math.floor(self:get_curtimes()/1000)
            if d_value <= 0 then
                v._node:setString("")
                local fun = v._fun
                self:remove(k)
                if fun then
                    fun()
                end
                return
            end
            local _countTIme = self:get_counttime(d_value)
            if _countTIme and _countTIme ~= "" then
                if not v._isNeedText then
                    v._node:setString(_countTIme)
                else
                    local curTitleIndex = "JnhRmTime"  --标题类型
                    if v._titleIndex then
                        curTitleIndex = v._titleIndex
                    end
                    if v._isNeedNewLien == true then
                        v._node:setString(g_getStrById(v._index).."\n".._countTIme)
                    else
                        v._node:setString(g_getStrById(v._index).." ".._countTIme)
                    end
                end
                if v._len then
                    ui.textScale(v._node,v._len,true,v._initScale)                    
                end
            else
                v._node:setString("")                
                if _countTIme == "" then
                    if v._fun then
                        v._fun()
                    end
                end
                self:remove(k)
                return
            end
        end
    end
end

--移除倒计时对象
function Countdown:remove(tag)
    if tag == nil or next(self._countDList) == nil or self._countDList[tag] == nil then
        return
    end
    self._countDList[tag]._endTimes = nil
end

--停止倒计时
function Countdown:stopCountDown(tag)
    if tag == nil or next(self._countDList) == nil then
        return
    end
    self._countDList[tag]._endTimes = nil
end

--刷新服务器时间 按时间戳算
function Countdown:updateEndTimes(tag,endTimes)
    if tag == nil or next(self._countDList) == nil or endTimes == nil then
        return
    end
    if self._countDList[tag] ~= nil then
        self._countDList[tag]._endTimes = endTimes        
    end
end

--刷新结算时间 按天数算
function Countdown:updateEndTimesOnDay(tag,endDay)
    if tag == nil or next(self._countDList) == nil or endDay == nil then
        return
    end
    if self._countDList[tag] ~= nil and ig.ServerStartTime then
        self._countDList[tag]._endTimes = ig.ServerStartTime + tonumber(endDay) * 86400 - 1
    end
end

--添加字体最大显示长度
function Countdown:addLen(num,tag,initScale)
    if tag == nil or num == nil or self._countDList[tag] == nil then
        print("add len error",num,tag)
        return
    end
    self._countDList[tag]._len = num
    self._countDList[tag]._initScale = initScale or 1
end

--是否需要换行
function Countdown:addNewLine(tag)
    if self._countDList[tag] == nil then
        return
    end
    self._countDList[tag]._isNeedNewLien = true
end

--设置标题类容
function Countdown:setTitleContent(tag,index)
    if self._countDList[tag] == nil then
        return
    end
    self._countDList[tag]._titleIndex = index
end

--添加帧事件
--@times 触发时间戳 触发后需要考虑是否移除 不会自动移除
function Countdown:addEventByTimes(tag,times,func)
    if self._countDList[tag] == nil then
        return
    end
    self._countDList[tag]._eventTimes = times
    self._countDList[tag]._eventTimesFunc =  func
end

--移除帧事件
function Countdown:removeEventTims(tag)
    if self._countDList[tag] == nil then
        return
    end
    self._countDList[tag]._eventTimes = nil
    self._countDList[tag]._eventTimesFunc = nil
end

--更新帧事件时间
function Countdown:updateEventByTimes(tag,times)
    if self._countDList[tag] == nil then
        return
    end
    self._countDList[tag]._eventTimes = times
end

return Countdown