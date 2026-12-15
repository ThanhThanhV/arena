local UIContestVideo = class("UIContestVideo",UIBase)

function UIContestVideo:onInit()
	self.csbPath = "res/ccs/UIContestVideo.csb"
	self:createNode()
	self.versusid = self._args.versusid
	g_seekWidgetByName(self._root,"Panel_touch",handler(self,self.close))
	self.Panel_line_show = g_seekWidgetByName(self._root,"Panel_line_show")
	self.Panel_other_show = g_seekWidgetByName(self._root,"Panel_other_show")
	self.Button_data = g_seekWidgetByName(self._root,"Button_data",handler(self,self.showData))
	self.Panel_hero_show = g_seekWidgetByName(self._root,"Panel_hero_show")
	self.Button_round = g_seekWidgetByName(self._root,"Button_round",handler(self,self.showReplay))
	self.Button_look = g_seekWidgetByName(self._root,"Button_look",handler(self,self.showReplay))
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_135.png",self)
	local reader = compet_pb.MSG_COMPET_VERSUS_REQ()
	reader.versusid = self.versusid
	NetWorkManager.sendMsg(msg_pb.MSGID_COMPET_VERSUS_REQ,reader)

end
-- message MSG_COMPET_VERSUS_RESP
-- {
-- 	required int32 returncode 			= 1;
	
-- 	optional VersusActor	atk			= 2;

-- 	optional VersusActor	def			= 3;

-- 	optional uint64			battleid	= 4;
-- }

function UIContestVideo:showReplay()
    g_fightVideo(self.reader.battleid)
	self:close()
end

function UIContestVideo:showData( ... )
	g_openDlgWithName("UIFightData",nil,{notes = self.reader.note,leftName = self.reader.atk.actor.name,rightName = self.reader.def.actor.name})
end

function UIContestVideo:upateDraw(reader)
	local battleid = reader.reader
	local atk = reader.atk
	local def = reader.def
	print("reader.resultcode",reader.resultcode)
	self:drawLine(self.Panel_line_show,atk,reader.resultcode == 1,reader.resultcode)
	self:drawLine(self.Panel_other_show,def,reader.resultcode == 2,reader.resultcode)

	-- optional uint64			resultcode	= 5;

	-- repeated battle.NoteItem note		= 6;
	if ContestCache.info.section == 1 then
		-- Text_round:setString(g_getStrById(834))
		
		self.Button_look:show()
		self.Button_round:hide()
		self.Button_data:hide()
	elseif ContestCache.info.section == 2 then
		-- Text_round:setString(g_getStrById(834))
		
		self.Button_look:show()
		self.Button_round:hide()
		self.Button_data:hide()
	elseif ContestCache.info.section ~= 3 then
		-- Text_round:setString(g_getStrById(538))
		
		self.Button_look:hide()
		self.Button_round:show()
		self.Button_data:show()
	end
end

function UIContestVideo:getHero(heros,id)
	for i,v in ipairs(heros) do
		if v.hero.id == id then
			return v
		end
	end
end

function UIContestVideo:drawLine(panel,data,isWin,resultcode)

	local Image_result = g_seekWidgetByName(panel,"Image_result")
	local Text_power_num = g_seekWidgetByName(panel,"Text_power_num")
	local Text_player_lv = g_seekWidgetByName(panel,"Text_player_lv")
	local Text_player_name = g_seekWidgetByName(panel,"Text_player_name")
	local Panel_help = g_seekWidgetByName(panel,"Panel_help")
	local Image_result_bg = g_seekWidgetByName(panel,"Image_result_bg")
	Text_player_name:setString(data.actor.name)
	Text_player_lv:setString(data.actor.lv..g_getStrById(53))
	Text_power_num:setString(data.actor.power)
	-- local Text_round = g_seekWidgetByName(panel,"Text_round")
	if isWin then
		Image_result:loadTexture("common_244.png",1)
	else
		Image_result:loadTexture("common_245.png",1)
	end
	if ContestCache.info.section == 1 then
		-- Text_round:setString(g_getStrById(834))
		Image_result:hide()
		Image_result_bg:hide()

	elseif ContestCache.info.section == 2 then
		-- Text_round:setString(g_getStrById(834))
		Image_result:hide()
		Image_result_bg:hide()
	elseif ContestCache.info.section ~= 3 then
		-- Text_round:setString(g_getStrById(538))
		Image_result:show()
		Image_result_bg:show()
	
	end
	for k,m in ipairs(data.lineup.heroid) do
		if m ~= 0 then
			local Panel_hero_line = g_seekWidgetByName(panel,"Panel_hero_line_"..k)
			local Panel_hero_show = self.Panel_hero_show:clone()
			local Panel_hero_item = g_seekWidgetByName(Panel_hero_show,"Panel_hero_item")
			Panel_hero_item:removeAllChildren()
			Panel_hero_show:setPosition(0,0)
			local hero = self:getHero(data.hero,m)
			local LoadingBar_1 = g_seekWidgetByName(Panel_hero_show,"LoadingBar_1")
			local nitem = G_ItemAll:icon({configid = hero.hero.configid,netData = hero.hero})
			if nitem.piece then
				nitem.piece:removeFromParent()
			end
			if ContestCache.info.section ~= 3 then
				print("hero.start_hpper---",hero.start_hpper)
				if hero.start_hpper == 0 then
					local piece = ccui.ImageView:create("common_203.png",1)
					piece:setPosition(20,20)
					nitem:addChild(piece)
					nitem.piece = piece
				end
				LoadingBar_1:setPercent(hero.start_hpper/100)
			else
				if hero.end_hpper == 0 then
					local piece = ccui.ImageView:create("common_203.png",1)
					piece:setPosition(20,20)
					nitem:addChild(piece)
					nitem.piece = piece
				end
				print("hero.end_hpper---",hero.end_hpper)
				LoadingBar_1:setPercent(hero.end_hpper/100)
			end
		  	Panel_hero_item:addChild(nitem)
	        UIBase:addTouchEventListenerWithType(Panel_hero_item,function ( sender )
	            g_openDlgWithName("UISpaceHeroMessage",DlgManager._border,{heroData = hero.hero,item = data.item,totem = data.totem})
	        end)
			Panel_hero_line:addChild(Panel_hero_show)
		end
	end
	if data.lineup.relieferid > 0 then
		local Panel_hero_show = self.Panel_hero_show:clone()
		local Panel_hero_item = g_seekWidgetByName(Panel_hero_show,"Panel_hero_item")
		Panel_hero_item:removeAllChildren()
		Panel_hero_show:setPosition(0,0)
		local hero = self:getHero(data.hero,data.lineup.relieferid)
		local LoadingBar_1 = g_seekWidgetByName(Panel_hero_show,"LoadingBar_1")
		local nitem = G_ItemAll:icon({configid = hero.hero.configid,netData = hero.hero,reliefer = true})
		if nitem.piece then
			nitem.piece:removeFromParent()
		end
		if ContestCache.info.section ~= 3 then
			if hero.start_hpper == 0 then
				local piece = ccui.ImageView:create("common_203.png",1)
				piece:setPosition(20,20)
				nitem:addChild(piece)
				nitem.piece = piece
			end
			print("hero.start_hpper---",hero.start_hpper)
			LoadingBar_1:setPercent(hero.start_hpper/100)
		else
			if hero.end_hpper == 0 then
				local piece = ccui.ImageView:create("common_203.png",1)
				piece:setPosition(20,20)
				nitem:addChild(piece)
				nitem.piece = piece
			end
				print("hero.end_hpper---",hero.end_hpper)
			LoadingBar_1:setPercent(hero.end_hpper/100)
		end
	  	Panel_hero_item:addChild(nitem)
        UIBase:addTouchEventListenerWithType(Panel_hero_item,function ( sender )
            g_openDlgWithName("UISpaceHeroMessage",DlgManager._border,{heroData = hero.hero,item = data.item,totem = data.totem})
        end)
		Panel_help:addChild(Panel_hero_show)
	end

-- 	message VersusHero
-- {
-- 	optional hero.Hero	hero	= 1;
-- 	optional uint32		start_hpper	= 2;
-- 	optional uint32		end_hpper	= 3;
-- }

-- message VersusActor
-- {
-- 	optional uint32	id					= 1;

-- 	optional Actor	actor				= 2;

-- 	optional lineup.Lineup lineup		= 3;

-- 	optional artifact.Artifact artifact = 4;

-- 	optional hearten.Hearten hearten 	= 5;

-- 	repeated VersusHero	hero			= 6;

-- 	repeated item.Item	item			= 7;
-- }

end

function UIContestVideo:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_COMPET_VERSUS_RESP then
		if reader.returncode == 0 then
			self.reader = reader
			self:upateDraw(reader)
		end
	end
end

return UIContestVideo