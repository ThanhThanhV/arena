local UIMazeEvent = class("UIMazeEvent",UIBase)

function UIMazeEvent:onInit()
	self.csbPath = 'res/ccs/UIMazeEvent.csb'
	self:createNode()
	g_loadTextureByCode(self.nodes.Image_18,"res/icon/UITitle/title_93.png",self)
	self:addTouchEventListenerWithType(self.nodes.Panel_touch, handler(self, self.close))

	self.choose = false
	self.chooseindex = 0

	self.problemData = g_tab("TAB_LabyrinthProblem",self._args.parm)
	self.nodes.Text_problem:setString(self.problemData.s_Problem)

	self.Panel_answer = g_seekWidgetByName(self._root,"Panel_answer")

	self:updateProblem(0)
end

function UIMazeEvent:updateProblem( _type )
	self.nodes.ListView_all_hero:removeAllChildren()
	for i=1,3 do
		local item = self.Panel_answer:clone()
		local Text_answer = g_seekWidgetByName(item,"Text_answer")
		local Image_right = g_seekWidgetByName(item,"Image_right")
		local Image_wrong = g_seekWidgetByName(item,"Image_wrong")
		if self.choose then
			if i == self.problemData.correct then
				Image_right:show()
				Image_wrong:hide()
			elseif i == self.chooseindex and self.chooseindex ~= self.problemData.correct then
				Image_right:hide()
				Image_wrong:show()
			else
				Image_right:hide()
				Image_wrong:hide()
			end
		else
			Image_right:hide()
			Image_wrong:hide()
		end
		Text_answer:setString(self.problemData["s_Answer"..i])
		item.index = i
		self.nodes.ListView_all_hero:pushBackCustomItem(item)
		if _type == 0 then
			self:addTouchEventListenerWithType(item,handler(self,self.answer))
		else
		end
	end
end

function UIMazeEvent:answer( sender )
	self.choose = true
	self.chooseindex = sender.index
	local reader = maze_pb.MSG_MAZE_SELECTPOS_REQ()
	reader.openpos = self._args.pos
	reader.val = sender.index
	NetWorkManager.sendMsg(msg_pb.MSGID_MAZE_SELECTPOS_REQ,reader)
end

function UIMazeEvent:onMessage(msgId,reader)
	if msgId == msg_pb.MSGID_MAZE_SELECTPOS_RESP then
		if reader.returncode == 0 then
			self:updateProblem(1)
			if #reader.award > 0 then
				self:delayFunc(function ( ... )
					self:close()
				end,0.8)
			end
		end
	end
end

return UIMazeEvent