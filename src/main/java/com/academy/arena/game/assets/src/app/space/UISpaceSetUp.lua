local UISpaceSetUp = class("UISpaceSetUp",UIBase)

function UISpaceSetUp:onInit()
    self.csbPath = "res/ccs/UISpaceSetUp.csb"
    self:createNode()
    self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
    g_loadTextureByCode(self.nodes.Image_8,"res/icon/UITitle/title_55.png",self)
    self.CheckBox_music = g_seekWidgetByName(self._root,"CheckBox_music")
    self.CheckBox_soundeffect = g_seekWidgetByName(self._root,"CheckBox_soundeffect")
    self.CheckBox_sound = g_seekWidgetByName(self._root,"CheckBox_sound")

    self.Button_code = g_seekWidgetByName(self._root,"Button_code",handler(self,self.openCode))
    self.Button_gift = g_seekWidgetByName(self._root,"Button_gift",handler(self,self.openGift))
    self.Button_bug = g_seekWidgetByName(self._root,"Button_bug",handler(self,self.openSendBug))
    self.Button_community = g_seekWidgetByName(self._root,"Button_community",handler(self,self.openCommunity))
    self.Button_community:hide()

    self.Button_language = g_seekWidgetByName(self._root,"Button_language",handler(self,self.changeLanguage))
    self.Button_binding = g_seekWidgetByName(self._root,"Button_binding",handler(self,self.bindingaccount))
    self.Button_faq = g_seekWidgetByName(self._root,"Button_faq",handler(self,self.serversfaq))
    if g_is_ios_check then
        self.Button_language:hide()
    end

    if FAXINGNAME == "xmt" or FAXINGNAME == "xmt2" or FAXINGNAME == "xmt3" or FAXINGNAME == "xmt4" or FAXINGNAME == "xmt5" or FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" then
        self.Button_binding:hide()
        self.Button_code:hide()
    end
    if ISOTHERPACK and ISOTHERPACK == 1 then
        self.Button_binding:hide()
        for i,v in ipairs(self.nodes.Panel_action:getChildren()) do
            if string.find(v:getName(),"Button_service") then
                v:hide()
            end
        end
    end
    local isOpenMusic = GameUserDefault.getString("music") == "open"
	local isOpenEffect = GameUserDefault.getString("effect") == "open"
    local isOpenSound = GameUserDefault.getString("sound") == "open"
    
	self.CheckBox_music:addEventListenerCheckBox(handler(self, self.selectedEvent) )
	self.CheckBox_music:setSelected(isOpenMusic)
	self.CheckBox_music.name = "music"
	
	self.CheckBox_soundeffect:addEventListenerCheckBox(handler(self, self.selectedEvent) )
	self.CheckBox_soundeffect:setSelected(isOpenEffect)
    self.CheckBox_soundeffect.name = "effect"
    
    self.CheckBox_sound:addEventListenerCheckBox(handler(self, self.selectedEvent) )
	self.CheckBox_sound:setSelected(isOpenSound)
    self.CheckBox_sound.name = "sound"

    self.Text_server = g_seekWidgetByName(self._root,"Text_server")

    self.Text_server:setString(g_player.serverid)
    self.Button_quit = g_seekWidgetByName(self._root,"Button_quit",handler(self,self.quitGame))
    self.Button_switching = g_seekWidgetByName(self._root,"Button_switching",handler(self,self.switching))
    self.CheckBox_fit = g_seekWidgetByName(self._root,"CheckBox_fit",handler(self,self.changeHasLiuhai))
    self.CheckBox_quality = g_seekWidgetByName(self._root,"CheckBox_quality",handler(self,self.changeHightlow))
    self.speed = {}
    self.glbVipLv = g_tab("TAB_GlobleValue",10482,"Value")
    self.glbLv = g_tab("TAB_GlobleValue",10483,"Value")
    self.nodes.Text_speedup:setString(string.format(g_getStrById(4674),self.glbVipLv ,self.glbLv))
    if GameUserDefault.getString("UISpaceSetUp_speed_"..g_player.id) ~= '' then
        self.curSpeed = tonumber(GameUserDefault.getString("UISpaceSetUp_speed_"..g_player.id))
    end
    self.speedData = {1,1.5,2}
    if table.indexOf(self.speedData,self.curSpeed) then
        self.curSpeed = table.indexOf(self.speedData,self.curSpeed)
    else
        self.curSpeed = 1
    end
    for i,v in ipairs({1,4,12}) do
        local Panel_speed_button = g_seekWidgetByName(self._root,"Panel_speed_button_"..v)
        local Image_speed = g_seekWidgetByName(self._root,"Image_speed_"..v)
        Panel_speed_button:addTouchEventListener(handler(self,self.changeSpeed))
        local Image_speedgo = g_seekWidgetByName(self._root,"Image_speedgo"..v):show()
        local Text_speed1 = g_seekWidgetByName(Image_speedgo,"Text_speed1")
        Text_speed1:setString('X'..self.speedData[i])
        -- Panel_speed_button:hide()
        Panel_speed_button:setOpacity(0)
        Image_speedgo:setOpacity(255/2)
        if i == self.curSpeed then
            Panel_speed_button:setOpacity(255)
            -- Image_speedgo:show()
            Image_speedgo:setOpacity(255)
        end
        if g_player.vipLv < tonumber( self.glbVipLv ) and g_player.lv < tonumber( self.glbLv)  then
            Image_speed:getVirtualRenderer():setState(1)
        end
        Panel_speed_button.index = i
        Panel_speed_button.initposX = Panel_speed_button:getPositionX()
        Panel_speed_button.Image_speedgo = Image_speedgo
        Panel_speed_button.speedNum = self.speedData[i]
        table.insert(self.speed,Panel_speed_button)
    end
    if FAXINGNAME == "jxle7" then
        self.Button_quit:hide()
        self.Button_switching:hide()
    end
    local ip = console_ip_notice_address
    local url = string.format("%s/master/GM/api/get_community", ip)
    print(url)
    g_requestHttpServer(url, handler(self, self.requestQrnumber), false)
    if FAXINGNAME == "obt" then
        self.Button_code:hide()
        self.Button_bug:hide()
        self.Button_binding:hide()
    end
    self.isNeed = false
    if GameUserDefault.getString("Is_hasLiuH") ~= "" and GameUserDefault.getString("Is_hasLiuH") == "true" then
        self.isNeed = true
    end
    self.is_low_ios = false
    if GameUserDefault.getString("highPic") == "close" then
        self.is_low_ios = true
    end
    self.CheckBox_quality:setSelected(self.is_low_ios)
    self.CheckBox_fit:setSelected(self.isNeed)
    if FAXINGNAME == "jxbhmj" then
          self.Button_binding:hide()
           for i,v in ipairs(self.nodes.Panel_action:getChildren()) do
            if string.find(v:getName(),"Button_service") then
                v:hide()
            end
        end
    end
end

function UISpaceSetUp:changeSpeed(sender,_type)
    local moveFunc = function(index)
        if g_player.vipLv < tonumber( self.glbVipLv ) and g_player.lv < tonumber( self.glbLv) then
            return
        end
        if self.curSpeed == index or self.isMoving then
            return
        end
        self.speed[self.curSpeed].Image_speedgo:setOpacity(255/2)
        local moveto = cc.MoveTo:create(0.5,cc.p(self.speed[index]:getPosition()))
        local callFunc = cc.CallFunc:create(function()
            self.speed[index]:setOpacity(255)
            self.speed[self.curSpeed]:setOpacity(0)
            self.speed[self.curSpeed]:setPositionX(self.speed[self.curSpeed].initposX)
            self.speed[self.curSpeed].Image_speedgo:setOpacity(255/2)
            self.speed[index].Image_speedgo:setOpacity(255)
            self.curSpeed = index
            self.isMoving = false
            cc.Director:getInstance():getScheduler():setTimeScale(self.speed[index].speedNum)
            GameUserDefault.setString("UISpaceSetUp_speed_"..g_player.id,self.speed[index].speedNum)
            FightCache.updateTime()
        end)
        local seq = cc.Sequence:create(moveto,callFunc)
        self.isMoving = true
        self.speed[self.curSpeed]:runAction(seq)
    end
    if _type == TOUCH_EVENT_BEGAN then
    elseif _type == TOUCH_EVENT_MOVED then
    elseif _type == TOUCH_EVENT_ENDED or _type == TOUCH_EVENT_CANCELED then
        if sender == self.speed[self.curSpeed] then
            local offset = sender:getTouchEndPosition().x - sender:getTouchBeganPosition().x
            local index = self.curSpeed
            if offset > 0 then
                index = math.min(self.curSpeed + 1,#self.speed)
            else
                index = math.max(self.curSpeed - 1,1)
            end
            moveFunc(index)
        else
            moveFunc(sender.index)
        end
    end
end

function UISpaceSetUp:changeLanguage( ... )
   g_openDlgWithName("UISpaceLanguage",DlgManager._tips)
end

function UISpaceSetUp:requestQrnumber(returnType, response)
    local qNumData = json.decode(response)
    if qNumData == false then
    else
        self.qNumData = qNumData
        self.Button_community:show()
    end
end

function UISpaceSetUp:quitGame()
    if device.platform == "windows" then
        g_openDlgWithName("UISureAgain"):setData(g_getStrById(728),function ( )
            os.exit()
        end)
    else
        sdk_UserExit()
    end
end

function UISpaceSetUp:changeHasLiuhai()
    g_openDlgWithName("UISureAgain",nil):setData(g_getStrById(4141),function ( )
        self.isNeed = not self.isNeed
        if self.isNeed then
            GameUserDefault.setString("Is_hasLiuH","true")
        else
            GameUserDefault.setString("Is_hasLiuH","false")    
        end
        isliuhaiping = self.isNeed
        g_is_need_re_connect = true
        g_restart()
    end,nil,nil,nil,function()
        self.CheckBox_fit:setSelected(self.isNeed)
    end)
end

function UISpaceSetUp:changeHightlow()
    g_openDlgWithName("UISureAgain",nil):setData(g_getStrById(4141),function ( )
        self.is_low_ios = not self.is_low_ios
        if self.is_low_ios then
            GameUserDefault.setString("highPic","close")
        else
            GameUserDefault.setString("highPic","open")
        end
        g_is_low_ios = self.is_low_ios
        g_is_need_re_connect = true
        if not self.is_low_ios then
            cc.Texture2D:setDefaultAlphaPixelFormat(cc.TEXTURE2_D_PIXEL_FORMAT_AUTO)
        else
            cc.Texture2D:setDefaultAlphaPixelFormat(cc.TEXTURE2_D_PIXEL_FORMAT_RGB_A4444)
        end
        for k,v in pairs(GameEffect.allEffect) do
            if v == 0 then
                sp.SkeletonAnimation:removeSkeletonData(k)
            end
        end
        g_restart()
    end,nil,nil,nil,function()
        self.CheckBox_quality:setSelected(self.is_low_ios)
    end)
end

function UISpaceSetUp:switching( )
    if device.platform == "windows" then
        g_openDlgWithName("UISureAgain"):setData(g_getStrById(729),function ( )
            NetWorkManager.sendMsg(msg_pb.MSGID_LOGIN_BACK_REQ)
            g_manager:cleanAll()
            g_openDlgWithName("UILoginMain",nil,{switchAcount = true})
        end)
    elseif (FAXINGNAME == "xmt" or  FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or FAXINGNAME == "xmt5") and device.platform == "ios"  then
        sdk_LoginAppOut()
        sdk_UserLoginOut()
    elseif FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
        sdk_showUserCenter()
    elseif string.find(FAXINGNAME,"jxbh") and device.platform == "ios" then
         g_openDlgWithName("UISureAgain"):setData(g_getStrById(729),function ( )
            NetWorkManager.sendMsg(msg_pb.MSGID_LOGIN_BACK_REQ)
            g_manager:cleanAll()
            g_openDlgWithName("UILoginMain",nil,{switchAcount = true})
        end)
    else
        sdk_UserLoginOut()
    end
end

function UISpaceSetUp:openSendBug(  )
    if (FAXINGNAME == "xmt" or FAXINGNAME == "xmt2" or FAXINGNAME == "xmt3" or FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or FAXINGNAME == "xmt5") and device.platform ~= "windows" then
        local data = ActivityCache.getGmdataByPicidAndActid(1050, 1)
        sdk_openUrl(data.des)
        return
    end
    if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
        return sdk_AIHelpConversation()
    end
   g_openDlgWithName("UISpaceBug")
end

function UISpaceSetUp:bindingaccount()
    sdk_fbshare()
end

function UISpaceSetUp:serversfaq()
    if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" then
        local data = ActivityCache.getGmdataByPicidAndActid(1050, 1)
        sdk_openUrl(data.des)
        return
    end
    sdk_AIHelpCenter()
end

function UISpaceSetUp:openGift(  )
    -- g_showTipsById(161)
    g_openDlgWithName("UISpaceCode")
end

function UISpaceSetUp:openCommunity()
    g_openDlgWithName('UISpaceCommunity', nil, {qNumData = self.qNumData})
end

function UISpaceSetUp:openCode(  )
    g_showTipsById(161)
    -- g_openDlgWithName("UISpaceCode",DlgManager._tips)
end
function UISpaceSetUp:selectedEvent(sender, eventType)
	
-- print(eventType,ccui.CheckBoxEventType.selected)
	if sender:getName() == "CheckBox_music" then
		GameUserDefault.setMusicSetting()
	elseif sender:getName() == "CheckBox_soundeffect" then
		GameUserDefault.setEffectSetting()
	elseif sender:getName() == "CheckBox_sound" then
		GameUserDefault.setSoundSetting()
	end
	self[sender:getName()]:setSelected(GameUserDefault.getString(sender.name)=="open")
end

return UISpaceSetUp