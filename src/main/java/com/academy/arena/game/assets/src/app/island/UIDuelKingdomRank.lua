local UIDuelKingdomRank = class("UIDuelKingdomRank",UIBase)
function UIDuelKingdomRank:onInit()
	self.csbPath = "res/ccs/UIDuelKingdomRank.csb"
	self:createNode()
	self.curLevel = self._args.curLevel
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_seekWidgetByName(self._root,"Button_ques",handler(self,self.openRule))
	self.Button_all = g_seekWidgetByName(self._root,"Button_all",handler(self,self.changeType))
	self.Text_all = g_seekWidgetByName(self.Button_all,"Text_all")
	self.Button_now = g_seekWidgetByName(self._root,"Button_now",handler(self,self.changeType))
	self.Text_now = g_seekWidgetByName(self.Button_now,"Text_now")
	self.Panel_all_show = g_seekWidgetByName(self._root,"Panel_all_show")
	self.Panel_now_show = g_seekWidgetByName(self._root,"Panel_now_show")
	self.Image_no_list = g_seekWidgetByName(self._root,"Image_no_list")
	self.Panel_guild_my = g_seekWidgetByName(self._root,"Panel_guild_my")
	self.Image_rank_my = g_seekWidgetByName(self._root,"Image_rank_my")
	self.Text_rank_my = g_seekWidgetByName(self._root,"Text_rank_my")
	self.Text_level = g_seekWidgetByName(self.Panel_guild_my,"Text_level")
	self.Text_mark = g_seekWidgetByName(self.Panel_guild_my,"Text_mark")
	self.Text_all_mark = g_seekWidgetByName(self._root,"Text_all_mark")
	self.Panel_my_head = g_seekWidgetByName(self._root,"Panel_my_head")
	self.Image_hero_head_my = g_seekWidgetByName(self.Panel_my_head,"Image_hero_head")
	self.Text_no_guild = g_seekWidgetByName(self._root,"Text_no_guild")
	self:changeType(self.Button_all)

end

function UIDuelKingdomRank:openRule()
	g_openDlgWithName("UIRule",nil,{93})
end

function UIDuelKingdomRank:changeType(sender)
	if sender == self.Button_all then
		self.Text_all:setColor(cc.c3b(113,49,11 ))
        self.Text_now:setColor(cc.c3b(242,226,176 ))
        self.Button_all:setBright(false)
        self.Button_now:setBright(true)
        self.Text_all_mark:hide()
        self.Text_level:show()
        self.Text_mark:show()
		if #DuelkingCache.PalyerList > 0 then
			self.Image_no_list:hide()
	        	        local args = {
				parentUI = self, -- 父节点
				listView = self.nodes.ListView_rank, -- 列表
				num = 1, --每行多少列
				datas = DuelkingCache.PalyerList, --所有数据
				item = self.Panel_all_show, -- 需要多次创建的控件
				updateFunc = handler(self,self.updateall), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
				itemAction = nil, -- 控件效果 有默认的
				parentLayer = nil, -- 默认参数 可以不传
				boder = nil, -- 默认参数 可以不传 会自动计算
				index = nil, -- 默认参数 可以不传 默认从1 开始
				haveAction = nil, -- 是否要动画
				showNum = 5 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
			}
			g_createListViewItemNew(args)
		else
			self.Image_no_list:show()
		end
		self.isallrank = true
		self:setPlayer()
	else
        self.Button_now:setBright(false)
        self.Button_all:setBright(true)
        self.Text_now:setColor(cc.c3b(113,49,11 ))
        self.Text_all:setColor(cc.c3b(242,226,176 ))
        self.Text_all_mark:show()
        self.Text_level:hide()
        self.Text_mark:hide()
        dump("获取本层消息")
       
        local args = {
			parentUI = self, -- 父节点
			listView = self.nodes.ListView_rank, -- 列表
			num = 1, --每行多少列
			datas = DuelkingCache.floorrank, --所有数据
			item = self.Panel_now_show, -- 需要多次创建的控件
			updateFunc = handler(self,self.updateNow), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
			itemAction = nil, -- 控件效果 有默认的
			parentLayer = nil, -- 默认参数 可以不传
			boder = nil, -- 默认参数 可以不传 会自动计算
			index = nil, -- 默认参数 可以不传 默认从1 开始
			haveAction = nil, -- 是否要动画
			showNum = 5 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
		}
		g_createListViewItemNew(args)
		self.isallrank = false
		self:setPlayer()
	end
end

function UIDuelKingdomRank:setPlayer()
	self.myrank = DuelkingCache.getpalyerRank(self.isallrank)
	if self.isallrank then
		if self.myrank and self.myrank <= 3 then
			self.Image_rank_my:show()
			self.Image_rank_my:loadTexture('number_'..self.myrank..'.png', 1)
			self.Text_rank_my:hide()
		else
			self.Text_rank_my:hide()
			self.Image_rank_my:hide()
			self.Text_rank_my:show()
			if self.myrank then
				self.Text_rank_my:setString(self.myrank)
			else
				self.Text_rank_my:setString(g_getStrById(624))
			end
		end
		if self.Text_all_mark_rich then
			self.Text_all_mark_rich:hide()
		end
		self.Text_level:hide()
		self.Text_mark:hide()
		if self.Text_level_rich then
			self.Text_level_rich:show()
			self.Text_mark_rich:show()
		else
			self.Text_level_rich,Text_level_calWidth = g_createRichLabelByCopy(self.Text_level,string.format(g_getStrById(3525),"#FFFFFF","#00D300",DuelkingCache.myInfo.topfloor))
			self.Text_mark_rich,Text_mark_calWidth = g_createRichLabelByCopy(self.Text_mark,string.format(g_getStrById(3527),"#FFFFFF","#00D300",DuelkingCache.myInfo.score))
		end
	else
		if self.myrank and self.myrank <= 3 then
			self.Image_rank_my:show()
			self.Image_rank_my:loadTexture('number_'..self.myrank..'.png', 1)
			self.Text_rank_my:hide()
		else
			self.Text_rank_my:hide()
			self.Image_rank_my:hide()
			self.Text_rank_my:show()
			if self.myrank then
				self.Text_rank_my:setString(self.myrank)
			else
				self.Text_rank_my:setString( g_getStrById(624))
			end
		end
		self.Text_all_mark:hide()
		if self.Text_level_rich then
			self.Text_level_rich:hide()
			self.Text_mark_rich:hide()
		end
		if self.Text_all_mark_rich then
			self.Text_all_mark_rich:show()
		else
			self.Text_all_mark_rich,Text_all_mark_calWidth = g_createRichLabelByCopy(self.Text_all_mark,string.format(g_getStrById(3526),"#FFFFFF","#00D300",DuelkingCache.myfloorrank.score))
		end
	end
	g_setPlayerIcon(self,self.Image_hero_head_my,g_player.configid,g_player.head_frame)
	self.Text_no_guild:setString(string.format("%s",g_player.name))
	self:addTouchEventListenerWithType(self.Panel_my_head, function()
		g_look_other_player({playerid = g_player.id ,serverinstance =g_player.instance })
	end)
end

function UIDuelKingdomRank:updateNow(item)
	local Panel_player_head = g_seekWidgetByName(item,"Panel_player_head")
	local Image_hero_head = g_seekWidgetByName(item,"Image_hero_head")
	local Image_rank_all  = g_seekWidgetByName(item,"Image_rank_all")
	local Text_rank_all = g_seekWidgetByName(item,"Text_rank_all")
	local Text_play_name = g_seekWidgetByName(item,"Text_play_name")
	local Text_now_level = g_seekWidgetByName(item,"Text_now_level")
	local Button_replay = g_seekWidgetByName(item,"Button_replay"):hide()
	local Button_data = g_seekWidgetByName(item,"Button_data",handler(self,self.openData))
	local Image_numbg = g_seekWidgetByName(item,"Image_1")
	g_loadRankImage(Image_numbg,item.index,self)
	if item.index <= 3 then
		Image_rank_all:show()
		Image_rank_all:loadTexture('number_'..item.index..'.png', 1)
		Text_rank_all:hide()
	else
		Image_rank_all:hide()
		Text_rank_all:show()
		Text_rank_all:setString(item.index)
	end
	Button_data.data = item.data
	g_createRichLabelByCopy(Text_now_level,string.format(g_getStrById(3526),"#2B2B34","#008000",item.data.score) )
	g_setPlayerIcon(Panel_player_head,Image_hero_head,item.data.headid, item.data.frameid , nil, item.data.lv)
	Text_play_name:setString(string.format("%s(%s)",g_name_decode( item.data.name),item.data.srvinfo.flag))
	self:addTouchEventListenerWithType(Image_hero_head, function()
		g_look_other_player({playerid = item.data.playerid ,serverinstance =item.data.srvinfo.instance })
	end)
	g_setLabelScale(Text_play_name)
end

function UIDuelKingdomRank:openData(sender)
	g_openDlgWithName("UIDuelKingdomDetail",nil,{data = sender.data,curLevel = self._args.curLevel})
end

function UIDuelKingdomRank:updateall(item)
	local Panel_player_head = g_seekWidgetByName(item,"Panel_player_head")
	local Image_hero_head = g_seekWidgetByName(item,"Image_hero_head")
	local Image_rank_all = g_seekWidgetByName(item,"Image_rank_all")
	local Text_rank_all = g_seekWidgetByName(item,"Text_rank_all")
	local Text_play_name = g_seekWidgetByName(item,"Text_play_name")
	local Text_level = g_seekWidgetByName(item,"Text_level")
	local Text_mark = g_seekWidgetByName(item,"Text_mark")
	local Image_numbg = g_seekWidgetByName(item,"Image_1")
    g_loadRankImage(Image_numbg,item.index,self)
    if g_player.id == item.data.playerid then
    	self.myrank = item.index
    end
	if item.index <= 3 then
		Image_rank_all:show()
		Image_rank_all:loadTexture('number_'..item.index..'.png', 1)
		Text_rank_all:hide()
	else
		Image_rank_all:hide()
		Text_rank_all:show()
		Text_rank_all:setString(item.index)
	end
	g_createRichLabelByCopy(Text_level,string.format(g_getStrById(3525),"#2B2B34","#008000",item.data.topfloor))
	g_createRichLabelByCopy(Text_mark,string.format(g_getStrById(3527),"#2B2B34","#008000",item.data.score))
	g_setPlayerIcon(Panel_player_head,Image_hero_head,item.data.headid, item.data.frameid , nil, item.data.lv)
	Text_play_name:setString(string.format("%s(%s)",g_name_decode( item.data.name),item.data.srvinfo.flag))
	self:addTouchEventListenerWithType(Image_hero_head, function()
		g_look_other_player({playerid = item.data.playerid ,serverinstance =item.data.srvinfo.instance })
	end)
	g_setLabelScale(Text_play_name)
end

function UIDuelKingdomRank:onMessage(msgid,reader)
	if msgid == msg_pb.MSGID_WORLDRANK_LIST_RESP and reader.returncode == 0 then
		printLog(reader)
	end
end

return UIDuelKingdomRank