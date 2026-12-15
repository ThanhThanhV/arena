--
-- Author: lxx
-- Date: 2019-02-15 14:02:53
-- 联盟战斗规则
local UIGuildRule = class("UIGuildRule", UIBase)

function UIGuildRule:onInit()
	self.csbPath = "res/ccs/UIGuildRule.csb"
	self.ruleId = self._args[1]
	self:createNode()
	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.ListView_publicword = g_seekWidgetByName(self._root, "ListView_publicword")
	self.Text_publicword = g_seekWidgetByName(self._root, "Text_publicword")


	self.ListView_publicword:removeAllItems()
	local Text_chat = self.Text_publicword:clone()
	local width = Text_chat:getContentSize().width
	g_seekWidgetByName(self._root,"Text_title")
	g_seekWidgetByName(self._root,"Text_close")
	local rules = g_tab("TAB_Rule",self.ruleId, "u_describeid")
	for i,v in ipairs(rules) do
		local context = g_getStrById(v)
		local Text_chat_info_content , calWidth = g_createRichLabelByCopy(Text_chat, "#C(#323B46)"..context)
		Text_chat_info_content:setContentSize(width, 0)
		Text_chat_info_content:ignoreContentAdaptWithSize(false)
		Text_chat_info_content:formatText()

		self.ListView_publicword:pushBackCustomItem(Text_chat_info_content)
	end

end

function UIGuildRule:onMessage(msgId,reader)

end

return UIGuildRule

