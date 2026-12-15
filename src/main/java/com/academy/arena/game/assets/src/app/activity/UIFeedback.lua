-- 问卷调查
local UIFeedback = class('UIFeedback', ActBase)

function UIFeedback:uiInit()
	self.csbPath = 'res/ccs/UIFeedback.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_8,"res/icon/UITitle/title_114.png",self)
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self:addTouchEventListenerWithType(self.nodes.Button_submit, function()
		if device.platform ~= "windows" then
			local url = string.format("%s/master/GM/api/get_qcustomer?serverid=%s&channel=%s",sdk_ip_address,g_serverid,g_sdkChannelId)
			g_requestHttpServer(url,function (id,response)
				response = string.gsub(response, "\\", "")
				local versionData = json.decode(response)
				dump(versionData)
				sdk_show_service(versionData)
			end, false)
		end
	end)
end

function UIFeedback:drawUI()
	self.nodes.Text_subimt:setString(self.reader.des)
	-- if self.copytext then
	-- 	self.copytext:setString(self.reader.des)
	-- else
	-- 	self.copytext = g_createRichLabelByCopy(self.nodes.TextField_subimt, self.reader.des)
	-- 	self.copytext:setContentSize(self.nodes.TextField_subimt:getContentSize().width,0)
	-- 	self.copytext:ignoreContentAdaptWithSize(false)
	-- 	self.copytext:formatText()
	-- end
end

function UIFeedback:getActExitTimes()
	for g,gmdata in pairs(ActivityCache.datacaches) do
		if gmdata.activityid == ActBase.ACTID1032 and gmdata.picture == 1 then
			return gmdata.endtime
		end
	end
	return 0
end

function UIFeedback:update()
	if self.reader then
		if self.reader.endtime > g_server_time then
			self.nodes.Text_times:setString(string.format(g_getStrById(2170), g_getTimeLoadString(self.reader.endtime, nil, true)))
		else
			self.nodes.Text_times:setString(string.format(g_getStrById(2170), g_getStrById(1097)))
		end
	end
end

return UIFeedback