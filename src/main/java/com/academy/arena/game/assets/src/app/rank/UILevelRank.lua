--关卡排行榜
local UILevelRank = class('UILevelRank', UIBase)

function UILevelRank:onInit()
	self.csbPath = 'res/ccs/UILevelRank.csb'
	self:createNode()
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	self.Panel_hero = {}
	for i=1,3 do
		table.insert(self.Panel_hero, self.nodes['Panel_hero_'..i])
		g_seekWidgetByName(self.Panel_hero[i], 'Text_player_name'):setString(g_getStrById(620))
	end
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_90.png",self)
	self.nodes.Image_rank_my:hide()
	self.nodes.Text_rank_my:show()
	self.nodes.Text_rank_my:setString(g_getStrById(624))
	self.nodes.Text_mylevel:setString(0)
	
	self.nodes.Text_my_name:setString(g_player.name)
	g_setPlayerIcon(self,self.nodes.Image_my_head, g_player.configid, g_player.head_frame, nil, g_player.lv)

	local reader = ranking_pb.MSG_RANKING_INFO_REQ()
	reader.rank = self._args
	NetWorkManager.sendMsg(msg_pb.MSGID_RANKING_INFO_REQ, reader)
	if GAME_NAME == "xiyou" then
		local rewardType = {}
	    for i,v in ipairs(g_tabSrc('TAB_RankReward')) do
	        if not table.indexOf(rewardType, v.RankId) then
	            table.insert(rewardType, v.RankId)
	        end
	    end


		self.Button_box = g_seekWidgetByName(self._root,"Button_box",handler(self,self.openBox)):hide()
	    if table.indexOf(rewardType, self._args) ~= nil then
            self.Button_box:show()
            self:addReddot(self.__cname, self.Button_box, -5, -5, RankCache.reddotBoxType, 1,self._args)
        end
	end
end

function UILevelRank:openBox(sender)
	g_openDlgWithName('UIRankReward', nil, self._args)
end


function UILevelRank:onMessage(msgid, reader)
	-- print('msgid:', msgid)
	if msgid == msg_pb.MSGID_RANKING_INFO_RESP and reader.returncode == 0 then
		self.ranklist = reader.ranker
		-- print('#reader.ranker:', #reader.ranker)
		if #self.ranklist > 0 then
			self.nodes.Image_no_list:hide()
			for i,v in ipairs(self.ranklist) do
		        local Panel_get_item = ListCell:create(self.nodes.Panel_level_show, v, i, 4, handler(self,self.updateItem))
		        self.nodes.ListView_level_rank:pushBackCustomItem(Panel_get_item)
		    end
		    self.nodes.ListView_level_rank.posY = self.nodes.ListView_level_rank:getInnerContainer():getPositionY() 

		    --自己
		    for i,v in ipairs(self.ranklist) do
				if v.id == g_player.id then
					if i <= 3 then
						self.nodes.Image_rank_my:show()
						self.nodes.Image_rank_my:loadTexture('number_'..i..'.png', 1)
						self.nodes.Text_rank_my:hide()
					else
						self.nodes.Image_rank_my:hide()
						self.nodes.Text_rank_my:show()
						self.nodes.Text_rank_my:setString(i)
					end
					self.nodes.Text_mylevel:setString(v.param)
				end
			    --三甲
				if i <= #self.Panel_hero then
					local Panel_hero = g_seekWidgetByName(self.Panel_hero[i], 'Panel_hero')
					local Text_guild_name = g_seekWidgetByName(self.Panel_hero[i], 'Text_player_name')
					Panel_hero:removeAllChildren()
					local effect = GameEffect.createEffect(self,0, g_Modelid(v.modelid), nil, nil, false, true)
					effect:setScale(0.3)
					effect:setPosition(cc.p(Panel_hero:getContentSize().width / 2, 0))
					effect:setAnimation(0,"holdon",true)
					effect:addTo(Panel_hero)
					Text_guild_name:setString(g_name_decode(v.name))
					self:addTouchEventListenerWithType(Panel_hero, function()
						g_look_other_player({playerid = v.id})
					end)
				end
		    end

			-- g_createListViewItem(self,self.nodes.ListView_level_rank,1,self.ranklist,self.nodes.Panel_level_show,handler(self,self.updateItem),#self.ranklist,nil,nil,nil,nil)
		else
			self.nodes.Image_no_list:show()
		end
	end
end

function UILevelRank:update( ... )
	if self.nodes.ListView_level_rank then
		local innerSize = self.nodes.ListView_level_rank:getInnerContainerSize()
        local listviewSize = self.nodes.ListView_level_rank:getContentSize()
        local posY = self.nodes.ListView_level_rank:getInnerContainer():getPositionY()
        if posY ~= self.nodes.ListView_level_rank.posY then
	        for i,item in ipairs(self.nodes.ListView_level_rank:getItems()) do
	            local itemSize = item:getContentSize()
	            local itemPosY = item:getPositionY()
	            -- aa = bb +cc 
	            if 0 <= itemPosY + posY + itemSize.height*2 and listviewSize.height + itemSize.height*2 >= itemPosY + posY then
	                item:reload()
	            else
	                item:unload()
	            end
	        end
	        self.nodes.ListView_level_rank.posY = self.nodes.ListView_level_rank:getInnerContainer():getPositionY()
        end
    end
end

function UILevelRank:updateItem(item)
	local Image_rank_all = g_seekWidgetByName(item, 'Image_rank_all')
	local Text_rank_all = g_seekWidgetByName(item, 'Text_rank_all')
	local Image_player_head = g_seekWidgetByName(item, 'Image_player_head')
	local Text_all_name = g_seekWidgetByName(item, 'Text_all_name')
	local Text_level = g_seekWidgetByName(item, 'Text_level')
                    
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
	g_setPlayerIcon(self,Image_player_head, item.data.configid, item.data.headframe, nil, item.data.lv)
	Text_all_name:setString(g_name_decode(item.data.name))
	Text_level:setString(item.data.param)
	self:addTouchEventListenerWithType(Image_player_head, function()
		g_look_other_player({playerid = item.data.id})
	end)
	
end

return UILevelRank