local UILoginAgree = class('UILoginAgree', UIBase)

function UILoginAgree:onInit()
	self.csbPath = 'res/ccs/UILoginAgree.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_42.png",self)
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	local Text_chat = self.nodes.Text_publicword:clone()
	local width = Text_chat:getContentSize().width
	if self._args.sender == 'Privacy' then
		local tab = g_tabSrc('TAB_Privacy',nil,true)
		self.nodes.Text_Title:setString(g_tab("TAB_local",1990,"s_Describe_cn",true))
		for i,v in ipairs(tab) do
			if v.Type == 1 then
				local Panel_title = self.nodes.Panel_title:clone()
				local text = g_seekWidgetByName(Panel_title,"Text_title")
				local context = g_getStrById(p)
				local Text_chat_info_content , calWidth = g_createRichLabelByCopy(text, "#C(#333E5F)".. v.s_Privacy)
				Text_chat_info_content:setContentSize(width, 0)
				Text_chat_info_content:ignoreContentAdaptWithSize(false)
				Text_chat_info_content:formatText()
				self.nodes.ListView_publicword:pushBackCustomItem(Panel_title)
			elseif v.Type == 2 then
				local Text_chat_info_content , calWidth = g_createRichLabelByCopy(Text_chat, "#C(#333E5F)"..v.s_Privacy)
				Text_chat_info_content:setContentSize(width, 0)
				Text_chat_info_content:ignoreContentAdaptWithSize(false)
				Text_chat_info_content:formatText()
				self.nodes.ListView_publicword:pushBackCustomItem(Text_chat_info_content)
			end
		end
	else
		local tab = g_tabSrc('TAB_UserAgree',nil,true)
		self.nodes.Text_Title:setString(g_tab("TAB_local",2007,"s_Describe_cn",true))
		for i,v in ipairs(tab) do
			if v.Type == 1 then
				local Panel_title = self.nodes.Panel_title:clone()
				local text = g_seekWidgetByName(Panel_title,"Text_title")
				local context = g_getStrById(p)
				local Text_chat_info_content , calWidth = g_createRichLabelByCopy(text, "#C(#333E5F)".. v.s_UserAgree)
				Text_chat_info_content:setContentSize(width, 0)
				Text_chat_info_content:ignoreContentAdaptWithSize(false)
				Text_chat_info_content:formatText()
				self.nodes.ListView_publicword:pushBackCustomItem(Panel_title)
			elseif v.Type == 2 then
				local Text_chat_info_content , calWidth = g_createRichLabelByCopy(Text_chat, "#C(#333E5F)"..v.s_UserAgree)
				Text_chat_info_content:setContentSize(width, 0)
				Text_chat_info_content:ignoreContentAdaptWithSize(false)
				Text_chat_info_content:formatText()
				self.nodes.ListView_publicword:pushBackCustomItem(Text_chat_info_content)
			end
		end
	end
end

return UILoginAgree