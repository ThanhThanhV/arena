local UIITreasureRecord = class('UIITreasureRecord', UIBase)

function UIITreasureRecord:onInit()
	self.csbPath = 'res/ccs/UIITreasureRecord.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_153.png",self)
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self.nodes.Text_title:setString(g_getStrById(963))
	self.nodes.Text_title_1:setString(g_getStrById(2763))
	for i,v in ipairs(TreasureCache.luckdraw.mylog) do
		local Panel_explain = self.nodes.Panel_explain:clone()
		local Text_explain = g_seekWidgetByName(Panel_explain, 'Text_explain')
		local log = TreasureCache.luckdraw.mylog[i]
		local u_Price = g_tab('TAB_TreasureLotteryWeight', log.rewardid, 'u_Price')
		local logitem = g_tab("TAB_Item", u_Price[1])
		local s_Name = logitem.s_Name
		dump(logitem.ItemType)
		if logitem.ItemType == 10001 then
			local quil = {
		        2773,2774,2775
		    }
			local attData = g_tab("TAB_Treasure",u_Price[1])
		    s_Name = "["..g_getStrById(quil[attData.Grade]).."]"..s_Name
		end
		local logstr = string.format(g_getStrById(2769), g_tab("TAB_Color",logitem.Quality + 1,"s_Color"), s_Name..'*'..u_Price[2])
		if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
			local tc, tw = g_createRichLabelByCopy(Text_explain, logstr)
			local width = math.min(Text_explain:getContentSize().width,tw + 20)
			tc:setContentSize(width,0)
			tc:ignoreContentAdaptWithSize(false)
			tc:formatText()
			Panel_explain:setContentSize(width, tc:getContentSize().height + 10)
		else
			g_createRichLabelByCopy(Text_explain, logstr)
		end
		self.nodes.ListView_personal:pushBackCustomItem(Panel_explain)
	end
	for i,v in ipairs(TreasureCache.luckdraw.slog) do
		local Panel_explain = self.nodes.Panel_explain:clone()
		local Text_explain = g_seekWidgetByName(Panel_explain, 'Text_explain')
		local log = TreasureCache.luckdraw.slog[i]
		local u_Price = g_tab('TAB_TreasureLotteryWeight', log.rewardid, 'u_Price')
		local logitem = g_tab("TAB_Item", u_Price[1])
		local s_Name = logitem.s_Name
		dump(logitem.ItemType)
		if logitem.ItemType == 10001 then
			local quil = {
		        2773,2774,2775
		    }
			local attData = g_tab("TAB_Treasure",u_Price[1])
		    s_Name = "["..g_getStrById(quil[attData.Grade]).."]"..s_Name
		end
		local logstr = string.format(g_getStrById(2770), log.name, g_tab("TAB_Color",logitem.Quality + 1,"s_Color"), s_Name..'*'..u_Price[2])
		if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
			local tc, tw = g_createRichLabelByCopy(Text_explain, logstr)
			local width = math.min(Text_explain:getContentSize().width,tw + 20)
			tc:setContentSize(width,0)
			tc:ignoreContentAdaptWithSize(false)
			tc:formatText()
			Panel_explain:setContentSize(width, tc:getContentSize().height + 10)
		else
			g_createRichLabelByCopy(Text_explain, logstr)
		end
		self.nodes.ListView_all:pushBackCustomItem(Panel_explain)
	end
end

return UIITreasureRecord