local UIRightAgeTips = class("UIRightAgeTips",UIBase)

function UIRightAgeTips:onInit()
	self.csbPath = "res/ccs/UIRightAgeTips.csb"
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))

	for i,v in ipairs({3001, 3002, 3003, 3004}) do
		local Text_explain = self.nodes.Text_explain:clone()
		local Text_chat_info_content , calWidth = g_createRichLabelByCopy(Text_explain, "#C(#333E5F)"..g_tab("TAB_local", v, 's_Describe_cn', true))
		Text_chat_info_content:setContentSize(self.nodes.Text_explain:getContentSize().width, 0)
		Text_chat_info_content:ignoreContentAdaptWithSize(false)
		Text_chat_info_content:formatText()
		self.nodes.ListView_explain:pushBackCustomItem(Text_chat_info_content)
	end
end

return UIRightAgeTips