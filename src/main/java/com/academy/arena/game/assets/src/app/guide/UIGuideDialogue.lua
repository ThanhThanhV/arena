local UIGuideDialogue = class("UIGuideDialogue",UIBase)

function UIGuideDialogue:onInit()
	self.csbPath = "res/ccs/UIGuide.csb"
	self:createNode()

	-- g_seekWidgetByName(self._root,"Text_using_des")
	-- local Text_des = g_seekWidgetByName(self._root,"Text_des")	
	-- local Image_tips = g_seekWidgetByName(self._root,"Image_tips")	
	
	-- local u_Pos
	-- if not UserDataCache.playinfo.sellTower and g_is_show_sell_task and  g_checkFuncOpenLevel(20) and g_isAutoComposeTower then
	-- 	Text_des:setString(g_tab("TAB_Guide",30,"s_Dialogue"))
	-- 	u_Pos = g_tab("TAB_Guide",30,"u_Pos")
	-- else
	-- 	Text_des:setString(g_tab("TAB_Guide",UserDataCache.playinfo.learnTaskId,"s_Dialogue"))	
	-- 	u_Pos = g_tab("TAB_Guide",UserDataCache.playinfo.learnTaskId,"u_Pos")
	-- end
	
	-- if u_Pos [1] then
	-- 	Image_tips:setPosition(Image_tips:getPositionX() +  u_Pos[1],Image_tips:getPositionY() + u_Pos[2])
	-- end
end

return UIGuideDialogue