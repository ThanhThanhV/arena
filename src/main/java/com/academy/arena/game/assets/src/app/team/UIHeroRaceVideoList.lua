local UIHeroRaceVideoList = class("UIHeroRaceVideoList",UIBase)

function UIHeroRaceVideoList:onInit()
	self.csbPath = "res/ccs/UIHeroRaceVideoList.csb"
	self:createNode()
	self.fightLog = self._args._type
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_119.png",self)
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.Panel_video = g_seekWidgetByName(self._root,"Panel_video")
	self.ListView_list = g_seekWidgetByName(self._root,"ListView_list")
	self.Text_server_my = g_seekWidgetByName(self._root,"Text_server_my")
	self.Text_server_enemy = g_seekWidgetByName(self._root,"Text_server_enemy")
	self.Text_num = g_seekWidgetByName(self._root,"Text_num")
	self.Panel_hero = g_seekWidgetByName(self._root,"Panel_hero")


	for i,v in ipairs(self.fightLog) do
		if v.ackline and v.ackline.fightpower ~= 0 then
			self.Text_server_my:setString("("..v.ackline.serverid..g_getStrById(58)..")"..v.ackline.name)
			self.Text_server_enemy:setString("("..v.defline.serverid..g_getStrById(58)..")"..v.defline.name)
		end
	end
	table.sort( self.fightLog, function (a,b)
		return a.battleid < b.battleid
	end)
	self.atkScore = 0
	self.defScore = 0
	self:drawList()
end

function UIHeroRaceVideoList:drawList( ... )


	local args = {
	    parentUI = self, -- 父节点
	    listView = self.ListView_list, -- 列表
	    num = 1, --每行多少列
	    datas = self.fightLog, --所有数据
	    item = self.Panel_video, -- 需要多次创建的控件
	    updateFunc = handler(self,self.updateTeam), -- 刷新函数  控件有向函数传递， 控件里 包含 界面需要的刷新信息
	    maxNum = #self.fightLog, --最大数据  应该跟datas 长度 一样
	    itemAction = nil, -- 控件效果 有默认的
	    parentLayer = nil, -- 默认参数 可以不传
	    boder = nil, -- 默认参数 可以不传 会自动计算
	    index = nil, -- 默认参数 可以不传 默认从1 开始
	    haveAction = nil, -- 是否要动画
	    showNum = 1 -- 初始显示的数量  主要是为了播放效果用，就算没有 也没问题 不过要大于等于1
	}
	g_createListViewItemNew(args)


	for i,v in ipairs(self.fightLog) do
		if v.result == 1 then
			self.atkScore  = self.atkScore + 1
		else
			self.defScore = self.defScore + 1
		end
	end
	self.Text_num:setString(self.atkScore..":"..self.defScore)
end

function UIHeroRaceVideoList:look( sender)
    -- dump(sender.battleid)
    g_video_args = {
        __cname = self.__cname,
        _type = self.fightLog,
        
    }
    self.ListView_list:stopAllActions()
    self:close()
    g_fightVideo({battleid = sender.battleid,instance = sender.instance})
end

function UIHeroRaceVideoList:showFightData(sender)
	g_openDlgWithName("UIFightData",DlgManager._tips,{notes = sender.data.note,leftName = sender.data.ack.name,rightName = sender.data.def.name})
end

function UIHeroRaceVideoList:updateTeam(item)
	-- printLog(item.data)
	local Button_round = g_seekWidgetByName(item,"Button_round",handler(self,self.look))
	Button_round.battleid = item.data.battleid
	Button_round.instance = item.data.instance
	local Panel_line_show = g_seekWidgetByName(item,"Panel_line_show")
	local Panel_other_show = g_seekWidgetByName(item,"Panel_other_show")
	local Button_data = g_seekWidgetByName(item,"Button_data",handler(self,self.showFightData))
	Button_data.data = item.data

	local Text_player_name_l  = g_seekWidgetByName(Panel_line_show,"Text_player_name")
	local Text_player_name_r  = g_seekWidgetByName(Panel_other_show,"Text_player_name")
	local Image_result_l = g_seekWidgetByName(Panel_line_show,"Image_result")
	local Image_result_r = g_seekWidgetByName(Panel_other_show,"Image_result")

	local Text_power_num_l = g_seekWidgetByName(Panel_line_show,"Text_power_num")
	local Text_power_num_r = g_seekWidgetByName(Panel_other_show,"Text_power_num")
	Text_power_num_l:setString(item.data.ack.power)
	Text_power_num_r:setString(item.data.def.power)
	Text_player_name_l:setString(item.data.ack.name)
	Text_player_name_r:setString(item.data.def.name)

	if item.data.result == 1 then
		Image_result_l:loadTexture("common_244.png",1)
		Image_result_r:loadTexture("common_245.png",1)
	else
		Image_result_r:loadTexture("common_244.png",1)
		Image_result_l:loadTexture("common_245.png",1)
	end
	

	local Text_round_num = g_seekWidgetByName(item,"Text_round_num")
	Text_round_num:setString(item.data.round.."/"..item.data.maxround)
	local Text_fight_time = g_seekWidgetByName(item,"Text_fight_time")
	Text_fight_time:setString(os.date("%m-%d %H:%M", item.data.create_time))

	for k,v in ipairs(item.data.ack.lineup.heroid) do
		local Panel_hero_line = g_seekWidgetByName(Panel_line_show,"Panel_hero_line_"..k)
		local hero = self:getHero(item.data.ack.herolist,v)
		
		if hero then
			local Panel_hero = self.Panel_hero:clone()
			Panel_hero:setPosition(cc.p(0,0))
			local baseInfo = LocalData.getHeroBaseInfo(hero.configid, g_tab("TAB_Hero",hero.configid,'InitialStar'))
			-- if g_tab('TAB_Skin', baseInfo.RoleShapesID, 's_ModelId') then
			-- 	hero.skinid = baseInfo.RoleShapesID
			-- end
			local nitem = G_ItemAll:icon({configid = hero.configid,netData = hero})
		  	Panel_hero:addChild(nitem)
	        UIBase:addTouchEventListenerWithType(Panel_hero,function ( sender )
	            g_openDlgWithName("UISpaceHeroMessage",DlgManager._border,{heroData = hero,item = item.data.ack.itemlist,totem = item.data.ack.totem})
	        end)
	        Panel_hero_line:removeAllChildren()
			Panel_hero_line:addChild(Panel_hero)					
		end
	end
	-- dump(item.data.ack.reliefer)
	if item.data.ack.reliefer and item.data.ack.reliefer.configid > 0 then
		local Panel_hero_line = g_seekWidgetByName(item,"Panel_my_help")
		local hero = item.data.ack.reliefer
		if hero then
			local Panel_hero = self.Panel_hero:clone()
			Panel_hero:setPosition(cc.p(0,0))
			local nitem = G_ItemAll:icon({configid = hero.configid,netData = hero,reliefer = true})
		  	Panel_hero:addChild(nitem)
	        UIBase:addTouchEventListenerWithType(Panel_hero,function ( sender )
	            g_openDlgWithName("UISpaceHeroMessage",DlgManager._border,{heroData = hero,item = item.data.ack.itemlist,totem = item.data.ack.totem})
	        end)
	        Panel_hero_line:removeAllChildren()
			Panel_hero_line:addChild(Panel_hero)					
		end
	end

	for k,v in ipairs(item.data.def.lineup.heroid) do
		local Panel_hero_line = g_seekWidgetByName(Panel_other_show,"Panel_hero_line_"..k)
		local hero = self:getHero(item.data.def.herolist,v)
		
		if hero then
			local Panel_hero = self.Panel_hero:clone()
			Panel_hero:setPosition(cc.p(0,0))
			local baseInfo = LocalData.getHeroBaseInfo(hero.configid, g_tab("TAB_Hero",hero.configid,'InitialStar'))
			-- if g_tab('TAB_Skin', baseInfo.RoleShapesID, 's_ModelId') then
			-- 	hero.skinid = baseInfo.RoleShapesID
			-- end
			local nitem = G_ItemAll:icon({configid = hero.configid,netData = hero})
		  	Panel_hero:addChild(nitem)
	        UIBase:addTouchEventListenerWithType(Panel_hero,function ( sender )
	            g_openDlgWithName("UISpaceHeroMessage",DlgManager._border,{heroData = hero,item = item.data.def.itemlist,totem = item.data.def.totem})
	        end)
	        Panel_hero_line:removeAllChildren()
			Panel_hero_line:addChild(Panel_hero)					
		end
	end
	-- dump(item.data.def.reliefer)
	if item.data.def.reliefer and item.data.def.reliefer.configid > 0 then
		local Panel_hero_line = g_seekWidgetByName(item,"Panel_other_help")
		local hero = item.data.def.reliefer
		if hero then
			local Panel_hero = self.Panel_hero:clone()
			Panel_hero:setPosition(cc.p(0,0))
			local nitem = G_ItemAll:icon({configid = hero.configid,netData = hero,reliefer = true})
		  	Panel_hero:addChild(nitem)
	        UIBase:addTouchEventListenerWithType(Panel_hero,function ( sender )
	            g_openDlgWithName("UISpaceHeroMessage",DlgManager._border,{heroData = hero,item = item.data.def.itemlist,totem = item.data.def.totem})
	        end)
	        Panel_hero_line:removeAllChildren()
			Panel_hero_line:addChild(Panel_hero)					
		end
	end

end

function UIHeroRaceVideoList:getHero(hero,id)
	for i,v in ipairs(hero) do
		if v.id == id then
			return v
		end
	end
end


return UIHeroRaceVideoList