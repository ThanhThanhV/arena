local UILoginLanguage = class("UILoginLanguage",UIBase)

function UILoginLanguage:onInit()
    self.csbPath = "res/ccs/UILoginLanguage.csb"
    self:createNode()
    self.CheckBox_english = g_seekWidgetByName(self._root,"CheckBox_english",handler(self,self.selectLanguage))
    self.CheckBox_french = g_seekWidgetByName(self._root,"CheckBox_french",handler(self,self.selectLanguage))
    self.CheckBox_german = g_seekWidgetByName(self._root,"CheckBox_german",handler(self,self.selectLanguage))
    self.CheckBox_Thai = g_seekWidgetByName(self._root,"CheckBox_Thai",handler(self,self.selectLanguage))
    self.Button_sure = g_seekWidgetByName(self._root,"Button_sure",handler(self,self.closeUI))

    self.CheckBox_english:setSelected(false)
    self.CheckBox_french:setSelected(false)
    self.CheckBox_german:setSelected(false)
    if self.CheckBox_Thai then
        self.CheckBox_Thai:setSelected(false)
    end
    
    sdk_moyaevent('Language', '')
    if self._args.loginset then
        if GameUserDefault.getString("game_language") == "en" then
            self.CheckBox_english:setSelected(true)
        elseif GameUserDefault.getString("game_language") == "fr" then
            self.CheckBox_french:setSelected(true)
        elseif GameUserDefault.getString("game_language") == "gr" then
            self.CheckBox_german:setSelected(true)
        elseif GameUserDefault.getString("game_language") == "th" then
            self.CheckBox_Thai:setSelected(true)
        end
    end
    if self._args.loginset then
        self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self, self.close))
    else
        self.nodes.Image_28:hide()
    end
end  

function UILoginLanguage:selectLanguage(sender)
    if sender:getName() == "CheckBox_english" then
        self.select = "en"
        self.CheckBox_german:setSelected(false)
        self.CheckBox_french:setSelected(false)
        if self.CheckBox_Thai then
            self.CheckBox_Thai:setSelected(false)
        end
    elseif  sender:getName() == "CheckBox_french" then 
        self.CheckBox_english:setSelected(false)
        self.CheckBox_german:setSelected(false)
        self.select = "fr"
    elseif  sender:getName() == "CheckBox_german" then 
        self.CheckBox_french:setSelected(false)
        self.CheckBox_english:setSelected(false)   
        self.select = "gr"
    elseif  sender:getName() == "CheckBox_Thai" then 
        self.CheckBox_french:setSelected(false)
        self.CheckBox_english:setSelected(false)   
        self.select = "th"
    end
    self:delayFunc(function ()
        if self.select == "en" then
            self.CheckBox_english:setSelected(true)
        elseif self.select == "fr" then
            self.CheckBox_french:setSelected(true)
        elseif self.select == "gr" then
            self.CheckBox_german:setSelected(true)
        elseif self.select == "th" then
            self.CheckBox_Thai:setSelected(true)
        end
    end)
end

function UILoginLanguage:closeUI( ... )
    if self._args.loginset then
        if self.select then
            if GameUserDefault.getString("game_language") ~= self.select then
                if self.select == "gr" then
                    sdk_moyaevent('de', '')
                else
                    sdk_moyaevent(self.select, '')
                end
                g_openDlgWithName("UISureAgain", DlgManager._tips):setData( g_getStrById(3248) , function()
                    g_reLanguageStart(self.select, true, true)
                end)
            else
                self:close()
            end
        else
            self:close()
        end
    else
        if self.select then
            local selectlan = self.select
            if self.select == "gr" then
                sdk_moyaevent('de', '')
            else
                sdk_moyaevent(self.select, '')
            end
            g_reLanguageStart(self.select, true, false)
            if FAXINGNAME == "moya4" or FAXINGNAME == "moya3" or FAXINGNAME == "moya5" or FAXINGNAME == "moya6" then
                GameUserDefault.setString("loginArea","eu") --欧服
                CONNECT_IP_ADDRESS = LOGINARRA.EU.CONNECT_IP_ADDRESS
                CONNECT_IP_ADDRESS_D = LOGINARRA.EU.CONNECT_IP_ADDRESS_D
                sdk_ip_address = LOGINARRA.EU.sdk_ip_address
                console_ip_address = LOGINARRA.EU.console_ip_address
                console_ip_notice_address = LOGINARRA.EU.console_ip_notice_address
                CONNECT_HTTP_IP_ADDRESS = LOGINARRA.EU.CONNECT_HTTP_IP_ADDRESS
                g_getUpdateResHttpInfo()
                return
            end
            if selectlan == "en" then --手动选
                g_openDlgWithName("UILoginArea")
            else
                GameUserDefault.setString("loginArea","eu") --欧服
                CONNECT_IP_ADDRESS = LOGINARRA.EU.CONNECT_IP_ADDRESS
                CONNECT_IP_ADDRESS_D = LOGINARRA.EU.CONNECT_IP_ADDRESS_D
                sdk_ip_address = LOGINARRA.EU.sdk_ip_address
                console_ip_address = LOGINARRA.EU.console_ip_address
                console_ip_notice_address = LOGINARRA.EU.console_ip_notice_address
                CONNECT_HTTP_IP_ADDRESS = LOGINARRA.EU.CONNECT_HTTP_IP_ADDRESS
                g_getUpdateResHttpInfo()
            end
        end
    end
    
end

return UILoginLanguage