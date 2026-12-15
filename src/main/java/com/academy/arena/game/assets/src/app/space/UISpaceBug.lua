local UISpaceBug = class("UISpaceBug",UIBase)

function UISpaceBug:onInit()
    self.csbPath = "res/ccs/UISpaceBug.csb"
    self:createNode()
    self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    g_loadTextureByCode(self.nodes.Image_8,"res/icon/UITitle/title_57.png",self)
    g_seekWidgetByName(self._root,"Text_des_1")

    local TextField_opinions = g_seekWidgetByName(self._root,"TextField_opinions")
    self.TextField_opinions = g_replaceInputFiled(TextField_opinions, "", TextField_opinions:getColor(), 18,nil,nil,nil,1,g_getStrById(731))

    self.Text_des_2 = g_seekWidgetByName(self._root,"Text_des_2")
    self.CheckBox_bug = g_seekWidgetByName(self._root,"CheckBox_bug",handler(self,self.changeType))
    self.CheckBox_fun = g_seekWidgetByName(self._root,"CheckBox_fun",handler(self,self.changeType))
    self.CheckBox_other = g_seekWidgetByName(self._root,"CheckBox_other",handler(self,self.changeType))

    self.btns = {
        self.CheckBox_bug,
        self.CheckBox_fun,
        self.CheckBox_other
    }
    for i,v in ipairs(self.btns) do
        v:setSelected(false)
        v.index = i
    end
    self.Text_des_3 = g_seekWidgetByName(self._root,"Text_des_3")
    self.Text_server = g_seekWidgetByName(self._root,"Text_server")
    self.Text_server:setString(g_player.serverid)
    self.Text_des_4 = g_seekWidgetByName(self._root,"Text_des_4")
    self.Text_player_name = g_seekWidgetByName(self._root,"Text_player_name")
    self.Text_player_name:setString(g_player.name)
    self.Text_des_5 = g_seekWidgetByName(self._root,"Text_des_5")
    self.Text_install = g_seekWidgetByName(self._root,"Text_install")
    self.Button_submit = g_seekWidgetByName(self._root,"Button_submit",handler(self,self.submint))

    self.Text_install:setString(g_sdk_phoneType)
print("============--------------==============g_player.phoneType",g_sdk_phoneType)
    self:changeType({index = 1})
    self.CheckBox_bug:setSelected(true)
end

function UISpaceBug:changeType(sender)
    for i,v in ipairs(self.btns) do
        v:setSelected(false)
    end
    print(sender.index)
    -- sender:setSelected(true)
    self.selectType = sender.index
end

function UISpaceBug:submint()

    if #self.TextField_opinions:getString() < 10 then
        g_showTipsById(1798)
        print("return")
        return
    end
    local data = {
        name = g_player.name,
        playerId = g_player.id,
        serverid = g_player.serverid,
        type = self.selectType,
        context =  self.TextField_opinions:getString(),
        phoneId = g_sdk_phoneversion,
        phoneType = self.Text_install:getString(),
    }

    print("_+_+_+_+_+__+",self.Text_install:getString())

    local url = string.gsub(CONNECT_HTTP_IP_ADDRESS .. "/master/GM/api/feedbackr?playerMsg="..json.encode(data)," ","")
-- print("llllllllll",url)

    g_requestHttpServer(url,function (returnType, response)
       -- g_openTips(response)
       if response == "成功" then
           g_showTipsById(1797)
           self:close()
       else
            g_openTips("反馈失败")
       end
    end, false)

    -- -- local sendData = json.encode(data)
    -- g_httpPost("http://192.168.0.238:8080/master/GM/api/feedbackr?playerMsg=",data,function()
    --     g_openTips("seccess")
    -- end)
    -- local url = "http://192.168.0.238:8080/master/GM/api/feedbackr?playerMsg="..json.encode(data)

    -- local m_http = GameHttp:create(url, nil, function(returnType, response)
    --     dump(response)
    --     g_openTips(response)
    -- end)   
    -- print(url)
    -- g_requstReponse2(url,function(id,response)
    --     g_openTips(response)
    -- end) 
end

return UISpaceBug