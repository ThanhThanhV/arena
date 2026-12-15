local UIActivityChessKing = class("UIActivityChessKing",ActBase)

function UIActivityChessKing:uiInit( ... )
	self.csbPath = "res/ccs/UIActivityChessKing.csb"
    self:createNode()

    self.images = {
    	{309,310},{301,306},{302,304},{303,307},{401}
	}
	self.nodes.Panel_chess.initPos = cc.p(self.nodes.Panel_chess:getPosition())
	UIBase:addTouchEventListenerWithType(self.nodes.Button_ques,handler(self,self.openRule))
    UIBase:addTouchEventListenerWithType(self.nodes.Button_up_chess,handler(self,self.chessUp))
    UIBase:addTouchEventListenerWithType(self.nodes.Button_get,handler(self,self.getAward))
    UIBase:addTouchEventListenerWithType(self.nodes.Button_refresh,handler(self,self.refresh))
    UIBase:addTouchEventListenerWithType(self.nodes.Button_reward,handler(self,self.openAward))
    UIBase:addTouchEventListenerWithType(self.nodes.Button_item_add,handler(self,self.addItem))
    self.Text_free_1 = g_seekWidgetByName(self.nodes.Button_refresh,"Text_free")
    self.Text_refresh_1 = g_seekWidgetByName(self.nodes.Button_refresh,"Text_refresh")
    self.Text_last_time = g_seekWidgetByName(self._root,"Text_last_time")
    self.chesses = {}
    self.index = nil
    self.allProgress = nil
    self.Imagebg = {}
    self.curcost = nil
    for i=1,8 do
    	local chess = g_seekWidgetByName(self._root,"Image_chess_"..i)
    	chess.Panel_change_effect = g_seekWidgetByName(chess,"Panel_change_effect")
    	table.insert(self.chesses,chess)
    	local Image_chess_bg = g_seekWidgetByName(self._root,"Image_chess_bg_"..i)
    	table.insert(self.Imagebg,Image_chess_bg)
    end
end

function UIActivityChessKing:drawUI( ... )
	-- dump(self.data)
	self.cost = self.data.rule[1].cost
	self.award = self.data.rule[1].rewardpool

	self.refreshCount = self.data.rule[1].condition[3] + 1
	self.refreshAllCount = 0
	self.awardCount = self.data.rule[1].condition[1]
	self.awardAllCount = self.data.rule[1].condition[2]

	if self.data.rule[1].progress == 11111111 then
		self.nodes.Panel_reward:hide()
		self.nodes.Button_up_chess:show()
	else
		-- self.nodes.Panel_chess:setPositionY(self.nodes.Panel_chess.initPos.y + 100)	
		self.nodes.Panel_reward:show()
		self.nodes.Button_up_chess:hide()
	end	
	if self.refreshCount > #self.cost then
		self.refreshCount = #self.cost
	end
	if  self.refreshCount > 0 and self.cost[self.refreshCount].configid ~= 0 then
		self.nodes.Image_icon:show()
		self.nodes.Text_x:show()
		-- self.nodes.Text_free_num:hide()
		self.Text_free_1:hide()
		self.Text_refresh_1:show()
		-- self.nodes.Text_refresh:setPositionX(125)
		-- self.nodes.Text_refresh:setString(g_getStrById(301))
		g_loadTextureByCode(self.nodes.Image_icon,"res/icon/Item/item_".. g_tab("TAB_Item",self.cost[self.refreshCount].configid,"Icon") ..".png",self)
		self.nodes.Text_x:setString(self.cost[self.refreshCount].count)
	else
		self.nodes.Image_icon:hide()
		self.nodes.Text_x:hide()
		-- self.nodes.Text_free_num:show()
		self.Text_free_1:show()
		self.Text_refresh_1:hide()
		-- self.nodes.Text_refresh:setPositionX(100)
		-- self.nodes.Text_refresh:setString(g_getStrById(253))
	end	
	if self.awardCount <= 0 then
		g_gray(self.nodes.Button_up_chess)
	else
		g_disGray(self.nodes.Button_up_chess)
	end	
	
	for i,v in ipairs(self.cost) do
		if v.configid ~= 0 then 
			g_loadTextureByCode(self.nodes.Image_item,"res/icon/Item/item_".. v.configid ..".png",self)
			g_showItemTips(self.nodes.Image_item,{configid = v.configid})
			self.nodes.Text_item_num:setString(g_getBigNumString(ItemCache.getItemCount(v.configid)))
			self.curcost = v.configid
			break
		else
			self.refreshAllCount = self.refreshAllCount + 1
		end	
	end
	self.nodes.Text_up_time_num:setString(self.awardCount .."/"..self.awardAllCount)
	if self.data.rule[1].condition[3] >= self.refreshAllCount then
		self.nodes.Text_free_num:setString(0 .."/".. self.refreshAllCount)
	else
		self.nodes.Text_free_num:setString((self.refreshAllCount - self.data.rule[1].condition[3]).."/"..self.refreshAllCount)
	end
	-- self.nodes.Text_free_num:setString(self.data.rule[1].condition[3])
	-- self.nodes.Text_free_num:hide()
	-- self.nodes.Text_free:hide()
	self.progress = self:getChessImage()

	local index = 0
	for i,v in ipairs(self.progress) do
		-- v = tonumber(v)
		local item = self.chesses[i]
		dump(tonumber(v))
		if tonumber(v) == 5 then
			index = index + 1
			local change = function()
				g_loadTextureByCode(item,"res/icon/UIChess/chess_"..self.images[tonumber(v)][1]..".png")
				self.Imagebg[i]:loadTexture("ui_activitychessking_3.png",1)
			end
			if self.lastprogress and tonumber(self.lastprogress[i]) ~= tonumber(v) then
				self:addEffect(i,item.Panel_change_effect,change)
			else
				change()
			end
			
		else
			local change = function()
				if math.fmod(i,2) == 0  then
					g_loadTextureByCode(item,"res/icon/UIChess/chess_"..self.images[tonumber(v)][1]..".png",self)
				elseif  v ~= 5 then
					g_loadTextureByCode(item,"res/icon/UIChess/chess_"..self.images[tonumber(v)][2]..".png",self)
				end	
				self.Imagebg[i]:loadTexture("ui_activitychessking_2.png",1)
			end
			if not self.isFirst then
				change()
			else
				self:addEffect(i,item.Panel_change_effect,change)
			end
		end	
	end
	self.lastprogress = self.progress
	-- self.nodes.Text_title:setString(string.format(g_getStrById(3642),index))
	if self.Text_chat_info_content then
		self.Text_chat_info_content:removeFromParent()
		self.Text_chat_info_content = nil
	end	
	self.Text_chat_info_content , self.calWidth = g_createRichLabelByCopy(self.nodes.Text_title,string.format(g_getStrById(3642),index,g_getStrById(3693)))
	if self.isFirst then
		self:moveFont()
		self.isFirst = false
	end
	if not self.index then
		self.index = index
	else
		if self.index ~= index then
			self.index  = index
			dump(self.index,"index")
		end
	end		
	self.nodes.ListView_reward:removeAllChildren()
	if index > 0 then
		if #self.award[index].award <= 4 then
			g_centerDrawAward(self.award[index].award,self.nodes.ListView_reward,self.nodes.Panel_item)
		else	
			for i,v in ipairs(self.award[index].award) do
				local item = self.nodes.Panel_item:clone()
				local nitem = G_ItemAll:icon({configid = v.configid,netData = v})
				item:addChild(nitem)
				g_showItemTips(item,{configid = v.configid})
				self.nodes.ListView_reward:pushBackCustomItem(item)
			end
		end	
	end	
end

function UIActivityChessKing:addEffect( index,panel,func )
	if not self.allProgress then
		self.allProgress = self.progress
		return
	end	
	if self.allProgress[index] ~= 5 then
		panel:removeAllChildren()
		local effect  = GameEffect.createEffect(self,4,216,nil,func)
		effect:setOpacity(255 * 0.7)
	    effect:addTo(panel)
		-- effect:setPosition(panel:getContentSize().width/2,panel:getContentSize().height/2)
		effect:setAnimation(0,"animation",false)
	end	
	self.allProgress = self.progress
end

function UIActivityChessKing:getChessImage( ... )
	local ch = {}
	for i=1,#self.chesses do
		table.insert(ch,string.sub(tostring(self.data.rule[1].progress),i,i))
	end
	local temp = ch[1]
	ch[1] = ch[#ch]
	ch[#ch] = temp
	return ch
end

function UIActivityChessKing:chessUp( ... )
	if self.awardCount <= 0 then
		g_showTipsById(3697)
		return
	end	
	self.chesses[1].Panel_change_effect:removeAllChildren()
	local effect  = GameEffect.createEffect(self,4,216,nil,nil)
    effect:addTo(self.chesses[1].Panel_change_effect)
    effect:setOpacity(255 * 0.6)
	-- effect:setPosition(self.chesses[1]:getContentSize().width/2,self.chesses[1]:getContentSize().height/2)
	effect:setAnimation(0,"animation",false)
	self.lastprogress = nil
	local reader = activity_pb.MSG_ACTIVITY_OPERATION_REQ()
    reader.gmid = self.gmid
    reader.index = 1
    NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_OPERATION_REQ,reader)
end
function UIActivityChessKing:getAward( ... )
	self.isFirst = false
	self.lastprogress = nil
	local reader = activity_pb.MSG_ACTIVITY_ONREWARD_REQ()
	reader.gmid = self.gmid
	reader.index = 1
	NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_ONREWARD_REQ,reader)
end

function UIActivityChessKing:addItem()
	g_showItemNotEnough(self.curcost)
end
--
function UIActivityChessKing:moveFont()
	self.isPlaying = true
	local offset = -548
	local startPos = cc.p(offset,self.nodes.Panel_title:getPositionY())
	self.nodes.Panel_title:setPosition(startPos)
	local move = cc.MoveTo:create(0.5,cc.p(176,self.nodes.Panel_title:getPositionY()))
	local callfunc = cc.CallFunc:create(function ()
		self.isPlaying = false
	end)
	local seq = cc.Sequence:create(move,callfunc)
	self.nodes.Panel_title:runAction(seq)
end

function UIActivityChessKing:update()
	if g_server_time >= self.data.endtime then
		self.Text_last_time:setString(g_getStrById(1841))
	else
	  	local str,senconds = g_getTimeLoadString(self.data.endtime)
	    self.Text_last_time:setString(str)
	end
end

function UIActivityChessKing:refresh( ... )
	if self.isPlaying then
		return
	end
	if self.data.rule[1].progress == 55555555 then
		g_showTipsById(3696)
		return
	end
	if  self.refreshCount > 0 and self.cost[self.refreshCount].count > ItemCache.getItemCount(self.cost[self.refreshCount].configid) then
		g_showItemNotEnough(self.cost[self.refreshCount].configid)
		return
	end	
	self.isFirst = true
	local reader = activity_pb.MSG_ACTIVITY_OPERATION_REQ()
    reader.gmid = self.gmid
    reader.index = 1
    NetWorkManager.sendMsg(msg_pb.MSGID_ACTIVITY_OPERATION_REQ,reader)
end
function UIActivityChessKing:openAward( ... )
	g_openDlgWithName("UIActivityChessKingList",nil,{award = self.award})
end
function UIActivityChessKing:openRule( ... )
	g_openDlgWithName("UIRule",DlgManager._window,{nil,self.data.des})
end
function UIActivityChessKing:onMessage(msgid,reader)
	if msgid == msg_pb.MSGID_ACTIVITY_OPERATION_RESP and reader.returncode == 0 then
		
	end
end
return UIActivityChessKing