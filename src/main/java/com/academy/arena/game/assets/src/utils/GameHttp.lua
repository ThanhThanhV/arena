--
-- Author: lxx
-- Date: 2019-03-11 11:26:42
--
GameHttp = class("GameHttp")

function GameHttp:create(url,rType,func)
    local http = GameHttp.new()
    http:init(url,func)
    http:connect(rType)
    -- print("GameHttp请求地址：：：：     "..url.."\n")
    return http
    
end 


function GameHttp:init(url,func)
    self._url   = url
    self._func  = func 
    self._xmlHttpRequest = nil 
end

function GameHttp:destroy()
    self._xmlHttpRequest = nil 
    self._func = nil 
end 

function GameHttp:responseCallBack() 
    if not self._xmlHttpRequest then 
        return self._func(false, '')
    end 
    local xhr = self._xmlHttpRequest

    local findOk = nil 
    if xhr.readyState == 4 and (xhr.status >= 200 and xhr.status < 207) then
        findOk = true 
        -- cclogError({"GameHttp:responseCallBack() ",findOk,xhr.response}) 
    else 
        findOk = false 
        print("xhr.readyState is:", xhr.readyState, "xhr.status is: ",xhr.status)
    end
  
    -- if self._func then 
        self._func(findOk, xhr.response)
    -- end 
 
end

function GameHttp:connect(rType)
    self._xmlHttpRequest  = cc.XMLHttpRequest:new()
    self._xmlHttpRequest.responseType = cc.XMLHTTPREQUEST_RESPONSE_STRING
    self._xmlHttpRequest:open(rType or "GET", self._url )
    self._xmlHttpRequest:registerScriptHandler(function()
        self:responseCallBack()
    end )
    self._xmlHttpRequest:send()
    self._responseJson = nil 
end 

function GameHttp:response_json()
    if self._xmlHttpRequest.response then 
        self._responseJson = self._responseJson  or json.decode(self._xmlHttpRequest.response,1)
        return self._responseJson
    end 
end 