local UISupremeVideo = class("UISupremeVideo",UIBase)

function UISupremeVideo:onInit( ... )
    self.csbPath = "res/ccs/UISupremeVideo.csb"
    self:createNode()
    self.Panel_touch = g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_61.png",self)

    self.Button_first = g_seekWidgetByName(self._root,"Button_mine",handler(self,self.changeType))
    self.Button_first.index = 1
    self.Button_last = g_seekWidgetByName(self._root,"Button_super",handler(self,self.changeType))
    self.Button_last.index = 2

    self.btns = {
        self.Button_first,self.Button_last
    }

    self.ListView_list_mine = g_seekWidgetByName(self._root,"ListView_list_mine")
    self.ListView_list_super = g_seekWidgetByName(self._root,"ListView_list_super")
    self.Panel_video_win = g_seekWidgetByName(self._root,"Panel_video_win")
    self.Text_tips_2 = g_seekWidgetByName(self._root,"Text_tips_2")
    self.isFrist = true
    self.selectPage = 1
    self:changeType({index = self.selectPage})
end

function UISupremeVideo:changeType(sender)
	-- print(TopCompetitionCache.hot)
    if self.isFrist then
    else
        if self.selectPage == sender.index then
            return 
        end
    end

    self.isFrist = false
    self.selectPage = sender.index
    self:updateBtnsState()
	local reader = topcompetition_pb.MSG_TOPCOMPETITION_WARRECORD_REQ()
	-- dump(TopCompetitionCache.hot)
	
    if self.selectPage == 1 then
        reader.hot = 0
		-- if not TopCompetitionCache.log  then
		NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_WARRECORD_REQ,reader)
		
		-- else
			-- self:drawList()	
		-- end
    else

        reader.hot = 1
		-- if not TopCompetitionCache.log then
		NetWorkManager.sendMsg(msg_pb.MSGID_TOPCOMPETITION_WARRECORD_REQ,reader)
		
		-- else
			-- self:drawList()		
		-- end
    end
	
end

function UISupremeVideo:drawList( ... )
	local node = 0
	if self.selectPage == 1 then
        self.datas = TopCompetitionCache.log
        node = self.ListView_list_mine
        node:show()
        self.ListView_list_super:hide()

    else
       	self.datas = TopCompetitionCache.otherlog
       	node = self.ListView_list_super
       	node:show()
       	self.ListView_list_mine:hide()
    end
    
	if  #self.datas <= 0 then
        self.nodes.Image_no_list:show()
    else
        self.nodes.Image_no_list:hide()    
    end
    -- dump(self.datas)
    node:stopAllActions()
    node:removeAllChildren()

    local args = {
        parentUI = self, -- 父节点
        listView = node, -- 列表
        num = 1, --每行多少列
        datas = self.datas, --所有数据
        item = self.Panel_video_win, -- 需要多次创建的控件
        updateFunc = handler(self,self.updateItem), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
        maxNum = #self.datas, --最大数据  应该跟datas 长度 一样
        itemAction = nil, -- 控件效果 有默认的
        parentLayer = nil, -- 默认参数 可以不传
        boder = nil, -- 默认参数 可以不传 会自动计算
        index = nil, -- 默认参数 可以不传 默认从1 开始
        haveAction = nil, -- 是否要动画
        showNum = 8 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
    }
    
    g_createListViewItemNew(args)
    self.Text_tips_2:setString(string.format(g_getStrById(2871),g_tab("TAB_Stage",TopCompetitionCache.currank,"s_StageName")))

end

function UISupremeVideo:updateBtnsState()
    for i,v in ipairs(self.btns) do
        if i == self.selectPage then
            v:setBright(false)
            g_seekWidgetByName(v,"Text_mins"):setColor(cc.c3b(113,49,11))
            -- g_seekWidgetByName(v,"Text_mins"):setColor(cc.c3b(255,232,115))
            
		else
            v:setBright(true)
            g_seekWidgetByName(v,"Text_mins"):setColor(cc.c3b(242,226,176))
            -- g_seekWidgetByName(v,"Text_mins"):setColor(cc.c3b(255,255,255))
		end
    end
end

function UISupremeVideo:updateItem( item )

    local data = item.data
	local Text_success = g_seekWidgetByName(item, 'Text_success')
	local Text_fight_time = g_seekWidgetByName(item, 'Text_fight_time')
	local Button_data = g_seekWidgetByName(item, 'Button_data',handler(self,self.looknot))
	Button_data.data = data
	local Panel_line_show = g_seekWidgetByName(item, 'Panel_line_show')
	local Panel_other_show = g_seekWidgetByName(item, 'Panel_other_show')
	-- dump(item.data.battleid)
	-- dump(item.data.ack)
	-- dump(item.data.ack.id)
	-- dump(item.data.forward)
	-- dump(g_player.id)
	if item.data.ack.id == g_player.id   then
		self:setPlayerdata(Panel_line_show, item.data.ack,"atk",data.result)
		self:setPlayerdata(Panel_other_show, item.data.def,"def",data.result)
		if data.result == 1 then
			Text_success:setString(g_getStrById(832))
		else
			Text_success:setString(g_getStrById(833))
		end
	else
		self:setPlayerdata(Panel_line_show, item.data.def,"def",data.result)
		self:setPlayerdata(Panel_other_show, item.data.ack,"atk",data.result)
		if data.result == 1 then
			Text_success:setString(g_getStrById(925))
		else
			Text_success:setString(g_getStrById(924))
		end
	end
	Text_fight_time:setString(os.date("%m-%d %H:%M", data.create_time))

	
	
end

function UISupremeVideo:setPlayerdata(panel, player,type,result)
	local Image_result_win = g_seekWidgetByName(panel, "Image_result_win")
	local Image_result_lose = g_seekWidgetByName(panel, "Image_result_lose")
	local Text_player_fu = g_seekWidgetByName(panel, "Text_player_fu")
	local Text_player_name = g_seekWidgetByName(panel, "Text_player_name")
	local Text_class = g_seekWidgetByName(panel, "Text_class")
	local Text_integral_1 = g_seekWidgetByName(panel, "Text_integral_1")
	local Image_level = g_seekWidgetByName(panel,"Image_level")
	local Panel_player = g_seekWidgetByName(panel, "Panel_player")
	local Image_head_bg = g_seekWidgetByName(panel,"Image_head_bg",handler(self,self.openInfo))
	Image_head_bg.id = player.id
	local Text_power_fen = g_seekWidgetByName(panel,"Text_power_fen")
	-- dump(player)
	g_setPlayerIcon(self,Panel_player,player.headid,player.headframe,nil,player.lv)
	if type == "atk"  then
		if  result == 1 then
			Image_result_win:show()
			Image_result_lose:hide()
		else
			Image_result_lose:show()
			Image_result_win:hide()	
		end
	elseif type == "def" then
		if  result == 1 then
			Image_result_win:hide()
			Image_result_lose:show()
		else
			Image_result_lose:hide()
			Image_result_win:show()	
		end	
	end
	if player.servernick and player.servernick ~= '' then
		-- Text_player_fu:setString(string.format( '[%s]'	,player.servernick))
		Text_player_fu:setString(string.format( g_getStrById(1164)	,player.serverid))

	else
		Text_player_fu:setString(string.format( g_getStrById(1164)	,player.serverid))
	end
	Text_player_name:setString(player.name)
	-- dump(player.oldrank)
	-- dump(player.rank)
	local icon = g_tab("TAB_Stage",player.oldrank,"StageIcon")
	-- dump(icon)
	-- dump(player)
	-- print(Image_level)
	g_loadTextureByCode(Image_level,"res/icon/UISupremeFight/supremefight_"..icon..".png",self)
	Text_integral_1:setString(string.format(g_getStrById(2288),player.rank))
	-- Text_power_fen:setString(player.score)
	-- Text_power_number:setString(player.power)
	Text_class:setString(player.lv)
	
end

function UISupremeVideo:looknot(sender)
	g_openDlgWithName("UISupremeVideoList",nil,{data = sender.data})
end

function UISupremeVideo:openInfo(sender)
    g_look_other_player({playerid = sender.id,linetype = 19})
    self:close()
end

function UISupremeVideo:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_TOPCOMPETITION_WARRECORD_RESP then
		if reader.returncode == 0 then
			printLog(reader.hot)
			self:drawList()
		end
	end
end
return UISupremeVideo