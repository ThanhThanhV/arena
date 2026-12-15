local UILoginArea = class("UILoginArea",UIBase)

function UILoginArea:onInit()
	self.csbPath = "res/ccs/UILoginArea.csb"
	self:createNode()
    self.Button_eu = g_seekWidgetByName(self._root,"CheckBox_eu",handler(self,self.selectServer))
    self.Button_na = g_seekWidgetByName(self._root,"CheckBox_na",handler(self,self.selectServer))
    self.Button_na:setSelected(false)
    self.Button_eu:setSelected(false)
    self.Button_sure = g_seekWidgetByName(self._root,"Button_sure",handler(self,self.closeUI))

    sdk_moyaevent('region', '')

    if self._args.loginset then
        if GameUserDefault.getString("loginArea") == "eu" then
            self.Button_eu:setSelected(true)
        elseif GameUserDefault.getString("loginArea") == "na" then
            self.Button_na:setSelected(true)
        end
    end
    if self._args.loginset then
        self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self, self.close))    
    else
        self.nodes.Image_28:hide()
    end
end  

function UILoginArea:selectServer(sender)
    if sender:getName() == "CheckBox_eu" then
        self.select = "eu"
        self.Button_na:setSelected(false)
    elseif  sender:getName() == "CheckBox_na" then 
        self.select = "na"
        self.Button_eu:setSelected(false)
    end
    self:delayFunc(function ()
        if self.select == "eu" then
            self.Button_eu:setSelected(true)
        else
            self.Button_na:setSelected(true)
        end
    end)
end

function UILoginArea:changeserver()
    if self.select == "eu" then
        sdk_moyaevent('eu', '')
        GameUserDefault.setString("loginArea","eu") --欧服
        CONNECT_IP_ADDRESS = LOGINARRA.EU.CONNECT_IP_ADDRESS
        CONNECT_IP_ADDRESS_D = LOGINARRA.EU.CONNECT_IP_ADDRESS_D
        sdk_ip_address = LOGINARRA.EU.sdk_ip_address
        console_ip_address = LOGINARRA.EU.console_ip_address
        console_ip_notice_address = LOGINARRA.EU.console_ip_notice_address
        CONNECT_HTTP_IP_ADDRESS = LOGINARRA.EU.CONNECT_HTTP_IP_ADDRESS
    else
        sdk_moyaevent('us', '')
        GameUserDefault.setString("loginArea","na") --北美
        CONNECT_IP_ADDRESS = LOGINARRA.NA.CONNECT_IP_ADDRESS
        CONNECT_IP_ADDRESS_D = LOGINARRA.NA.CONNECT_IP_ADDRESS_D
        sdk_ip_address = LOGINARRA.NA.sdk_ip_address
        console_ip_address = LOGINARRA.NA.console_ip_address
        console_ip_notice_address = LOGINARRA.NA.console_ip_notice_address
        CONNECT_HTTP_IP_ADDRESS = LOGINARRA.NA.CONNECT_HTTP_IP_ADDRESS
    end
end

function UILoginArea:closeUI( ... )
    if self._args.loginset then
        if self.select then
            if GameUserDefault.getString("loginArea") ~= self.select then
                g_openDlgWithName("UISureAgain", DlgManager._tips):setData( g_getStrById(3461) , function()
                    self:changeserver()
                    self:close()
                    g_sdkThirdPlatUserId = nil
                    g_restart()
                end)
            else
                self:close()
            end
        else
            self:close()
        end
    else
        if self.select then
            self:changeserver()
            self:close()
            g_getUpdateResHttpInfo()
        end
    end
end

return UILoginArea