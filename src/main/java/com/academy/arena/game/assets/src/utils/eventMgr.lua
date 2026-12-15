--事件管理系统
local eventMgr = class("eventMgr")

--管理接受分发事件
function eventMgr:ctor()
    self.eventList = {}
end

function eventMgr:getInstance()
    if self.instance == nil then
        self.instance = eventMgr.new()
    end
    return self.instance
end

function eventMgr:add(key,func)
    if key == nil or func == nil or type(func) ~= "function" then
        print("事件注册失败",key,func,type(func))
        return
    end
    if self.eventList[key] == nil then
        self.eventList[key] = {}
    end
    self.eventList[key][#self.eventList[key] + 1] = func
end

function eventMgr:send(key,...)
    if self.eventList[key] == nil or #self.eventList[key] == 0 then
        --print("触发事件失败",key)
        return
    end
    --print("触发事件",key)
    local ret
    for i=1,#self.eventList[key] do
        if self.eventList[key][i] ~= nil then
            ret = self.eventList[key][i](...)
        end
    end
    return ret
end

function eventMgr:delelEvent(key)
    self.eventList[key] = nil
end

function eventMgr:getEventFuncListByKey(key)
    return self.eventList[key]
end

return eventMgr