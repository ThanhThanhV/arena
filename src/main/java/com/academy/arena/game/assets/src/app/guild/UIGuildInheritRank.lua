local UIGuildInheritRank = class("UIGuildInheritRank",UIBase)

function UIGuildInheritRank:onInit()
	self.csbPath = "res/ccs/UIGuildInheritRank.csb"
	self:createNode()
	self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.Button_close = g_seekWidgetByName(self._root,"Button_close",handler(self,self.close))
	g_seekWidgetByName(self._root,"Text_back")
	g_seekWidgetByName(self._root,"Text_title")
	g_seekWidgetByName(self._root,"Text_des")
	g_seekWidgetByName(self._root,"Text_close")
	
	self.Panel_item = g_seekWidgetByName(self._root,"Panel_item"):hide()
	self.ListView_man = g_seekWidgetByName(self._root,"ListView_man")

	local members = {}
	for i,v in ipairs(GuildCache.myGuildData.member) do
		if v.playerid ~= GuildCache.myGuildData.chairmanid then
			table.insert(members,v)
		end
	end
	local parm = g_tab("TAB_GlobleValue",94,"Value")
	table.sort( members, function (a,b)
		return a.enliven + a.lv*parm > b.enliven + b.lv*parm
	end )

	for i,v in ipairs(members) do
		if i == 3 then
			break
		end
		local Panel_item = self.Panel_item:clone():show()
		-- g_seekWidgetByName(Panel_item,"Text_rank"):setString(g_getStrById(421)..i)
		local Image_rank = g_seekWidgetByName(Panel_item,"Image_rank")
		Image_rank:loadTexture("number_"..i..".png",1)
		Image_rank:ignoreContentAdaptWithSize(true)
		g_seekWidgetByName(Panel_item,"Text_name"):setString(v.name)
		g_seekWidgetByName(Panel_item,"Text_level"):setString(v.lv)
		g_seekWidgetByName(Panel_item,"Text_active"):setString(g_getStrById(395)..v.enliven)
		g_seekWidgetByName(Panel_item,"Text_pos"):setString(g_tab("TAB_GuildAuthority",v.authority,"s_AuthName"))
		self.ListView_man:addChild(Panel_item)
	end
end

return UIGuildInheritRank