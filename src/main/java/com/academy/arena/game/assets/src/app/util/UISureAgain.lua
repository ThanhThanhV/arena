local UISureAgain = class("UISureAgain",UIBase)

function UISureAgain:onInit()
	self.csbPath = "res/ccs/UISureAgain.csb"
	self:createNode()
	self._type = self._args._type
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_4.png",self)
	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.closeUI))
	self.Button_Close = g_seekWidgetByName(self._root,"Button_Close",handler(self,self.closeUI))
	self.Button_Sure = g_seekWidgetByName(self._root,"Button_Sure",handler(self,self.sureAgain))
	self.Text_des = g_seekWidgetByName(self._root,"Text_des")
	self.Text_sure = g_seekWidgetByName(self._root,"Text_sure")
	self.Text_sure:setString(g_getStrById(73))
	self.Text_cancle = g_seekWidgetByName(self._root,"Text_cancle")
	self.Text_title = g_seekWidgetByName(self._root,"Text_title")
	self.Text_close = g_seekWidgetByName(self._root,"Text_close")
	self.Text_close:setString(g_getStrById(74))
	self.Text_num = g_seekWidgetByName(self._root,"Text_num")
	self.Text_func_des = g_seekWidgetByName(self._root,"Text_func_des")
	self.Image_res_icon = g_seekWidgetByName(self._root,"Image_res_icon")
	self.Text_no_notice = g_seekWidgetByName(self._root,"Text_no_notice")
	self.Text_tips = g_seekWidgetByName(self._root,"Text_tips")
	-- self.CheckBox_1 = g_seekWidgetByName(self._root,"CheckBox_1"):setSelected(false)
	self._actions:play("window_open",false)
end

function UISureAgain:setData(funcDes,callBack,needExit,_type,time, cacelCall,moreUIType,hidecancal,needCloseUI,labels, titleid, surenotclose)
	print('funcDes,callBack,needExit,_type,time, cacelCall,moreUIType')
	print(funcDes,callBack,needExit,_type,time, cacelCall,moreUIType)
	self.moreUIType = moreUIType 
	self.needCloseUI = needCloseUI
	if self.needCloseUI then
		self.nodes.Image_28:hide()
	end
	if titleid then
		g_loadTextureByCode(self.nodes.Image_title,'res/icon/UITitle/title_'..titleid..'.png',self)
	end
	if labels then
		self.Text_sure:setString(labels[1])
		self.Text_close:setString(labels[2])
	end
	if _type == 1 then --富文本
		local width = self.Text_tips:getContentSize().width
		local width_new = 0
		self._Text_tips,width_new = g_createRichLabelByCopy(self.Text_tips,funcDes)
		if width_new > width then
			self._Text_tips:setContentSize(width,0)
			self._Text_tips:ignoreContentAdaptWithSize(false)
			self._Text_tips:formatText()
		end
	else
		if self._Text_tips then
			self._Text_tips:hide()
		end
		self.Text_tips:setString(funcDes)
		self.Text_tips:show() --限时礼包连续弹框，文本类型不一致
	end
	if hidecancal then
		self.Button_Close:hide()
		self.Button_Sure:setPositionX(self.nodes.Panel_action:getContentSize().width / 2)
	end
	self.callBack = callBack
	self.needExit = needExit
	self.cacelCall = cacelCall

	if	time then
		self.Button_Sure:setBright(false)
		self.Button_Sure:setEnabled(false)
		self.time = time + os.time()
		
	end	
	
end

function UISureAgain:update()
	if self.time then
		if self.time - os.time() >0 then
			self.Text_sure:setString(g_getStrById(73).."("..(self.time - os.time())..")")
		else
			self.Text_sure:setString(g_getStrById(73))
			self.Button_Sure:setBright(true)
			self.Button_Sure:setEnabled(true)
		end

	end
end

function UISureAgain:closeUI()
	local needExit = self.needExit
	local func = self.cacelCall
	local needCloseUI = self.needCloseUI
	if self.moreUIType then
		g_closeMoreDlgWithName('UISureAgain', self.moreUIType)
	else
		if not needCloseUI then
			self:close()
		end
	end
	if func then
		func()
	end
	if needExit then
		os.exit()
	end
end

function UISureAgain:sureAgain()
	-- self.callBack()
	local func = self.callBack
	if self.surenotclose then
		return
	end
	if self.moreUIType then
		g_closeMoreDlgWithName('UISureAgain', self.moreUIType)
	else
		self:close()
	end
	if func then
		func()
	end
end

return UISureAgain