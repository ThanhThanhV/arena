local UIMazeOpenBox = class("UIMazeOpenBox",UIBase)

function UIMazeOpenBox:onInit()
	self.csbPath = 'res/ccs/UIMazeOpenBox.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_title,"res/icon/UITitle/title_93.png",self)
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))

	self:addTouchEventListenerWithType(self.nodes.Button_relinquish, handler(self, self.open))

	g_createListViewItemWidth(self,self.nodes.ListView_item,1,g_tab("TAB_LabyrinthTreasure",self._args.parm,"u_ShowItem"),self.nodes.Panel_item,handler(self,self.updateReward))

	self.nodes.Text_key_num:setString(string.format(g_getStrById(1264),MazeCache.MazeData.InterfaceData.keynum,1))

	dump(MazeCache.MazeData.InterfaceData)

end

function UIMazeOpenBox:updateReward( item )
	local netData = {}
    netData.configid = item.data[1]
    netData.count = item.data[2]
    -- cell:setScaleX(-1)
    local nitem = G_ItemAll:icon({configid = item.data[1],netData = netData})
    item:addChild(nitem)
    g_showItemTips(item,netData)
end

function UIMazeOpenBox:open( ... )
	if MazeCache.MazeData.InterfaceData.keynum <= 0 then
		g_showTipsById(1649)
	else
		local reader = maze_pb.MSG_MAZE_SELECTPOS_REQ()
		dump(self._args)
		reader.openpos = self._args.pos
		reader.val = self._args.parm
		NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_SELECTPOS_REQ,reader)
	end
end

function UIMazeOpenBox:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_MAZE_SELECTPOS_RESP then
		if reader.returncode == 0 then
			-- g_award(reader)
			self:delayFunc(function ( ... )
				self:close()
			end,0.5)
		end
	end
end

return UIMazeOpenBox