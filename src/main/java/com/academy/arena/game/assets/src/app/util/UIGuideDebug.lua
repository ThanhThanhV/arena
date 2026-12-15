--
-- Author: lxx
-- Date: 2019-04-17 15:13:34
-- 新手引导debug模式

local UIGuideDebug = class("UIGuideDebug",UIBase)

function UIGuideDebug:onInit()
	self.csbPath = "res/ccs/UIGuideDebug.csb"
	self:createNode()
	self:updateUI()
end

function UIGuideDebug:updateUI()
	local curGuideId = G_BEGINNER_GUIDE_ID 
	g_seekWidgetByName(self._root, "Text_curId"):setString(curGuideId)
	local guideInfo = g_tab("TAB_RookieGuide", curGuideId)
	if guideInfo then
		g_seekWidgetByName(self._root, "Text_nextId"):setString(guideInfo.NextID)
	end
	
	g_seekWidgetByName(self._root, "Text_curMaxLevel"):setString(ChapterCache.MaxLevel)
	self.TextField_jump = g_seekWidgetByName(self._root, "TextField_jump")
	g_seekWidgetByName(self._root, "Button_jump", handler(self, self.jumpFunc))
	self.ListView_1 = g_seekWidgetByName(self._root, "ListView_1")
	self.Panel_mark = g_seekWidgetByName(self._root, "Panel_mark")


	self.ListView_1:removeAllItems()
	for k,info in ipairs(g_tabSrc("TAB_RookieGuidLv")) do
        -- if k>0 then
            local isFinish = g_isFinishByIndex(G_MARK_GUIDE, k)
            local item = self.Panel_mark:clone()
            local Text_guideName = g_seekWidgetByName(item, "Text_guideName")
            Text_guideName:setString(info.s_Name..":")
            local mark = g_seekWidgetByName(item, "mark")
            if isFinish then
            	mark:setString("完成")
            	mark:setColor(cc.c3b(0x15, 0xea, 0x15))
            else
            	mark:setString("未完成")
            	mark:setColor(cc.c3b(0xff, 0, 0))
            end
            local data = info.u_Trigger
            local lv = g_seekWidgetByName(item, "lv")
            local num = g_seekWidgetByName(item, "num")
			if data[1] == 1 then
				lv:setString("等级:")
				num:setString(data[2])
			elseif data[1] == 2 then
				lv:setString("关卡:")
				num:setString(data[2])
			end

            self.ListView_1:pushBackCustomItem(item)
        -- end
    end

    for i=1,7 do
    	local btn = g_seekWidgetByName(self._root, "Button_activity"..i, handler(self, self.openActivityFunc))
    	btn.index = i
    end
    
end

function UIGuideDebug:openActivityFunc(sender)
	local index = sender.index
	if index == 1 then
		g_openDlgWithName("UIActivityAdd")
		self:close()
	elseif index == 2 then
		g_openDlgWithName("UIActivityCarnival")
		self:close()
	elseif index == 3 then
		g_openDlgWithName("UIActivityFirst",DlgManager._border)
		self:close()
	elseif index == 4 then
		g_openDlgWithName("UIActivityFlash")
		self:close()
	elseif index == 5 then
		g_openDlgWithName("UIActivityRewards")
		self:close()
	elseif index == 6 then
		g_openDlgWithName("UIActivitySeven")
		self:close()
	elseif index == 7 then
		g_openDlgWithName("UIActivityWelfare")
		self:close()
	end


end

function UIGuideDebug:jumpFunc()
	-- local id = self.TextField_jump:getString()
	-- g_saveNextGuideIndex(tonumber(id))
	-- print(tonumber(id))
	-- self:updateUI()
end

return UIGuideDebug
