local UIDuelKingdomChoose = class("UIDuelKingdomChoose",UIBase)

function UIDuelKingdomChoose:onInit()
	self.csbPath = "res/ccs/UIDuelKingdomChoose.csb"
	self:createNode()
	self.isSelect = self._args.isSelect
	self.curLevel = self._args.curLevel
	self.iscall = self._args.iscall
	self.Panel_cards = {}
	for i=1,2 do
		local card = g_seekWidgetByName(self._root,"Panel_card_"..i,handler(self,self.selectCard))
		card.index = i
		card.Image_choose = g_seekWidgetByName(card,"Image_choose")
		table.insert(self.Panel_cards,card)
	end
	self.Panel_des = g_seekWidgetByName(self._root,"Panel_des")
	g_seekWidgetByName(self._root,"Button_sure",handler(self,self.sure))
	self.selectPage = 1 
	self:drawUI() 
	
end

function UIDuelKingdomChoose:drawUI()
	if not self.isSelect then
		self.data = DuelkingCache.duelking[self.curLevel].rollskill
	else
		self.data = DuelkingCache.cardid
	end
	for i,v in ipairs(self.Panel_cards) do
		if i <= #self.data then
			v.Image_choose:hide()
			local Image_role = g_seekWidgetByName(v,"Image_role")
			local Image_rate = g_seekWidgetByName(v,"Image_rate")
			local Text_card_name = g_seekWidgetByName(v,"Text_card_name")
			local ListView_des = g_seekWidgetByName(v,"ListView_des",handler(self,self.selectCard))
			local Image_card_bg = g_seekWidgetByName(v,"Image_card_bg")
			local data = g_tab("TAB_Item",self.data[i])
			Text_card_name:setString(data.s_Name)
			g_setLabelScale(Text_card_name)
			g_loadTextureByCode(Image_rate, 'res/icon/UIDuelCard/duelcard_rank_'..data.Quality..'.png', self)
			g_loadTextureByCode(Image_role, 'res/icon/UIDuelCard/duelcard_role_'..data.Icon..'.png', self)
			g_loadTextureByCode(Image_card_bg,"res/icon/UIDuelCard/duelcard_long_"..data.Quality..".png",self)
			if i == self.selectPage then
				v.Image_choose:show()
			end
			ListView_des.index = i
			local Panel_des = self.Panel_des:clone()
			local Text_des = g_seekWidgetByName(Panel_des,"Text_des")
			local des = g_seekWidgetByName(Panel_des,"Text_des")
			local width = self:getWigthForFont(data.s_Describe,des:getFontSize())
		    local widthNum = math.ceil( width/(des:getContentSize().width) )
			des:getVirtualRenderer():setMaxLineWidth(des:getContentSize().width)
		    des:ignoreContentAdaptWithSize(true)
		    des:setString(data.s_Describe)
		    des:setContentSize(des:getContentSize().width,des:getContentSize().height) 
		    des:setPositionY(des:getContentSize().height + (des:getContentSize().height - des:getContentSize().height)/2 - 5)
		    Panel_des:setContentSize(Panel_des:getContentSize().width,des:getContentSize().height)
			ListView_des:pushBackCustomItem(Panel_des)
			for j=1,5 do
				if j <= data.Star then
					g_seekWidgetByName(v,"Image_star_"..j):show()
				else
					g_seekWidgetByName(v,"Image_star_"..j):hide()
				end
			end
		end
	end
end

function UIDuelKingdomChoose:selectCard(sender)
	if self.selectPage ~= sender.index then
		self.Panel_cards[self.selectPage].Image_choose:hide()
	end
	self.selectPage = sender.index
	self.Panel_cards[sender.index].Image_choose:show()
end

function UIDuelKingdomChoose:sure()
	if self.isFirst then
		return
	end
	self.isFirst = true
	local uiDuelKingdom = g_manager:find("UIDuelKingdom")
	-- if uiDuelKingdom then
		-- uiDuelKingdom:lizhi(cc.p(self.Panel_cards[self.selectPage]:getPositionX(),self.Panel_cards[self.selectPage]:getPositionY()) ,function()
			local reader = duelking_pb.MSG_DUELKING_SELECTCARD_REQ()
			reader.index = self.selectPage
			reader.floorid = self.curLevel
			NetWorkManager.sendMsg(msg_pb.MSGID_DUELKING_SELECTCARD_REQ,reader)
		-- end)
	-- end
	
end

function UIDuelKingdomChoose:getWigthForFont(str,font)
    local fontSize = font
    local lenInByte = #str
    local width = 0
    for i=1,lenInByte do
        local curByte = string.byte(str, i)
        local byteCount = 1;
        if curByte>0 and curByte<=127 then
            byteCount = 1
        elseif curByte>=192 and curByte<223 then
            byteCount = 2
        elseif curByte>=224 and curByte<239 then
            byteCount = 3
        elseif curByte>=240 and curByte<=247 then
            byteCount = 4
        end    
        local char = string.sub(str, i, i+byteCount-1)
        i = i + byteCount -1
        if byteCount == 1 then
            width = width + fontSize * 0.2
        else
            width = width + fontSize
        end
    end
    return width
    
end



function UIDuelKingdomChoose:onMessage(msgid,reader)
	if msgid == msg_pb.MSGID_DUELKING_SELECTCARD_RESP and reader.returncode == 0 then
		-- local uiDuelKingdom = g_manager:find("UIDuelKingdom")
		-- if self.iscall and uiDuelKingdom then
			-- uiDuelKingdom:openPrafight()
		-- end
		GameUserDefault.setString('kingdomwin_card'..g_player.id.."_"..DuelkingCache.curLevel,"")
		self:close()
	end
end

function UIDuelKingdomChoose:onExit()
	NetWorkManager.sendMsg(msg_pb.MSGID_DUELKING_LIST_REQ)
end

return UIDuelKingdomChoose