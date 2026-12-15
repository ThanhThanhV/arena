local UISupremeLevelDes = class("UISupremeLevelDes",UIBase)

function UISupremeLevelDes:onInit( ... )
    self.csbPath = "res/ccs/UISupremeLevelDes.csb"
    self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_155.png",self)
    self.ListView_explain = g_seekWidgetByName(self._root,"ListView_explain")
    self.Panel_explain = g_seekWidgetByName(self._root,"Panel_explain")
    self.Panel_title = g_seekWidgetByName(self._root,"Panel_title")
    self.ruleId = self._args[1]
	self.ruleDes = self._args[2]
	self.ruleData = self._args[3]

    self.ListView_explain:removeAllItems()


    local width = self.nodes.Text_explain:getContentSize().width
	g_seekWidgetByName(self._root,"Text_title")
	if self.ruleDes then
		local Panel_title = self.Panel_title:clone()
		local text = g_seekWidgetByName(Panel_title,"Text_title")
		local context = g_getStrById(1252)
		text:setString(context)
		self.ListView_explain:pushBackCustomItem(Panel_title)
		local rules = string.split(self.ruleDes, '|')
		for i,v in ipairs(rules) do
			local Panel_explain = self.Panel_explain:clone()
			local Text_chat = g_seekWidgetByName(Panel_explain, "Text_explain")
			local context = v
			local Text_chat_info_content , calWidth = g_createRichLabelByCopy(Text_chat, "#C(#333E5F)"..context)
			Text_chat_info_content:setContentSize(width, 0)
			Text_chat_info_content:ignoreContentAdaptWithSize(false)
			Text_chat_info_content:formatText()
			Panel_explain:setContentSize(width,Text_chat_info_content:getContentSize().height)
			self.ListView_explain:pushBackCustomItem(Panel_explain)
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
					self.ListView_explain:pushBackCustomItem(Panel_title)
				else
					index = index + 1
					local Panel_explain = self.Panel_explain:clone()
					local Text_chat = g_seekWidgetByName(Panel_explain, "Text_explain")
					local context = g_getStrById(p)
					local Text_chat_info_content , calWidth = g_createRichLabelByCopy(Text_chat, "#C(#333E5F)"..string.format(context, self.ruleData[index])..'.00%')
					Text_chat_info_content:setContentSize(width, 0)
					Text_chat_info_content:ignoreContentAdaptWithSize(false)
					Text_chat_info_content:formatText()
					Panel_explain:setContentSize(width,Text_chat_info_content:getContentSize().height)
					self.ListView_explain:pushBackCustomItem(Panel_explain)

				end
				
			end
		end
	else
		local rules = g_tab("TAB_Rule",tonumber(self.ruleId), "u_describeid")
		dump(rules)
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
						self.ListView_explain:pushBackCustomItem(Panel_title)
					else
						local Panel_explain = self.Panel_explain:clone()
						local Text_chat = g_seekWidgetByName(Panel_explain, "Text_explain")
						local context = g_getStrById(p)
						local Text_chat_info_content , calWidth = g_createRichLabelByCopy(Text_chat, "#C(#333E5F)"..context)
						Text_chat_info_content:setContentSize(width, 0)
						Text_chat_info_content:ignoreContentAdaptWithSize(false)
						Text_chat_info_content:formatText()
						Panel_explain:setContentSize(width,Text_chat_info_content:getContentSize().height)
						self.ListView_explain:pushBackCustomItem(Panel_explain)

					end
					
				end
			else
				local Panel_explain = self.Panel_explain:clone()
				local Text_chat = g_seekWidgetByName(Panel_explain, "Text_explain")
				local context = g_getStrById(v[1])
				local Text_chat_info_content , calWidth = g_createRichLabelByCopy(Text_chat, "#C(#333E5F)"..context)
				Text_chat_info_content:setContentSize(width, 0)
				Text_chat_info_content:ignoreContentAdaptWithSize(false)
				Text_chat_info_content:formatText()
				Panel_explain:setContentSize(width,Text_chat_info_content:getContentSize().height)

				self.ListView_explain:pushBackCustomItem(Panel_explain)

			end
		end

		
	end
end

return UISupremeLevelDes