--
-- Author: lxx
-- Date: 2019-05-25 16:41:39
--
local UILoginNotice = class("UILoginNotice",UIBase)

--[[
{"notics":[{"name":"测试公告1",   //名字
"flag":"0",  //1新公告  0 老公告
"title":"测试公告1",//标题
"content":"测试公告1"},

{"name":"测试公告2","flag":"0","title":"测试公告2","content":"测试公告2"}]}
]]


function UILoginNotice:onInit()
	self.csbPath = "res/ccs/UILoginNotice.csb"
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_98.png",self)
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	-- g_seekWidgetByName(self._root,"Button_Sure",handler(self,self.close))
	self.Button_notice = g_seekWidgetByName(self._root, "Button_notice", 	handler(self, self.chooseNoticeFunc))
	g_seekWidgetByName(self._root, "Button_Sure", 	handler(self, self.close))
	self.ListView_notice = g_seekWidgetByName(self._root, "ListView_notice")
	self.ListView_publicword = g_seekWidgetByName(self._root, "ListView_publicword")
	self.Text_publicword = g_seekWidgetByName(self._root, "Text_publicword")
	g_seekWidgetByName(self._root,"Text_close")

	if g_is_ios_check then
		return
	end
	-- g_is_Show_Notice = true
	self.channels = {}
	self.channeindex = 1
	self:addTouchEventListenerWithType(self.nodes.ListView_explain, handler(self, self.clickToChangeTester))
	self:checkNotice()
end

function UILoginNotice:clickToChangeTester(sender)
	if not self.notics then
		return
	end
	if self.channeindex ~= self.channel then
		if self.channeindex == #self.notics + 1 then
			if self.channel == #self.notics - 1 then
				if not self.channels[self.channeindex] then
					self.channels[self.channeindex] = {status = 0, click = 0}
				end
				if self.channels[self.channeindex].status == 0 then
					self.channels[self.channeindex].click = self.channels[self.channeindex].click + 1
					if self.channels[self.channeindex].click == #self.notics then
						self.channels[self.channeindex].status = 1
					end
				end
			else
				self.channels = {}
				self.channeindex = 1
			end
		else
			self.channels = {}
			self.channeindex = 1
		end
	else
		if not self.channels[self.channel] then
			self.channels[self.channel] = {status = 0, click = 0}
		end
		if self.channels[self.channel].status == 0 then
			self.channels[self.channel].click = self.channels[self.channel].click + 1
			if self.channels[self.channel].click == self.channel then
				self.channels[self.channel].status = 1
			end
			if self.channels[self.channel].status == 1 then
				self.channeindex = self.channeindex + 1
			end
		else
			self.channels = {}
			self.channeindex = 1
		end
	end
	local changechannel = true
	for i,v in ipairs(self.notics) do
		if self.channels[i] and self.channels[i].status == 1 then
		else
			changechannel = false
		end
	end
	dump(self.channels)
	if changechannel and self.channels[#self.notics + 1] and self.channels[#self.notics + 1].status == 1 then
		g_delay(0.02, function()
			g_changeTesterChannel()
		end)
	end
end

function UILoginNotice:checkNotice()
	self:destroyHttp()
	--array('1' => '中文简体', '2' => '中文繁体', '3' => '英文', '4' => '韩文', 
		-- '5' => '泰文', '6' => '印尼文', '7' => '法文', '8' => '俄文', 
		-- '9' => '西班牙文', '10' => '日文', '11' => '阿拉伯文', '12' => '越南文', '13' => '德文');
	local ip = console_ip_notice_address
	local language = 1
	if FAXINGNAME == 'xmt' or FAXINGNAME == 'xmt2' or FAXINGNAME == "xmt3" or FAXINGNAME == "xmt4" or FAXINGNAME == "xmt5" then
		language = 2
	elseif FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
		language = 3
	end
	if g_language == "cn" then
		language = 1
	elseif g_language == "zh_TW" then
		language = 2
	elseif g_language == "en" then
		language = 3
	elseif g_language == "th" then
		language = 5	
	elseif g_language == "fr" then
		language = 7	
	elseif g_language == "gr" then
		language = 13
	end
	print(language)
	local channel = g_sdkChannelId or 0
	local url = string.format("%s/master/GM/api/writNoinfo?language=%d&channel=%s", ip, language, channel)
	--请求公告
	print(url)
	g_requestHttpServer(url, handler(self, self.requestSvr), false)
end

function UILoginNotice:requestSvr(returnType, response)
	-- if returnType then
		if response then
        	local versionData = json.decode(response)
            -- dump(versionData)
            if not g_manager:find("UILoginNotice") then
            	return 
            end

            local notics = versionData.notics
            self.nodes.ListView_btn:removeAllItems()
            self.btnList= {}
            self.notics = notics
            for i,v in ipairs(notics) do
            	local item = self.nodes.Button_btn:clone()
            	
            	g_seekWidgetByName(item, "Image_new"):setVisible(v.flag == "1")
            	item.content = v.content
            	item.channel = i
            	self.nodes.ListView_btn:pushBackCustomItem(item)
            	table.insert(self.btnList, item)
            	self:addTouchEventListenerWithType(item, handler(self, self.chooseNoticeFunc))
            	item.Text_notice = g_seekWidgetByName(item, "Text_btn"):setString(v.title)
            end

            if self.btnList[1] then
            	self:chooseNoticeFunc(self.btnList[1])
            end
        end
            

        -- else
        --     print("更新请求失败。。。")
        --     self:destroyHttp()
        --     self:checkNotice()
        -- end
end

function UILoginNotice:chooseNoticeFunc( sender )
	for i,v in ipairs(self.nodes.ListView_btn:getItems()) do
		v:setBright(true)
		-- v.Text_notice:enableOutline(cc.c3b(0,0,0),2)
		v.Text_notice:setColor(cc.c3b(242,226,176))
	end
	self.channel = sender.channel
	sender:setBright(false)
	-- sender.Text_notice:enableOutline(cc.c3b(0,0,0),2)
	sender.Text_notice:setColor(cc.c3b(113,49,11))
	
	self.nodes.ListView_explain:removeAllItems()
	local Text_chat = self.nodes.Text_explain:clone()
	local width = Text_chat:getContentSize().width

	for i,v in ipairs(string.split(sender.content, "\n")) do
		local Text_chat_info_content , calWidth = g_createRichLabelByCopy(Text_chat, "#C(#4C4B56)"..v)
		Text_chat_info_content:setContentSize(width, 0)
		Text_chat_info_content:ignoreContentAdaptWithSize(false)
		Text_chat_info_content:formatText()
		self.nodes.ListView_explain:pushBackCustomItem(Text_chat_info_content)
	end



	
end

function UILoginNotice:destroyHttp()
    if self.m_http then 
        self.m_http:destroy()
    end 
end


return UILoginNotice