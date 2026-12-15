local UIGuildList = class("UIGuildList",UIBase)

function UIGuildList:onInit()
	self.csbPath = "res/ccs/UIGuildList.csb"
	self:createNode()
	self.Button_back = g_seekWidgetByName(self._root,"Button_back",handler(self,self.close))

	self.Button_accede = g_seekWidgetByName(self._root,"Button_accede",handler(self,self.oneKeyJoin))
	self.ListView_join_content = g_seekWidgetByName(self._root,"ListView_join_content")

	self.Panel_join_item = g_seekWidgetByName(self._root,"Panel_join_item")
	g_seekWidgetByName(self._root,"Text_accede")
	NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_LIST_REQ)
	g_main_home_title:hide()
end

function UIGuildList:onExit( ... )
	if g_main_home_title then
		g_main_home_title:show()
	end
end


function UIGuildList:oneKeyJoin()
	NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_AUTO_ENTER_REQ)
end

function UIGuildList:updateItems(Panel_join_item)
	local data = Panel_join_item.data
	if not Panel_join_item.root then
		return
	end
	local v = data
	print("------------",Panel_join_item.index)
	local Image_rank = g_seekWidgetByName(Panel_join_item,"Image_rank")
	local Text_rank_num = g_seekWidgetByName(Panel_join_item,"Text_rank_num")
	local Image_join_head = g_seekWidgetByName(Panel_join_item,"Image_join_head")
	local Text_join_name = g_seekWidgetByName(Panel_join_item,"Text_join_name")
	local Text_join_man_num = g_seekWidgetByName(Panel_join_item,"Text_join_man_num")
	local Text_limit_lev_num = g_seekWidgetByName(Panel_join_item,"Text_limit_lev_num")
	local Button_apply = g_seekWidgetByName(Panel_join_item,"Button_apply",handler(self,self.joinGuild))
	self.Button_apply = Button_apply
	Button_apply.needlv = v.needlv
	Button_apply.id = v.id
	g_seekWidgetByName(Panel_join_item,"Text_join_man")
	local Text_limit_lev = g_seekWidgetByName(Panel_join_item,"Text_limit_lev")
	local Text_apply = g_seekWidgetByName(Panel_join_item,"Text_apply")
	local Text_join_lv = g_seekWidgetByName(Panel_join_item,"Text_join_lv")
	local Text_join_man_lv = g_seekWidgetByName(Panel_join_item,"Text_join_man_lv")
	Text_join_man_lv:setString(v.lv)
	Button_apply.Text_apply = Text_apply
	Text_join_name:setString(v.name)
	Text_join_man_num:setString(v.curr_member.."/"..v.max_member)
	if g_player.lv >= v.needlv then
		if v.verify == 1 then
			Text_limit_lev:setString(g_getStrById(1097))
			Text_limit_lev:setColor(cc.c3b(47,47,47))
		else
			Text_limit_lev:setString(g_getStrById(1096))
			Text_limit_lev:setColor(cc.c3b(47,47,47))
		end
	else
		Text_limit_lev:setString(g_getStrById(402)..v.needlv)
		Text_limit_lev:setColor(g_getColor(5))
	end


	if Panel_join_item.index <= 3 then
		Text_rank_num:setString("")
		Image_rank:show()
		Image_rank:loadTexture("number_"..Panel_join_item.index..".png",1)
		Image_rank:ignoreContentAdaptWithSize(true)
	else
		Text_rank_num:setString(Panel_join_item.index)
		Image_rank:hide()
	end
	g_loadTextureByCode(Image_join_head,"res/icon/UIGuild/guild_head_icon_".. v.icon .. ".png",self)

	if table.indexof(GuildCache.myRequestId,v.id) then
		Button_apply:getVirtualRenderer():setState(1)
		Button_apply:setTouchEnabled(false)
		Text_apply:setString(g_getStrById(414))

	else
		Button_apply:getVirtualRenderer():setState(0)
		Button_apply:setTouchEnabled(true)
		Text_apply:setString(g_getStrById(403))
	end
end

-- function UIGuildList:update( )
-- 	if self.ListView_join_content then
-- 		local innerSize = self.ListView_join_content:getInnerContainerSize()
--         local listviewSize = self.ListView_join_content:getContentSize()
--         local direct = self.ListView_join_content:getDirection()
--         local posY = self.ListView_join_content:getInnerContainer():getPositionY()
--         if posY ~= self.ListView_join_content.posY then
-- 	        for i,item in ipairs(self.ListView_join_content:getItems()) do
-- 	            local itemSize = item:getContentSize()
-- 	            local itemPosY = item:getPositionY()
-- 	            -- aa = bb +cc 
-- 	            if 0 <= itemPosY + posY + itemSize.height*2 and listviewSize.height + itemSize.height*2 >= itemPosY + posY then
-- 	                item:reload()
-- 	            else
-- 	                item:unload()
-- 	            end
-- 	        end
-- 	        self.ListView_join_content.posY = self.ListView_join_content:getInnerContainer():getPositionY()
--         end
--     end
-- end

function UIGuildList:drawGuildList()
	-- dump(GuildCache.guildList)
	self.ListView_join_content:removeAllItems()
	table.sort( GuildCache.guildList, function (a,b)
		return a.lv > b.lv
	end )
	-- for i,v in ipairs(GuildCache.guildList) do
	-- 	local Panel_join_item = ListCell:create(self.Panel_join_item, v, i, 8, handler(self,self.updateItems))
	-- 	-- local Panel_join_item = self.Panel_join_item:clone():show()
	-- 	self.ListView_join_content:pushBackCustomItem(Panel_join_item)
	-- end
	-- self.ListView_join_content.posY = self.ListView_join_content:getInnerContainer():getPositionY()


	local args = {
		    parentUI = self, -- 父节点
		    listView = self.ListView_join_content, -- 列表
		    num = 1, --每行多少列
		    datas = GuildCache.guildList, --所有数据
		    item = self.nodes.Panel_join_item, -- 需要多次创建的控件
		    updateFunc = handler(self,self.updateItems), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		    itemAction = nil, -- 控件效果 有默认的
		    parentLayer = nil, -- 默认参数 可以不传
		    boder = nil, -- 默认参数 可以不传 会自动计算
		    index = nil, -- 默认参数 可以不传 默认从1 开始
		    haveAction = nil, -- 是否要动画
		    showNum = 8 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		}
	g_createListViewItemNew(args)

	-- dump(GuildCache.myRequestId)
end

function UIGuildList:joinGuild(sender)
	if g_player.lv < sender.needlv then
		g_showTipsById(333)
		return
	end

	if g_server_time < g_player.exit_faction_time + g_tab("TAB_GlobleValue",42,"Value") then
		g_showTipsById(942)
		return
	end

	if #GuildCache.myRequestId >= g_tab("TAB_GlobleValue",43,"Value") then
		g_showTipsById(913)
		return
	end

	local reader = faction_pb.MSG_FACTION_REQUEST_REQ()
	reader.factionid = sender.id
	NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_REQUEST_REQ,reader)
	self.Button_apply = sender
	self.joinGuildId = sender.id
end

function UIGuildList:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_FACTION_LIST_RESP then
		self:drawGuildList()
	elseif msgId == msg_pb.MSGID_FACTION_AUTO_ENTER_RESP then
		if reader.returncode == 0 then
			NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_INFO_REQ)
			g_openDlgWithName("UIGuildHall",DlgManager._ui)
			g_closeDlgWithName("UIGuildHome")
			self:close()
		end
	elseif msgId == msg_pb.MSGID_FACTION_REQUEST_RESP then
		if not table.indexof(GuildCache.myRequestId,self.joinGuildId) then
			table.insert(GuildCache.myRequestId,self.joinGuildId)
			self.Button_apply:getVirtualRenderer():setState(1)
			self.Button_apply:setTouchEnabled(false)
			self.Button_apply.Text_apply:setString(g_getStrById(414))
		end
	end
end

return UIGuildList