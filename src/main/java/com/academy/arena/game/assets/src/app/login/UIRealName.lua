local UIRealName = class("UIRealName",UIBase)

function UIRealName:onInit()
	self.csbPath = "res/ccs/UIRealName.csb"
	self:createNode()
	-- self.openType = self._args[1]
	-- if self.openType == 2 then
	-- 	self.sumtime = math.floor(self._args[2]/60)
	-- 	self.noidcard = self._args[3]
	-- end

	-- if g_main_home_title then
 	-- 	g_main_home_title:hide()
  	-- end

	-- self.Panel_certify = g_seekWidgetByName(self._root,"Panel_certify"):hide()
	-- g_seekWidgetByName(self._root,"Text_tips"):setString(g_getStrById(3253))
	-- g_seekWidgetByName(self._root,"Text_notice"):setString(g_getStrById(1987))
	-- g_seekWidgetByName(self._root,"Text_name"):setString(g_getStrById(1988))
	-- g_seekWidgetByName(self._root,"Text_num"):setString(g_getStrById(1989))
	local TextField_1 = g_seekWidgetByName(self._root,"TextField_1")
	local TextField_2 = g_seekWidgetByName(self._root,"TextField_2")
	self.TextField_1 = g_replaceInputFiled(TextField_1, "",TextField_1:getColor(), TextField_1:getFontSize(),nil,nil,nil,1,g_getStrById(2589))
	self.TextField_2 = g_replaceInputFiled(TextField_2, "",TextField_2:getColor(), TextField_2:getFontSize(),nil,nil,nil,1,g_getStrById(3258))

	-- self.Panel_hint = g_seekWidgetByName(self._root,"Panel_hint"):hide()
	-- g_seekWidgetByName(self._root,"Text_title_2"):setString(g_getStrById(142))
	-- self.Text_des1 = g_seekWidgetByName(self._root,"Text_des1")
	-- self.Text_lasttime = g_seekWidgetByName(self._root,"Text_lasttime")

	-- self.Panel_warning = g_seekWidgetByName(self._root,"Panel_warning"):hide()
	-- g_seekWidgetByName(self._root,"Text_title_3"):setString(g_getStrById(142))
	-- self.Text_des_2 = g_seekWidgetByName(self._root,"Text_des_2")

	self.Button_sure = g_seekWidgetByName(self._root,"Button_sure",handler(self,self.Button_sureFunc))
	-- g_seekWidgetByName(self._root,"Text_sure")

	self.Button_later = g_seekWidgetByName(self._root,"Button_no",handler(self,self.closeUI))
	-- g_seekWidgetByName(self._root,"Text_later"):setString(g_getStrById(2003))

	self:updateDrow()
end

function UIRealName:closeUI( ... )
	-- print("self.openType",self.openType)
	-- if self.openType ==  1 then
		g_openDlgWithName("UISureAgain", DlgManager._tips):setData(g_getStrById(3253),function ( ... )
			os.exit()
		end)
		
	-- end
	-- self:close()
end

function UIRealName:updateDrow()
	-- if self.openType == 1 or self.openType == 6 then  -- 注册 / 游戏内
		-- self.Panel_certify:show()
		-- self.Panel_hint:hide()
		-- self.Panel_warning:hide()
	-- elseif self.openType == 2 then --时间提示
	-- 	if self.noidcard == 1 then
	-- 		if self.sumtime == 60 then
	-- 			self.Text_des1:setString(g_getStrById(1997))
	-- 			self.Text_lasttime:setString(string.format(g_getStrById(1993),self.sumtime))
	-- 		elseif self.sumtime == 30 then
	-- 			self.Text_des1:setString(g_getStrById(2004))
	-- 			self.Text_lasttime:setString(g_getStrById(2005))
	-- 		end
	-- 	else
	-- 		self.Text_des1:setString(g_getStrById(1990))
	-- 		self.Text_lasttime:setString(string.format(g_getStrById(1993),self.sumtime))
	-- 	end
	-- 	self.Panel_certify:hide()
	-- 	self.Panel_hint:show()
	-- 	self.Panel_warning:hide()
	-- 	self.Button_later:hide()
	-- 	self.Button_sure:setPositionX(display.width/2)
	-- elseif self.openType == 3 or self.openType == 5 then -- 未成年/未注册 游戏时间完
	-- 	self.Panel_certify:hide()
	-- 	self.Panel_hint:hide()
	-- 	self.Panel_warning:show()
	-- 	if self.openType == 3 then
	-- 		self.Text_des_2:setString(g_getStrById(1991))
	-- 	else
	-- 		self.Text_des_2:setString(g_getStrById(1997))
	-- 	end
	-- 	self.Button_later:hide()
	-- 	self.Button_sure:setPositionX(display.width/2)
	-- elseif self.openType == 4 then --未成年22点登录
	-- 	self.Panel_certify:hide()
	-- 	self.Panel_hint:hide()
	-- 	self.Panel_warning:show()
	-- 	self.Text_des_2:setString(g_getStrById(1992))
	-- 	self.Button_later:hide()
	-- 	self.Button_sure:setPositionX(display.width/2)
	-- elseif self.openType == 7 then --22点创角
	-- 	self.Panel_certify:hide()
	-- 	self.Panel_hint:hide()
	-- 	self.Panel_warning:show()
	-- 	self.Text_des_2:setString(g_getStrById(2006))
	-- 	self.Button_later:hide()
	-- 	self.Button_sure:setPositionX(display.width/2)
	-- end
end

function UIRealName:Button_sureFunc(sender)
	-- if self.openType == 1 or self.openType == 6 then
	    local accountid = self._args[2]
	    local name = self.TextField_1:getString()
	    local num = self.TextField_2:getString()
		if name == "" or num == "" then
			return g_showTipsById(3252)
		end
		-- if #num ~= 18 then
		-- 	return g_showTipsById(3252)
		-- end
	    local url = console_ip_address.."/master/GM/api/realcheck?accountid="..g_sdkUserId.."&name="..name.."&id="..num
	    -- if self.openType == 6 then 
	    -- 	url = console_ip_address.."/master/GM/api/realcheck?accountid="..accountid.."&name="..name.."&id="..num.."&severid="..g_player.serverid.."&playerid="..g_player.id
	    -- end
	    print(url)
        GameHttp:create(url, nil, function(returnType, response)
        	if tonumber(response) == 1 then
        		g_id_card = num
				-- g_authentication = 0
        		self:close()
				g_openTips(g_getStrById(3251))
			elseif tonumber(response) == 2 then
				g_id_card = num
				-- g_authentication = 0
        		self:close()
				g_openTips(g_getStrById(3251))
			else
        		g_openTips(g_getStrById(3252))
        	end
            print("returnType++++++++-",returnType,response)
        end )
    -- elseif self.openType == 3 or self.openType == 5 or self.openType == 4 or (self.openType == 2 and self.noidcard == 1 and self.sumtime == 60) or self.openType == 7 then
    -- 	if device.platform == "windows" then
	-- 		NetWorkManager.sendMsg(msg_pb.MSGID_LOGIN_BACK_REQ)
	-- 		g_manager:cleanAll()
	-- 		g_openDlgWithName("UILogin")
	-- 	else
	-- 		sdk_UserLoginOut()
	-- 	end
	-- else
	-- 	self:close()
	-- end
end

function UIRealName:onExit()
	if g_main_home_title then
		g_main_home_title:show()
	end
end

return UIRealName