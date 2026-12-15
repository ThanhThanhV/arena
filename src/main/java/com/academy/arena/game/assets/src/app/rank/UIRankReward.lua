local UIRankReward = class('UIRankReward', UIBase)

function UIRankReward:onInit()
	self.csbPath = 'res/ccs/UIRankReward.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_51.png",self)
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))
	local reader = ranking_pb.MSG_RANKING_BOX_REQ()
	reader.ranktype = self._args
	NetWorkManager.sendMsg(msg_pb.MSGID_RANKING_BOX_REQ, reader)
end


function UIRankReward:onMessage(msgid, reader)
	if msgid == msg_pb.MSGID_RANKING_BOX_RESP and reader.returncode == 0 then
		self.list = reader.list
		self:stopAllActions()
		self.nodes.ListView_reward:removeAllChildren()
		-- g_createListViewItem(self, self.nodes.ListView_reward, 1, reader.list, self.nodes.Panel_rewardcontent, handler(self, self.drawItem), #reader.list)
		local readyReward = 0
		local noReadyReward = 0
		dump(#reader.list)
		for i,v in ipairs(reader.list) do
	        local Panel_get_item = ListCell:create(self.nodes.Panel_rewardcontent, v, i, 5, handler(self,self.drawItem))
	        if #v.list > 0 and v.reward == 0 and readyReward == 0 then
	        	readyReward = v.boxindex
	        elseif v.reward == 0 and noReadyReward == 0 then
	        	noReadyReward = v.boxindex
	        end

	        self.nodes.ListView_reward:pushBackCustomItem(Panel_get_item)
	    end
	    dump(g_seekWidgetByName(self.nodes.ListView_reward:getItems()[5],'Text_achievement'))
	    if readyReward ~= 0 and readyReward > 1 then
	    	self.nodes.ListView_reward:jumpToItem(readyReward-1,cc.p(0.5,0.55),cc.p(self.nodes.Panel_rewardcontent:getAnchorPoint()))
	    elseif noReadyReward ~= 0 and noReadyReward > 1 then
	    	self.nodes.ListView_reward:jumpToItem(noReadyReward-1,cc.p(0.5,0.55),cc.p(self.nodes.Panel_rewardcontent:getAnchorPoint()))
	    end
	    self.nodes.ListView_reward.posY = self.nodes.ListView_reward:getInnerContainer():getPositionY() + 1
	    -- self:showReddot()
	elseif msgid == msg_pb.MSGID_RANKING_GETBOX_RESP and reader.returncode == 0 then
		g_award(reader)
		-- printLog(reader)
		-- dump(reader.award)
		local indexs = {}
		for i,v in ipairs(reader.boxindex) do
			table.insert(indexs,v)
		end
		for i,v in ipairs(self.nodes.ListView_reward:getChildren()) do
			if table.indexOf(indexs,v.data.boxindex) then
				v.data.reward = 1 
				print("=============================>",v,i)
				if v ~= nil then
					self:drawItem(v)
				end
			end
		end
		-- local readers = ranking_pb.MSG_RANKING_BOX_REQ()
		-- readers.ranktype = self._args
		-- NetWorkManager.sendMsg(msg_pb.MSGID_RANKING_BOX_REQ, readers)

	-- 	optional uint32 returncode = 1;
	-- optional uint32 ranktype   = 2;
	-- optional uint32 boxindex   = 3; 
	-- repeated item.Award  award = 4;	

	end
end

function UIRankReward:update()
	if self.nodes.ListView_reward then
		local innerSize = self.nodes.ListView_reward:getInnerContainerSize()
        local listviewSize = self.nodes.ListView_reward:getContentSize()
        local posY = self.nodes.ListView_reward:getInnerContainer():getPositionY()
        if posY ~= self.nodes.ListView_reward.posY then
	        for i,item in ipairs(self.nodes.ListView_reward:getItems()) do
	            local itemSize = item:getContentSize()
	            local itemPosY = item:getPositionY()
	            -- aa = bb +cc 
	            if 0 <= itemPosY + posY + itemSize.height*2 and listviewSize.height + itemSize.height*2 >= itemPosY + posY then
	                item:reload()
	            else
	                item:unload()
	            end
	        end
	        self.nodes.ListView_reward.posY = self.nodes.ListView_reward:getInnerContainer():getPositionY()
        end
    end
end

function UIRankReward:drawItem(sender)
	local Text_achievement = g_seekWidgetByName(sender, 'Text_achievement')
	if not Text_achievement then
		return
	end
	local Text_no = g_seekWidgetByName(sender, 'Text_no')
	local Panel_item_show = g_seekWidgetByName(sender, 'Panel_item_show')
	local Panel_infor = g_seekWidgetByName(sender, 'Panel_infor')

	local rankdata = nil
	for i,v in ipairs(g_tabSrc('TAB_RankReward')) do
		if v.RankId == self._args and v.Order == sender.data.boxindex then
			rankdata = v
			break
		end
	end
	Text_achievement:setString(string.format(rankdata.s_Des, rankdata.Param))
	if #sender.data.list == 0 then
		Text_no:show()
		Panel_infor:hide()
	else
		Text_no:hide()
		Panel_infor:show()
		local Image_head = g_seekWidgetByName(Panel_infor, 'Image_head')
		g_setPlayerIcon(self,Image_head, sender.data.list[1].head, sender.data.list[1].headframe, nil, sender.data.list[1].lv)
		local Text_player_name = g_seekWidgetByName(Panel_infor, 'Text_player_name')
		Text_player_name:setString(g_name_decode(sender.data.list[1].name))
		local Text_lookfor = g_seekWidgetByName(Panel_infor, 'Text_lookfor')
		local Button_lookfor = g_seekWidgetByName(Panel_infor, 'Button_lookfor')
		Text_lookfor.data = sender.data.list
		Button_lookfor.data = sender.data.list
		self:addTouchEventListenerWithType(Text_lookfor, handler(self, self.openInfo))
		self:addTouchEventListenerWithType(Button_lookfor, handler(self, self.openInfo))
		Image_head.playerid = sender.data.list[1].id
		self:addTouchEventListenerWithType(Image_head, handler(self, self.lookInfo))
	end
	
	local Panel_item = g_seekWidgetByName(Panel_item_show, 'Panel_item')
	self:remReddot(Panel_item)
	if Panel_item.icon then
		Panel_item.icon:removeFromParent()
	end

	local Image_get = g_seekWidgetByName(Panel_item_show, 'Image_get')	
	local Image_mask = g_seekWidgetByName(Panel_item_show, 'Image_mask')	
	Image_get:hide()
	Image_mask:hide()
	local istips = false
	if sender.data.reward == 1 then
		Image_get:show()
		Image_mask:show()
		istips = true
	else
		Panel_item.boxindex = sender.data.boxindex
		if #sender.data.list > 0 then
			self:addTouchEventListenerWithType(Panel_item, handler(self, self.onreward))
			self:addReddot(self.__cname, Panel_item, -5, -5, RankCache.reddotBoxIndex, 1, true, nil, 'noinsert')
		end
		if #sender.data.list == 0 then
			istips = true
			Image_mask:show()
		end
	end
	Panel_item.boxindex = sender.data.boxindex
	
	local drops = g_getRewardByDropId(rankdata.Dropid)
	for i,v in ipairs(drops) do
		local icon = G_ItemAll:icon(v)
		icon:setName("item_child")
		Panel_item.icon = icon
		Panel_item:addChild(icon)
		if istips then
			g_showItemTips(Panel_item, v)
		end
	end
end

function UIRankReward:onreward(sender)
	local reader = ranking_pb.MSG_RANKING_GETBOX_REQ()
	reader.ranktype = self._args
	reader.boxindex = sender.boxindex

	-- print('---------self._args', self._args, 'sender.boxindex:', sender.boxindex)
	NetWorkManager.sendMsg(msg_pb.MSGID_RANKING_GETBOX_REQ, reader)
end

function UIRankReward:openInfo(sender)
	g_openDlgWithName('UIRankShow', nil, sender.data)
end

function UIRankReward:lookInfo(sender)
	g_look_other_player({playerid = sender.playerid})
end

return UIRankReward