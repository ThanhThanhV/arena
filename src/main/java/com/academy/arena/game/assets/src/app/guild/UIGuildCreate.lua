local UIGuildCreate = class("UIGuildCreate",UIBase)


function UIGuildCreate:onInit()
	self.csbPath = "res/ccs/UIGuildCreate.csb"
	self:createNode()
	self.headIcon = 0

	if GAME_NAME == "xiyou" then
		g_main_home:hide()
	end
	self.Button_back = g_seekWidgetByName(self._root,"Button_back",handler(self,self.closeUI))
	g_seekWidgetByName(self._root,"Text_3")
	local TextField_name_input = g_seekWidgetByName(self._root,"TextField_name_input")
	local TextField_notice_input = g_seekWidgetByName(self._root,"TextField_notice_input")
	-- self.TextField_name_input = g_replaceInputFiled(TextField_name_input, "", TextField_name_input:getColor(), 20,nil,nil,nil,1,g_getStrById(406))
	-- self.TextField_name_input:setString(g_getStrById(406))
	-- self.TextField_notice_input = g_replaceInputFiled(TextField_notice_input, "", TextField_notice_input:getColor(), 20,nil,nil,nil,1,g_getStrById(557))
	self.Image_head_icon = g_seekWidgetByName(self._root,"Image_head_icon")
	self.Button_found_choose = g_seekWidgetByName(self._root,"Button_found_choose",handler(self,self.selectGuildHead))

	local Text_money_num = g_seekWidgetByName(self._root,"Text_money_num")
	-- Text_money_num:setString(g_tab("TAB_GlobleValue",44,"Value"))

	self.Button_found = g_seekWidgetByName(self._root,"Button_found",handler(self,self.createGuild))
	local Image_money = g_seekWidgetByName(self._root,"Image_money")
	local icon = g_tab("TAB_Item",GameConst.IT_DIAMOND,"Icon")
	-- Image_money:loadTexture("item_"..icon..".png")
	g_seekWidgetByName(self._root,"Text_found")
	g_seekWidgetByName(self._root,"Text_found_choose")
	self.Image_no_list = g_seekWidgetByName(self._root,"Image_no_list"):hide()
	self.Button_guildlist = g_seekWidgetByName(self._root,"Button_guildlist",handler(self,self.changeType))
	self.Button_guildcreate = g_seekWidgetByName(self._root,"Button_guildcreate",handler(self,self.changeType))
	self.Button_guildfind = g_seekWidgetByName(self._root,"Button_guildfind",handler(self,self.changeType))


	self.Panel_guildlist = g_seekWidgetByName(self._root,"Panel_guildlist")
	self.Panel_guildcreate = g_seekWidgetByName(self._root,"Panel_guildcreate")
	self.Panel_guildfind = g_seekWidgetByName(self._root,"Panel_guildfind")
	self.Panel_guildfindresult = g_seekWidgetByName(self._root,"Panel_guildfindresult"):hide()
	self.Panel_guild_list = g_seekWidgetByName(self._root,"Panel_guild_list")

	self.isrech = false
	--1
	self.ListView_guild = g_seekWidgetByName(self._root,"ListView_guild")
	self.CheckBox_find = g_seekWidgetByName(self._root,"CheckBox_find",handler(self,self.reschList))
	self.CheckBox_find:setSelected(self.isrech)
	--2 
	self.TextField_import_guild_name = g_seekWidgetByName(self._root,"TextField_import_guild_name")
	self.TextField_declare = g_seekWidgetByName(self._root,"TextField_declare")
	self.Button_test_minus = g_seekWidgetByName(self._root,"Button_test_minus",handler(self,self.testMinus))
	self.Button_test_add = g_seekWidgetByName(self._root,"Button_test_add",handler(self,self.testAdd))
	self.Button_demands_add = g_seekWidgetByName(self._root,"Button_demands_add",handler(self,self.demandsAdd))
	self.Button_demands_minus = g_seekWidgetByName(self._root,"Button_demands_minus",handler(self,self.demandsMinus))
	self.Button_power_minus = g_seekWidgetByName(self._root,"Button_power_minus",handler(self,self.powerMinus))
	self.Button_power_add = g_seekWidgetByName(self._root,"Button_power_add",handler(self,self.powerAdd))
	self.power = 0
	self.isTest = 0
	self.demands = 0
	self.TextField_import_guild_name = g_seekWidgetByName(self._root,"TextField_import_guild_name")
	self.TextField_declare = g_seekWidgetByName(self._root,"TextField_declare")
	self.Image_1_0 = g_seekWidgetByName(self._root,"Image_1_0",handler(self,self.onclike))

	self._TextField_declare = self.TextField_declare:clone()
	self._TextField_declare:setTouchEnabled(false)
	self._TextField_declare:addTo(self.TextField_declare:getParent())
	self._TextField_declare:setString(g_getStrById(1869))
	self.noticestr = g_getStrById(1869)
	
	self.text1 = g_replaceInputFiled(self.TextField_import_guild_name, nil, self.TextField_import_guild_name:getColor(), 18,nil,nil,nil,1,g_getStrById(428))
	self.text2 = g_replaceInputFiled(self.TextField_declare, nil, self.TextField_declare:getColor(), 18,nil,nil,nil,1,nil)
	-- self.text2:setString(g_getStrById(1869))

	self.text2:setString('')
	if  g_player.vipLv >= g_tab("TAB_GlobleValue",10280,"Value") and false then
		self.Image_1_0:setTouchEnabled(false)
		self.text2:setTouchEnabled(true)
		self.text2:registerScriptEditBoxHandler(function (eventName)
	        if eventName == "began" then
		        	self.text2:setString(self.noticestr)
		        	self._TextField_declare:setString('')
	        elseif eventName == "changed" then
	        elseif eventName == "return" then
		        	self.noticestr = self.text2:getString()
		            self._TextField_declare:setString(self.noticestr)
		            self.text2:setString('')
			end
	    end)
	else
		self.text2:setTouchEnabled(false)
		self.Image_1_0:setTouchEnabled(false)
		self.Image_1_0:getVirtualRenderer():setState(1)
	end
	
	self.Text_vip_need = g_seekWidgetByName(self._root,"Text_vip_need")
	self.Text_vip_need:setString(string.format( g_getStrById(432),g_tab("TAB_GlobleValue",10130,"Value") ))
	self.Text_test_need = g_seekWidgetByName(self._root,"Text_test_need")
	self.Text_demands_need = g_seekWidgetByName(self._root,"Text_demands_need")
	self.Text_power_need = g_seekWidgetByName(self._root,"Text_power_need")
	self.Button_create_buy = g_seekWidgetByName(self._root,"Button_create_buy",handler(self,self.createGuild))
	g_seekWidgetByName(self._root,"Text_create_buy_num"):setString(g_tab("TAB_GlobleValue",44,"Value")) 
	g_seekWidgetByName(self._root,"Text_create_buy")

	--3
	self.TextField_find_need_word = g_seekWidgetByName(self._root,"TextField_find_need_word")
	self.text3 = g_replaceInputFiled(self.TextField_find_need_word, nil, self.TextField_find_need_word:getColor(), 18,nil,nil,nil,1,g_getStrById(428))
	self.Button_find_to = g_seekWidgetByName(self._root,"Button_find_to",handler(self,self.fandTo))
	self.Button_back_find = g_seekWidgetByName(self._root,"Button_back_find",handler(self,self.changeType))
	self.Button_back_find.index = 3
	self.ListView_blacklist = g_seekWidgetByName(self._root,"ListView_blacklist")

	self.panel = {self.Panel_guildlist,self.Panel_guildcreate,self.Panel_guildfind,self.Panel_guildfindresult}

	self.btns = {self.Button_guildlist,self.Button_guildcreate,self.Button_guildfind}
	for i,v in ipairs(self.btns) do
		v.index = i
	end
	self.selectPage = 1
	self.isFirstIn = true
	self:changeType({index = self.selectPage})
	g_main_home_title:hide()

	NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_WATCH_LIST_REQ)
end
function UIGuildCreate:onclike()
	-- g_openTips(string.format(g_getStrById(3204),g_tab("TAB_GlobleValue",10280,"Value")))
end

function UIGuildCreate:testMinus()
	self.isTest = 0
	self.Text_test_need:setString(g_getStrById(429))
end
function UIGuildCreate:testAdd()
	self.isTest = 1
	self.Text_test_need:setString(g_getStrById(430))
end
function UIGuildCreate:demandsAdd()
	self.demands = self.demands + 1
	if self.demands >= 50 then
		self.demands = 50
	end
	if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
		self.Text_demands_need:setString(g_getStrById(53)..self.demands)
	else
		self.Text_demands_need:setString(self.demands..g_getStrById(53))
	end
end
function UIGuildCreate:demandsMinus()
	self.demands = self.demands - 1
	if self.demands <= 1 then
		self.demands = 1
	end
	if FAXINGNAME == 'moya' or string.find(FAXINGNAME,"moya") then
		self.Text_demands_need:setString(g_getStrById(53) .. self.demands)
	else
		self.Text_demands_need:setString(self.demands..g_getStrById(53))
	end

end
function UIGuildCreate:powerMinus()
	self.power = self.power - 1000
	if self.power <=0 then
		self.power = 0
	end
	self.Text_power_need:setString(self.power)
end
function UIGuildCreate:powerAdd()
	self.power = self.power + 1000
	-- if self.power <=0 then
	-- 	self.power = 0
	-- end
	self.Text_power_need:setString(self.power)
end
function UIGuildCreate:fandTo()
	self.findData = {}
	local name = self.text3:getString()
	if name == "" then
		return 
	end
	for i,v in ipairs(GuildCache.guildList) do
		if string.find( v.name,name ) then
			table.insert( self.findData,v )
		end
	end
	if #self.findData ~= 0 then
		self.selectPage = 4
		self.panel[3]:hide()
		self.panel[4]:show()
		self.ListView_blacklist:removeAllChildren()
		-- g_createListViewItem(self,self.ListView_blacklist,1,self.findData,self.Panel_guild_list,handler(self,self.updateItem),#self.findData,nil,nil,nil,nil)

		local args = {
			    parentUI = self, -- 父节点
			    listView = self.ListView_blacklist, -- 列表
			    num = 1, --每行多少列
			    datas = self.findData, --所有数据
			    item = self.Panel_guild_list, -- 需要多次创建的控件
			    updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
			    itemAction = nil, -- 控件效果 有默认的
			    parentLayer = nil, -- 默认参数 可以不传
			    boder = nil, -- 默认参数 可以不传 会自动计算
			    index = nil, -- 默认参数 可以不传 默认从1 开始
			    haveAction = nil, -- 是否要动画
			    showNum = 7 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
			}
		g_createListViewItemNew(args)

	else
		g_showTipsById(436)	
	end
	

end

function UIGuildCreate:createGuild()
	if ItemCache.getItemCount(8002) < g_tab("TAB_GlobleValue",44,"Value") then
		g_openTips(string.format(g_getStrById(312),g_tab("TAB_Item",8002,"s_Name")))
		return 
	end
	local name = self.text1:getString()
	if name == "" then
		g_showTipsById(428)
		return 
	end
	local declare = self.noticestr
	if FAXINGNAME == "moya" or string.find(FAXINGNAME,"obt") or FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" then
		declare = g_encodeURI(declare)
		if string.len(declare) >= 256 then
			return g_showTipsById(975)
		end
	end
	local Rellen, ZHlen, ENlen = g_strRellen(name)
	local Tollen = ZHlen + math.ceil(ENlen / 2)
	if Tollen < g_tab('TAB_GlobleValue', 10040, 'Value') then
		return g_showTipsById(976)
	elseif Tollen > g_tab('TAB_GlobleValue', 10041, 'Value') then
		return g_showTipsById(975)
	end

	if filter_spec_chars(name) then
        g_showTipsById(2737)
        return
    end
    if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
	    self.weiName,len = g_name_check_Tai(name)
    	if len > 64 then
    		g_showTipsById(3843)
    		return
    	end
	end
	local reader = faction_pb.MSG_FACTION_CREATE_REQ()
	if FAXINGNAME == "xmttw" or FAXINGNAME == "xmttw2" or string.find(FAXINGNAME,"obt") then
		reader.name = self.weiName
	else
		reader.name = name
	end
	reader.notice = declare
	reader.verify = self.isTest
	reader.needlv = self.demands
	reader.needpower  = self.power
	NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_CREATE_REQ,reader)
end
function UIGuildCreate:changeType(sender)
	if self.isFirstIn then
	else
		if self.selectPage == sender.index then
			return
		end
    end
    self.isFirstIn = false
	self.selectPage = sender.index 
	self:updatePageBtns()
	for i,v in ipairs(self.panel) do
		v:hide()
	end
	self.panel[self.selectPage]:show()
    if self.selectPage == 1 then
		NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_LIST_REQ)
		-- self:drawGuildList()
	elseif self.selectPage == 2 then
		self:drawCreateGuild()	
	end
    
end

function UIGuildCreate:drawCreateGuild()
	if g_player.vipLv < g_tab("TAB_GlobleValue",10130,"Value") then
		-- self.Button_create_buy:setBright(false)
		g_gray(self.Button_create_buy)
		self.Text_vip_need:show()
	else
		g_disGray(self.Button_create_buy)
		self.Text_vip_need:hide()
	end
end

function UIGuildCreate:findGuild()
	
end


function UIGuildCreate:drawGuildList()
	self:stopAllActions()
	self.ListView_guild:removeAllChildren()
    local dataList = table.clone(GuildCache.guildList)
	table.sort(dataList, function(a, b)
	    return a.power > b.power
	end)
	local args = {
		    parentUI = self, -- 父节点
		    listView = self.ListView_guild, -- 列表
		    num = 1, --每行多少列
		    datas = dataList, --所有数据
		    item = self.Panel_guild_list, -- 需要多次创建的控件
		    updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
		    itemAction = nil, -- 控件效果 有默认的
		    parentLayer = nil, -- 默认参数 可以不传
		    boder = nil, -- 默认参数 可以不传 会自动计算
		    index = nil, -- 默认参数 可以不传 默认从1 开始
		    haveAction = nil, -- 是否要动画
		    showNum = 7 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		}
    
	if self.isrech then
		local data = {}
		for i,v in ipairs(GuildCache.guildList) do
			if v.power < v.power then
				table.insert( data,v )
			end
		end
		args.datas = data
	end
	g_createListViewItemNew(args)

	-- g_createListViewItem(self,self.ListView_guild,1,GuildCache.guildList,self.Panel_guild_list,handler(self,self.updateItem),#GuildCache.guildList,nil,nil,nil,nil)

end
function UIGuildCreate:reschList()
	self.isrech = not self.isrech
	-- self.CheckBox_find:setSelected(self.isrech)
	self:stopAllActions()
	self.ListView_guild:removeAllChildren()
    local dataList = GuildCache.guildList
    	table.sort(dataList, function(a, b)
		    return a.power > b.power
		end)
	local args = {
	    parentUI = self, -- 父节点
	    listView = self.ListView_guild, -- 列表
	    num = 1, --每行多少列
	    datas = dataList, --所有数据
	    item = self.Panel_guild_list, -- 需要多次创建的控件
	    updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 7 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}

	if self.isrech then
		local data = {}
		for i,v in ipairs(dataList) do
			if v.curr_member < v.max_member then
				table.insert( data,v )
			end
		end
		table.sort(data, function(a, b)
		    return a.power > b.power
		end)
		args.datas = data
		-- g_createListViewItem(self,self.ListView_guild,1,data,self.Panel_guild_list,handler(self,self.updateItem),#data,nil,nil,nil,nil)
	else
		-- g_createListViewItem(self,self.ListView_guild,1,GuildCache.guildList,self.Panel_guild_list,handler(self,self.updateItem),#GuildCache.guildList,nil,nil,nil,nil)
	end

	g_createListViewItemNew(args)
end

function UIGuildCreate:updateItem(Panel_join_item)
	local data = Panel_join_item.data
	-- if not Panel_join_item.root then
	-- 	return
	-- end
	local v = data
	local Text_join_name = g_seekWidgetByName(Panel_join_item,"Text_guild_name")
	local BitmapFontLabel_power = g_seekWidgetByName(Panel_join_item,"BitmapFontLabel_power")
	local Text_join_man_num = g_seekWidgetByName(Panel_join_item,"Text_member_num")
	local Text_limit_lev_num = g_seekWidgetByName(Panel_join_item,"Text_lv_need")
	local Button_apply = g_seekWidgetByName(Panel_join_item,"Button_accept_apply",handler(self,self.joinGuild))
	local Button_remove = g_seekWidgetByName(Panel_join_item,"Button_remove"):hide()
	Button_apply.Button_apply = Button_apply
	Button_apply.Button_remove = Button_remove
	-- Button_apply.Text_limit_lev_num = Text_limit_lev_num
	Button_apply.verify = v.verify
	Button_apply.needlv = v.needlv
	Button_apply.needpower = v.needpower
	Button_apply.id = v.id
	g_seekWidgetByName(Panel_join_item,"Text_join_man")
	-- local Text_limit_lev = g_seekWidgetByName(Panel_join_item,"Text_lv_need")
	local Text_apply = g_seekWidgetByName(Panel_join_item,"Text_accept_apply")
	local Text_join_lv = g_seekWidgetByName(Panel_join_item,"Text_power_need")
	local Text_join_man_lv = g_seekWidgetByName(Panel_join_item,"Text_master")
	Text_join_man_lv:setString(g_getStrById(418).. g_name_decode( v.chairmanname))
	BitmapFontLabel_power:setString(v.power)
	Button_apply.Text_apply = Text_apply
	Text_join_name:setString(g_name_decode( v.name).."  (".."Lv "..v.lv..")")
	Text_join_man_num:setString(v.curr_member.."/"..v.max_member)
	Text_join_man_num:setColor(cc.c3b(0,128,0))
	
	if v.needlv > 1 then
		Text_limit_lev_num:show()
		if g_player.lv >= v.needlv then
			Text_limit_lev_num:setString(g_getStrById(20).. v.needlv)
			Text_limit_lev_num:setColor(cc.c3b(0,128,0))
		else
			Text_limit_lev_num:setString(g_getStrById(20)..v.needlv)
			Text_limit_lev_num:setColor(cc.c3b(255,0,0))
		end
	else
		Text_limit_lev_num:hide()
	end
	if table.indexof(GuildCache.myRequestId, data.id) then
		Button_apply:hide()
		Button_remove:show()
		g_gray(Button_remove)
		-- Text_limit_lev_num:setString(g_getStrById(498))
	else
		Button_apply:show()
		Button_remove:hide()
	end
	if v.needpower > 0 then
		Text_join_lv:show()
		if g_player.fightpower >= v.needpower then
			Text_join_lv:setString(g_getStrById(277)..v.needpower)
			Text_join_lv:setColor(cc.c3b(0,128,0))
		else
			Text_join_lv:setString(g_getStrById(277)..v.needpower)
			Text_join_lv:setColor(cc.c3b(255,0,0))
		end
	else
		Text_join_lv:hide()
	end
	-- end
	-- if Panel_join_item.index <= 3 then
	-- 	Text_rank_num:setString("")
	-- 	Image_rank:show()
	-- 	Image_rank:loadTexture("number_"..Panel_join_item.index..".png",1)
	-- 	Image_rank:ignoreContentAdaptWithSize(true)
	-- else
	-- 	Text_rank_num:setString(Panel_join_item.index)
	-- 	Image_rank:hide()
	-- end
	-- g_loadTextureByCode(Image_join_head,"res/icon/UIGuild/guild_head_icon_".. v.icon .. ".png")

	if table.indexof(GuildCache.myRequestId,v.id) then
		Button_apply:getVirtualRenderer():setState(1)
		Button_apply:setTouchEnabled(false)
		Text_apply:setString(g_getStrById(74))
		print("________")
	else
		Button_apply:getVirtualRenderer():setState(0)
		Button_apply:setTouchEnabled(true)
		if v.curr_member == v.max_member then
			Text_apply:setString(g_getStrById(1115))
			Text_join_man_num:setColor(cc.c3b(255,0,0))
		else
			if v.verify == 1 then
				Text_apply:setString(g_getStrById(420))
			else
				Text_apply:setString(g_getStrById(906))
			end
		end
	end
	if g_player.lv < v.needlv or g_player.fightpower < v.needpower or v.curr_member >= v.max_member then
		g_gray(Button_apply)
	else
		g_disGray(Button_apply)
	end
end

function UIGuildCreate:joinGuild(sender)
	if g_player.lv < sender.needlv or g_player.fightpower < sender.needpower then
		-- g_showTipsById(691)
		return
	end



	-- if #GuildCache.myRequestId >= g_tab("TAB_GlobleValue",43,"Value") then
	-- 	g_showTipsById(913)
	-- 	return
	-- end
	self.Button_apply = sender.Button_apply
	self.Button_remove = sender.Button_remove
	-- self.Text_limit_lev_num = sender.Text_limit_lev_num
	self.verify = sender.verify

	local reader = faction_pb.MSG_FACTION_REQUEST_REQ()
	reader.factionid = sender.id
	NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_REQUEST_REQ,reader)
	self.Button_apply = sender
	self.joinGuildId = sender.id
end

function UIGuildCreate:updatePageBtns()
	for i,v in ipairs(self.btns) do
		if i == self.selectPage then
            v:setBright(false)
            g_seekWidgetByName(v,"Text_name"):setColor(cc.c3b(113,49,11 ))
		else
            v:setBright(true)
            g_seekWidgetByName(v,"Text_name"):setColor(cc.c3b(242,226,176 ))
		end
	end
end

function UIGuildCreate:closeUI( ... )
	g_main_home_title:show()
	self:close()
end

function UIGuildCreate:onExit( ... )
	if GAME_NAME == "xiyou" then
		g_main_home:show()
	end
end

function UIGuildCreate:setGuildIcon(icon)
	self.headIcon = icon
	print("-------选择了",icon)
	g_loadTextureByCode(self.Image_head_icon,"res/icon/UIGuild/guild_head_icon_".. self.headIcon .. ".png",self)
end

function UIGuildCreate:selectGuildHead()
	g_openDlgWithName("UIGuildSelectIcon",nil,{1,self})
end

-- function UIGuildCreate:createGuild()
-- 	if self.TextField_name_input:getString() == "" then
-- 		print("请输入联盟名")
-- 		g_showTipsById(174)
-- 		return
-- 	end

-- 	if g_player.diamond < g_tab("TAB_GlobleValue",44,"Value") then
-- 		print("钻石不够")
-- 		-- g_showTipsById(128)
-- 		g_showItemNotEnough(GameConst.IT_DIAMOND)
-- 		return
-- 	end

-- 	if not g_checkDesIsOk(self.TextField_name_input:getString()) then
-- 		g_showTipsById(1118)
-- 		return
-- 	end

-- 	if not g_checkDesIsOk(self.TextField_notice_input:getString()) then
-- 		g_showTipsById(1118)
-- 		return
-- 	end
	
-- 	local reader = faction_pb.MSG_FACTION_CREATE_REQ()
-- 	reader.name = self.TextField_name_input:getString()
-- 	reader.icon = self.headIcon
-- 	reader.notice = self.TextField_notice_input:getString()
-- 	NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_CREATE_REQ,reader)
-- end

function UIGuildCreate:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_FACTION_CREATE_RESP then
		-- printLog(reader)
		if reader.returncode == 0 then
			NetWorkManager.sendMsg(msg_pb.MSGID_FACTION_INFO_REQ)
			self:close()
			g_openDlgWithName("UIGuildHall",DlgManager._ui)
			g_showTipsById(900)
		end
	elseif msgId == msg_pb.MSGID_FACTION_REQUEST_RESP then
		if reader.returncode == 0 then
			if reader.faction == 0 then
				self.Button_apply:hide()
				self.Button_remove:show()
				g_gray(self.Button_remove)
				-- self.Text_limit_lev_num:setString(g_getStrById(498))
			else
				self:close()
				g_openDlgWithName("UIGuildHall",DlgManager._ui)
				-- g_showTipsById(901)
				g_openTips(string.format(g_getStrById(919),g_player.name))
			end
		end
	elseif msgId == msg_pb.MSGID_FACTION_LIST_RESP then
		if reader.returncode == 0 then
			self.data = {}
			for i,v in ipairs(reader.faction) do
				local data = {}
				data.enliven = reader.enliven
				data.lv = reader.lv
				data.grade = reader.grade
				data.buy_level = reader.grade
				data.rank = reader.rank
				data.icon = reader.icon
				data.enemyid = reader.enemyid
				data.donate = reader.donate
				data.curr_member = reader.curr_member
				data.chairmanname = reader.chairmanname
				data.name = reader.name
				data.power = reader.power
				data.score = reader.score
				data.needLv = reader.needLv
			end
           self:drawGuildList()
        end
    elseif msgId == msg_pb.MSGID_FACTION_WATCH_LIST_RESP then
    	if reader.returncode == 0 then
    		printLog(reader)
    	end
	end
end

return UIGuildCreate
