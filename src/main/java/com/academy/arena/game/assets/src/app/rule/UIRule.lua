local UIRule = class("UIRule", UIBase)

function UIRule:onInit()
	self.csbPath = "res/ccs/UIRule.csb"
	self.ruleId = self._args[1]
	self.ruleDes = self._args[2]
	self.ruleData = self._args[3]
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_42.png",self)
	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.ListView_publicword = g_seekWidgetByName(self._root, "ListView_explain")
	self.Panel_title = g_seekWidgetByName(self._root,"Panel_title")
	self.Panel_explain = g_seekWidgetByName(self._root,"Panel_explain")

	self.ListView_publicword:removeAllItems()



	-- local Text_chat = self.Text_publicword:clone()

	-- local Panel_title = 
	local width = self.nodes.Text_explain:getContentSize().width
	g_seekWidgetByName(self._root,"Text_title")
	if self.ruleDes then
		local Panel_title = self.Panel_title:clone()
		local text = g_seekWidgetByName(Panel_title,"Text_title")
		local context = g_getStrById(1252)
		text:setString(context)
		self.ListView_publicword:pushBackCustomItem(Panel_title)
		local rules = string.split(self.ruleDes, '|')
		for i,v in ipairs(rules) do
			local Panel_explain = self.Panel_explain:clone()
			local Text_chat = g_seekWidgetByName(Panel_explain, "Text_explain")
			local context = v
			local Text_chat_info_content ,calWidth
			if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" then
				Text_chat_info_content , calWidth = g_createRichLabelByCopy(Text_chat, "#C(#333E5F)"..context,nil,nil,35)
			else
				Text_chat_info_content , calWidth = g_createRichLabelByCopy(Text_chat, "#C(#333E5F)"..context)
			end
			Text_chat_info_content:setContentSize(width, 0)
			Text_chat_info_content:ignoreContentAdaptWithSize(false)
			Text_chat_info_content:formatText()
			Panel_explain:setContentSize(width,Text_chat_info_content:getContentSize().height)
			self.ListView_publicword:pushBackCustomItem(Panel_explain)
		end
	elseif self.ruleData then
		local rules = g_tab("TAB_Rule",tonumber(self.ruleId), "u_describeid")
		local index = 0
		for i,v in ipairs(rules) do
			for k,p in ipairs(v) do
				if k == 1 then
					local Panel_title = self.Panel_title:clone()
					local text = g_seekWidgetByName(Panel_title,"Text_title")
					local context = g_getStrById(p)
					text:setString(context)
					-- local Text_chat_info_content , calWidth = g_createRichLabelByCopy(text, "#C(#333E5F)".. context)
					-- Text_chat_info_content:setContentSize(width, 0)
					-- Text_chat_info_content:ignoreContentAdaptWithSize(false)
					-- Text_chat_info_content:formatText()
					self.ListView_publicword:pushBackCustomItem(Panel_title)
				else
					index = index + 1
					local Panel_explain = self.Panel_explain:clone()
					local Text_chat = g_seekWidgetByName(Panel_explain, "Text_explain")
					local context = g_getStrById(p)
					local Text_chat_info_content , calWidth 
					if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" then
						Text_chat_info_content , calWidth  = g_createRichLabelByCopy(Text_chat, "#C(#333E5F)"..string.format(context, self.ruleData[index])..'.00%',nil,nil,35)
					else
						Text_chat_info_content , calWidth  = g_createRichLabelByCopy(Text_chat, "#C(#333E5F)"..string.format(context, self.ruleData[index])..'.00%')
					end
					Text_chat_info_content:setContentSize(width, 0)
					Text_chat_info_content:ignoreContentAdaptWithSize(false)
					Text_chat_info_content:formatText()
					Panel_explain:setContentSize(width,Text_chat_info_content:getContentSize().height)
					self.ListView_publicword:pushBackCustomItem(Panel_explain)

				end
				
			end
		end
	else
		local rules = g_tab("TAB_Rule",tonumber(self.ruleId), "u_describeid")
		-- dump(rules)
		for i,v in ipairs(rules) do
			if #v >=2 then
				for k,p in ipairs(v) do
					if k == 1 then
						local Panel_title = self.Panel_title:clone()
						local text = g_seekWidgetByName(Panel_title,"Text_title")
						local context = g_getStrById(p)
						text:setString(context)
						-- local Text_chat_info_content , calWidth = g_createRichLabelByCopy(text, "#C(#333E5F)".. context)
						-- Text_chat_info_content:setContentSize(width, 0)
						-- Text_chat_info_content:ignoreContentAdaptWithSize(false)
						-- Text_chat_info_content:formatText()
						self.ListView_publicword:pushBackCustomItem(Panel_title)
					else
						local Panel_explain = self.Panel_explain:clone()
						local Text_chat = g_seekWidgetByName(Panel_explain, "Text_explain")
						local context = g_getStrById(p)
						local Text_chat_info_content ,calWidth
						if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" then
							Text_chat_info_content , calWidth = g_createRichLabelByCopy(Text_chat, "#C(#333E5F)"..context,nil,nil,35)
						else
							Text_chat_info_content , calWidth = g_createRichLabelByCopy(Text_chat, "#C(#333E5F)"..context)
						end
						Text_chat_info_content:setContentSize(width, 0)
						Text_chat_info_content:ignoreContentAdaptWithSize(false)
						Text_chat_info_content:formatText()
						Panel_explain:setContentSize(width,Text_chat_info_content:getContentSize().height)
						self.ListView_publicword:pushBackCustomItem(Panel_explain)

					end
					
				end
			else
				local Panel_explain = self.Panel_explain:clone()
				local Text_chat = g_seekWidgetByName(Panel_explain, "Text_explain")
				local context = g_getStrById(v[1])
				local Text_chat_info_content ,calWidth
				if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" then
					Text_chat_info_content , calWidth = g_createRichLabelByCopy(Text_chat, "#C(#333E5F)"..context,nil,nil,35)
				else
					Text_chat_info_content , calWidth = g_createRichLabelByCopy(Text_chat, "#C(#333E5F)"..context)
				end
				Text_chat_info_content:setContentSize(width, 0)
				Text_chat_info_content:ignoreContentAdaptWithSize(false)
				Text_chat_info_content:formatText()
				Panel_explain:setContentSize(width,Text_chat_info_content:getContentSize().height)

				self.ListView_publicword:pushBackCustomItem(Panel_explain)

			end
		end

		
	end

end

function UIRule:onMessage(msgId,reader)

end

return UIRule