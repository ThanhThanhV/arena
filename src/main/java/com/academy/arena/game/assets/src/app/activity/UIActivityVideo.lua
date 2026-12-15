--觉醒试炼录像
local UIActivityVideo = class('UIActivityVideo', UIBase)

function UIActivityVideo:onInit()
	self.csbPath = 'res/ccs/UIActivityVideo.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self.selectIndex = self._args[1]
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_34.png",self)
	local data = TrainingCache.getReport(self.selectIndex)
	if #data == 0 then
		self.nodes.Text_no_list_des:show()
	else
		self.nodes.Text_no_list_des:hide()
	end
	for i,v in ipairs(data) do
		local Panel_video_lov = self.nodes.Panel_video_lov:clone()
		local Image_head = g_seekWidgetByName(Panel_video_lov,"Image_head")
		g_setPlayerIcon(self,Image_head, v.headid,v.headframe)
 		local Image_1 = g_seekWidgetByName(Panel_video_lov,"Image_1")
 		Image_1:hide()
 		local Text_name = g_seekWidgetByName(Panel_video_lov,"Text_name")
 		Text_name:setString(v.name)
 		local Text_str = g_seekWidgetByName(Panel_video_lov,"Text_str")
 		Text_str:setString(string.format(g_getStrById(1377), v.fightpower))
 		local Button_look = g_seekWidgetByName(Panel_video_lov,"Button_look")
		Button_look.data = v
		self.nodes.ListView_video:pushBackCustomItem(Panel_video_lov)
		self:addTouchEventListenerWithType(Button_look, handler(self, self.lookVideo))
	end
end

function UIActivityVideo:lookVideo(sender)
	g_fightVideo(sender.data.battleid)
end

return UIActivityVideo